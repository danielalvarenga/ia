# 14 — RAG Avançado: Hybrid Search, Re-ranking e Avaliação

> **Fase**: Fase 3 — RAG &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: avançado &nbsp;·&nbsp; **Pré-requisitos**: 13
>
> **Você aprende**: Hybrid search, re-ranking, query rewriting, self-RAG, avaliação

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Por que esta etapa importa

RAG ingênuo (vetorial puro + top-K + concatenar) funciona em demos. Em produção, ele falha em casos como:
- Termos exatos (códigos, IDs, nomes próprios) — embeddings não capturam bem
- Perguntas vagas — top-K vira lixo
- Documentos com muito ruído — precisa filtrar
- Avaliar qualidade — sem métricas, melhorias são chute

Esta etapa cobre as técnicas que separam RAG de protótipo de RAG de produto.

## Hybrid Search

### Problema do vetorial puro

Pergunta: "Qual o erro do código TX-4567?"
- Embedding de "TX-4567" não é informativo (caracteres aleatórios)
- Vector search pode retornar trechos sobre "erros" ou "códigos" sem o ID exato

### BM25: o veterano lexical

**BM25** é o algoritmo clássico de retrieval usado pelo Google até a era pré-deep learning, e ainda hoje em Elasticsearch/Solr.

Intuição:
- Mais ocorrências do termo = mais relevante (com saturação)
- Termos raros valem mais que comuns
- Documentos curtos com o termo valem mais que longos com o termo

```
score(D, Q) = Σ_termo_em_Q [ IDF(termo) * tf_normalizado(termo, D) ]
```

BM25 captura **correspondência exata** muito bem — o oposto de embeddings.

### Combinar os dois

Para cada query, faça **ambas as buscas**:
- Top-K1 vetorial
- Top-K2 BM25

Combine via:

#### Reciprocal Rank Fusion (RRF)
```
score(d) = Σ 1 / (k + rank_i(d))
```
- `k` ≈ 60 (constante)
- `rank_i(d)`: posição de `d` no ranking i (vetorial ou BM25)

Simples, robusto, sem precisar normalizar scores entre métodos.

```go
type Result struct { ID string; Rank int }

func rrf(rankings [][]Result, k int) map[string]float64 {
    scores := make(map[string]float64)
    for _, ranking := range rankings {
        for i, r := range ranking {
            scores[r.ID] += 1.0 / float64(k + i + 1)
        }
    }
    return scores
}
```

#### Weighted score
```
final_score = α * vector_score + (1-α) * bm25_score
```
Requer normalizar (min-max) antes. Funciona se você calibrou α.

### Implementação prática

**pgvector + tsvector** (Postgres tem full-text nativo):

```sql
CREATE TABLE chunks (
    id        UUID PRIMARY KEY,
    text      TEXT,
    embedding vector(1536),
    tsv       tsvector GENERATED ALWAYS AS (to_tsvector('portuguese', text)) STORED
);

CREATE INDEX ON chunks USING GIN (tsv);
CREATE INDEX ON chunks USING hnsw (embedding vector_cosine_ops);

-- Query híbrida
WITH vec AS (
  SELECT id, ROW_NUMBER() OVER (ORDER BY embedding <=> $1) AS rank
  FROM chunks
  ORDER BY embedding <=> $1
  LIMIT 50
),
lex AS (
  SELECT id, ROW_NUMBER() OVER (ORDER BY ts_rank(tsv, plainto_tsquery('portuguese', $2)) DESC) AS rank
  FROM chunks
  WHERE tsv @@ plainto_tsquery('portuguese', $2)
  LIMIT 50
)
SELECT c.id, c.text,
       COALESCE(1.0 / (60 + vec.rank), 0) + COALESCE(1.0 / (60 + lex.rank), 0) AS score
FROM chunks c
LEFT JOIN vec ON c.id = vec.id
LEFT JOIN lex ON c.id = lex.id
WHERE vec.rank IS NOT NULL OR lex.rank IS NOT NULL
ORDER BY score DESC
LIMIT 10;
```

Para BM25 mais sofisticado, considere extensões como `pg_trgm` ou indexar em Elasticsearch/OpenSearch.

## Re-ranking

### Problema da busca inicial

Top-K da busca inicial (vetor ou híbrida) é otimizado para **velocidade**, não precisão. Os primeiros 5-10 podem ter relevância variada.

### Modelo de re-ranking

Um **cross-encoder** lê (query, documento) juntos e devolve score de relevância. É **mais preciso** que embeddings (que codificam query e doc separadamente), mas muito mais caro — por isso roda só em top-K reduzido.

Pipeline:
```
[Hybrid search] → top-50 → [Reranker] → top-5 → [LLM]
```

### Provedores de re-ranking

- **Cohere Rerank** (`rerank-3-multilingual`): API simples, multilíngue, padrão indústria
- **Voyage Rerank**
- **Jina Rerank**
- Self-hosted: bge-reranker, mxbai-rerank

### Snippet com Cohere Rerank

```go
// Pseudo: usar SDK ou HTTP direto
type RerankRequest struct {
    Model      string   `json:"model"`
    Query      string   `json:"query"`
    Documents  []string `json:"documents"`
    TopN       int      `json:"top_n"`
}

func rerank(ctx context.Context, query string, docs []string, n int) ([]int, error) {
    body, _ := json.Marshal(RerankRequest{
        Model: "rerank-multilingual-v3.0",
        Query: query,
        Documents: docs,
        TopN: n,
    })
    // POST https://api.cohere.com/v1/rerank
    // resposta: lista de {index, relevance_score} ordenada
    // ...
    return indicesOrdenados, nil
}
```

### Quando vale re-rankear

- Top-K inicial > 10
- Qualidade > latência
- Você tem orçamento extra (custo adicional)

Para chats em tempo real onde 100ms importam, re-ranking pode ser caro. Para Q&A profundo, vale.

## Query rewriting e expansion

### Query rewriting
Reformula query do usuário antes da busca. LLM faz:
```
Original: "como faço aquilo?"
Reescrita: "como configurar autenticação OAuth 2.0 no produto X"
```

Útil em chat com histórico — usa contexto da conversa.

### Multi-query
Gera N variações da query e busca todas:
```
Original: "como configurar SSL?"
Variações:
  1. "configurar HTTPS no Nginx"
  2. "ativar TLS no servidor"
  3. "instalar certificado SSL"
```

Cada variação busca; combina top-K via RRF.

### HyDE (Hypothetical Document Embeddings)
LLM gera um **documento hipotético** que responderia a query; busca pela similaridade com esse doc.

```
Query: "como configurar SSL?"
LLM gera: "Para configurar SSL, primeiro obtenha um certificado..."
[busca docs similares a esse texto hipotético]
```

Frequentemente retorna mais relevância que buscar pela query crua. Custo: 1 chamada LLM extra.

## Filtragem por metadados

Em pre-filter, restrinja por metadata para reduzir o universo:

```sql
WHERE source LIKE 'docs/%'
  AND created_at > NOW() - INTERVAL '90 days'
  AND metadata->>'lang' = 'pt'
```

Pode ser **derivada da query** via classificação prévia (LLM identifica que é pergunta sobre security → filtra source = security/*).

## Contextual compression

Antes de enviar trechos ao LLM final, **comprima**: extrai só as partes relevantes de cada chunk para a query específica.

```
Chunk original (500 tokens) → LLM extrai trecho relevante (50 tokens) → contexto enxuto
```

Reduz custo do LLM final, mas adiciona latência. Útil em RAG com chunks grandes.

## Avaliação de RAG

Sem medição, melhorias são fé. Avaliar tem dois eixos:

### 1. Avaliação de retrieval

Métricas:
- **Hit@K**: o doc correto está nos top-K?
- **MRR (Mean Reciprocal Rank)**: 1/posição do primeiro doc relevante
- **NDCG**: discounted gain considerando ordem
- **Recall@K**: dos N relevantes, quantos foram recuperados

Requer **golden set**: queries com docs relevantes anotados.

```
Q: "Como configurar SSL?"
Relevantes: [doc_id_42, doc_id_73, doc_id_88]
```

Avalia retrieval comparando com top-K do sistema.

### 2. Avaliação de geração

Métricas (geralmente via LLM-as-judge):
- **Faithfulness / Groundedness**: a resposta usa só o contexto?
- **Answer relevance**: responde à pergunta?
- **Context precision**: dos chunks recuperados, quantos foram úteis?
- **Context recall**: o contexto continha tudo necessário?

#### LLM-as-judge

Use Claude ou GPT-4 para avaliar:
```
Pergunta: ...
Contexto fornecido: ...
Resposta gerada: ...

Avalie de 1-5:
1. Faithfulness: a resposta se sustenta apenas pelo contexto?
2. Relevance: responde à pergunta diretamente?

Retorne JSON: {faithfulness, relevance, justificativa}
```

Funciona razoavelmente. Calibre comparando com avaliações humanas em amostra.

### Frameworks de eval

- **Ragas** (Python): suite madura para RAG eval. Você pode reproduzir conceitos em Go.
- **TruLens**: tracing + eval.
- **DeepEval**: similar.

Em Go, frameworks são mais escassos. Implementar métricas básicas é razoável.

### Snippet de eval simples (Go)

```go
type GoldenItem struct {
    Query        string   `json:"query"`
    RelevantIDs  []string `json:"relevant_ids"`
    GoldAnswer   string   `json:"gold_answer"`
}

type EvalResult struct {
    HitAt5     float64
    Faithfulness float64
    Relevance  float64
}

func evaluate(ctx context.Context, golden []GoldenItem, rag *RAG) EvalResult {
    var hits, faith, rel float64
    for _, g := range golden {
        results, _ := rag.Retrieve(ctx, g.Query, 5)
        // Hit@5
        for _, r := range results {
            for _, id := range g.RelevantIDs {
                if r.ID == id { hits++ ; break }
            }
        }
        // Faithfulness e Relevance via LLM-as-judge
        ans, _ := rag.Answer(ctx, g.Query)
        f, rl := llmJudge(ctx, g.Query, results, ans)
        faith += f; rel += rl
    }
    n := float64(len(golden))
    return EvalResult{HitAt5: hits/n, Faithfulness: faith/n, Relevance: rel/n}
}
```

## Iteração baseada em eval

Estrutura recomendada:
1. Construa um **golden set** (30-100 itens) representativo.
2. Defina baseline (RAG ingênuo) e meça.
3. Mude **uma coisa** (chunking, re-ranker, prompt) e re-meça.
4. Mantenha um log de experimentos.

```
exp_001: baseline (chunk 500, top-5, no rerank)        → Hit@5: 0.62, Faith: 3.8
exp_002: + Cohere rerank (top-50 → top-5)              → Hit@5: 0.78, Faith: 4.1
exp_003: + HyDE                                         → Hit@5: 0.83, Faith: 4.0
exp_004: chunk 800 + overlap 100                        → Hit@5: 0.81, Faith: 4.2
```

## Casos especiais

### RAG sobre código
- Embedding model especializado (voyage-code-3)
- Chunking por função/classe
- Metadata: linguagem, path, símbolos exportados
- Considere AST-aware chunking

### RAG sobre PDFs
- Extração robusta (`unstructured`, `pdfminer`)
- Tabelas e imagens viram desafios à parte (multimodal embeddings)
- Layout matters (manter ordem de leitura)

### RAG multilíngue
- Embedding multilíngue (Cohere, voyage-3)
- Re-ranker multilíngue
- Considerar tradução de query/docs em casos extremos

## Armadilhas comuns

1. **Eval só "no olho"**: você acha que melhorou. Não melhorou. Meça.
2. **Mudar várias coisas de uma vez**: não dá para atribuir o efeito.
3. **Golden set enviesado**: queries fáceis = scores altos enganosos.
4. **Re-ranker sem necessidade**: dobra latência sem ganho mensurável.
5. **HyDE em produção sem cache**: dobra custo silencioso.
6. **Faithfulness alta com Recall baixo**: respondeu fielmente, mas não cobriu a pergunta.

## Conexões

- Pré-requisitos: `11-embeddings-em-profundidade.md`, `12-rag-arquitetura.md`, `13-vector-db-pgvector.md`
- Aprofundamento eval: `21-observabilidade-eval.md`
- Próximo: `15-agentes-fundamentos.md`
