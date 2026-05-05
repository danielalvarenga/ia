# 12 — RAG: Arquitetura

> **Fase**: Fase 3 — RAG &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 11
>
> **Você aprende**: Arquitetura completa de RAG: chunking, indexação, recuperação

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**RAG (Retrieval-Augmented Generation)** é um padrão arquitetural onde o LLM **recupera trechos relevantes** de uma base de conhecimento externa **antes de responder**, usando esses trechos como contexto.

```
Pergunta → [Recuperação] → Trechos relevantes → [LLM com contexto] → Resposta
```

## Por que importa

LLMs têm limitações fundamentais:
- **Cutoff de treinamento** (não sabem novidades)
- **Alucinações** (inventam fatos)
- **Não têm seus dados** (privados, internos)

RAG resolve as três:
- Dados sempre atualizados (você indexa quando quer)
- Modelo cita fontes; alucina menos
- Funciona sobre seus dados sem fine-tuning

## Anatomia do pipeline

```
[INDEXAÇÃO] (offline, 1x ou periódico)
  Documentos → Chunking → Embedding → Vector DB
  
[QUERY] (online, por pergunta)
  Pergunta → Embedding → Busca no Vector DB → Top-K trechos
                                              ↓
                              Prompt com trechos + pergunta → LLM → Resposta
```

## Fase 1: Indexação

### 1.1 Coleta de documentos
Fontes típicas:
- Markdown/MDX (docs)
- HTML (sites)
- PDFs (manuais, papers)
- Wikis (Confluence, Notion)
- Código (repositórios)
- Banco de dados (rows estruturadas)

Cada fonte tem peculiaridades de **extração de texto** (PDF é o pior; use `pdfminer`, `unstructured`).

### 1.2 Limpeza e normalização
- Remover boilerplate (headers, footers repetidos)
- Normalizar whitespace
- Manter metadados (URL, autor, data, seção)
- Converter para texto plano ou markdown estruturado

### 1.3 Chunking (passo crítico)

**Chunk** = pedaço do documento que será indexado.

#### Por que chunkar
- Embeddings ficam difusos em textos longos
- Top-K busca precisa devolver pedaços focados
- Janela de contexto do LLM é limitada

#### Estratégias

**1. Fixed size (caracteres ou tokens)**
```
chunk_size: 500 tokens
overlap: 50 tokens
```
Simples, funciona razoavelmente. Pode cortar no meio de frases.

**2. Recursive character splitting**
Tenta dividir por hierarquia: parágrafos → frases → palavras. Mantém estrutura sempre que possível.

```
1. Split por "\n\n" (parágrafos)
   Se chunk > limite, dividir cada parágrafo:
2. Split por "\n" (linhas)
   Se ainda > limite:
3. Split por ". " (frases)
4. Split por palavras (último recurso)
```

**3. Markdown-aware**
Respeita headers, listas, code blocks. Cada seção markdown vira chunk (ou é dividido se passar limite).

**4. Sentence-based**
Dividir por frases (com biblioteca de NLP), agrupar até atingir tamanho.

**5. Semantic chunking**
Dividir nos pontos onde a similaridade entre frases adjacentes cai (mudança de assunto). Mais sofisticado, melhora qualidade. Implementação: embed cada frase, calcular cosine entre vizinhas, cortar onde cair abaixo de threshold.

**6. Document-structure aware**
Para código: chunk por função/classe. Para PDFs com seções: chunk por seção.

#### Tamanho de chunk

Depende:
- **Embedding model context**: voyage-3 aceita 32k tokens; OpenAI 8k.
- **Tipo de query**: perguntas factuais → chunks menores; raciocínio → maiores.
- **Densidade**: docs técnicos → 300-500 tokens; prosa → 500-800.

Sweet spot inicial: **400-600 tokens, com overlap de 50-100**.

#### Overlap
Sobreposição entre chunks evita cortar contexto importante:
```
chunk1: "tokens 0-500"
chunk2: "tokens 450-950"  (overlap 50)
chunk3: "tokens 900-1400"
```

### 1.4 Geração de embedding e armazenamento

Para cada chunk:
```
{
  "id": "uuid",
  "text": "conteúdo do chunk",
  "embedding": [0.01, -0.23, ..., 0.45],  // 1536 floats
  "metadata": {
    "source": "docs/api.md",
    "section": "Authentication",
    "url": "https://docs.example.com/api#auth",
    "indexed_at": "2025-01-15T10:00:00Z",
    "embedding_model": "text-embedding-3-small"
  }
}
```

Armazena em vector DB (pgvector, Qdrant, etc.). Ver `13-vector-db-pgvector.md`.

## Fase 2: Query

### 2.1 Embeddar a pergunta
Usa **mesmo modelo** de embedding usado na indexação.

```go
queryVec, _ := embed(ctx, "Como configurar SSL?")
```

### 2.2 Busca por similaridade
Vector DB retorna top-K chunks mais similares:

```sql
-- pgvector
SELECT id, text, metadata, embedding <=> $1 AS distance
FROM chunks
ORDER BY embedding <=> $1
LIMIT 5;
```

`<=>` é o operador de cosine distance no pgvector.

### 2.3 Construção do prompt

Template típico:
```
Você é um assistente que responde perguntas com base na documentação fornecida.

<contexto>
[Trecho 1 — fonte: docs/api.md]
{chunk1.text}

[Trecho 2 — fonte: docs/security.md]
{chunk2.text}

...
</contexto>

<instrucoes>
- Responda SOMENTE com base no contexto.
- Se a resposta não estiver no contexto, responda "Não encontrei essa informação na documentação".
- Cite o trecho usado entre colchetes, ex: [Trecho 1].
</instrucoes>

<pergunta>
Como configurar SSL?
</pergunta>
```

### 2.4 Chamada ao LLM
Tipicamente `temperature` baixa (0.0-0.3) para reduzir alucinação. `max_tokens` adequado à resposta esperada.

### 2.5 Resposta com citações
Resposta ideal:
> "Para configurar SSL no Nginx, você precisa..." [Trecho 1]
> "Adicionalmente, configure os ciphers..." [Trecho 2]

## Variantes do padrão

### Naive RAG
O fluxo descrito acima. Funciona em casos simples.

### Hybrid retrieval
Combina busca **vetorial** com busca **lexical** (BM25/full-text):
- Vetorial captura sinônimos e parafraseamentos
- Lexical captura termos exatos (nomes, códigos, IDs)

Pondera scores e devolve top-K combinado. Detalhado em `14-rag-avancado.md`.

### Re-ranking
Após busca inicial (top-K1), passa por modelo dedicado de **re-ranking** que reordena considerando a query (top-K2 < top-K1).

```
Vector DB: top-50 → Reranker → top-5 → LLM
```

Custo extra mas melhora muito qualidade. Cohere Rerank é padrão.

### Query rewriting
LLM reescreve a query antes de embeddar. Útil quando perguntas são vagas:
```
"Como faço aquilo?" → "Como configurar autenticação OAuth no produto X?"
```

### HyDE (Hypothetical Document Embeddings)
LLM gera uma **resposta hipotética** à pergunta; busca por similaridade dessa resposta hipotética. Frequentemente melhora retrieval (a resposta hipotética se parece mais com docs do que a pergunta).

### Multi-step / Iterative RAG
Agente decide quando buscar mais, refinar query, etc. Usa busca como **tool**. Mais flexível, mais caro.

### RAG sobre código (Code RAG)
Particularidades:
- Chunking por função/classe
- Embeddings especializados (voyage-code-3)
- Metadados ricos (linguagem, framework, path)

### Graph RAG
Constrói **grafo de entidades e relações** a partir dos docs. Recupera baseado em estrutura, não só similaridade. Útil para perguntas que exigem múltiplos hops. Complexo, maturidade variável.

## Snippet ilustrativo: pipeline mínimo em Go

```go
type Chunk struct {
    ID        string
    Text      string
    Embedding []float32
    Source    string
}

type RAG struct {
    chunks []Chunk
}

func (r *RAG) Index(ctx context.Context, docs []Document) error {
    for _, doc := range docs {
        for _, chunkText := range chunkBySize(doc.Content, 500, 50) {
            vec, err := embed(ctx, chunkText)
            if err != nil { return err }
            r.chunks = append(r.chunks, Chunk{
                ID: uuid(), Text: chunkText, Embedding: vec, Source: doc.Path,
            })
        }
    }
    return nil
}

func (r *RAG) Query(ctx context.Context, question string, k int) (string, error) {
    qvec, err := embed(ctx, question)
    if err != nil { return "", err }
    
    // top-K por cosine
    type scored struct { c Chunk; s float32 }
    var ranked []scored
    for _, c := range r.chunks {
        ranked = append(ranked, scored{c, cosine(qvec, c.Embedding)})
    }
    sort.Slice(ranked, func(i, j int) bool { return ranked[i].s > ranked[j].s })
    if len(ranked) > k { ranked = ranked[:k] }
    
    // monta prompt
    var ctxBuilder strings.Builder
    for i, r := range ranked {
        fmt.Fprintf(&ctxBuilder, "[Trecho %d — %s]\n%s\n\n", i+1, r.c.Source, r.c.Text)
    }
    
    // chama LLM
    return askLLM(ctx, ctxBuilder.String(), question)
}
```

## Quando RAG não basta

1. **Tarefas que exigem reasoning sobre todo o corpus** (ex: "qual o tema mais discutido?"). RAG vê só K chunks.
2. **Conhecimento profundamente estilístico/comportamental**: prefira fine-tuning.
3. **Dados muito estruturados**: SQL pode ser melhor que retrieval semântico.
4. **Perguntas multi-hop complexas**: RAG simples falha; precisa de agente ou Graph RAG.

## Métricas para avaliar RAG

- **Retrieval precision/recall**: dos top-K, quantos eram realmente relevantes?
- **Faithfulness**: a resposta usa apenas o contexto?
- **Answer relevance**: a resposta endereça a pergunta?
- **Hit@K**: o doc correto está no top-K?

Detalhado em `21-observabilidade-eval.md` e `14-rag-avancado.md`.

## Armadilhas comuns

1. **Chunks gigantes**: embeddings difusos, retrieval ruim.
2. **Chunks minúsculos**: contexto perdido.
3. **Sem overlap**: cortes ruins.
4. **Não preservar metadata**: respostas sem citação.
5. **Índice desatualizado**: respostas erradas. Tenha pipeline de re-indexação.
6. **Pergunta-do-usuário ≠ termos-do-doc**: embeddings ajudam, mas considere query rewriting/HyDE.
7. **Confiar em RAG sem testar**: monte um golden set de Q&A e meça.

## Conexões

- Pré-requisito: `11-embeddings-em-profundidade.md`
- Próximo: `13-vector-db-pgvector.md`
- Avançado: `14-rag-avancado.md`
- Avaliação: `21-observabilidade-eval.md`
