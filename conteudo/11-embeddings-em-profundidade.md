# 11 — Embeddings em Profundidade

> **Fase**: Fase 3 — RAG &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 04
>
> **Você aprende**: Como embeddings funcionam, similaridade, custo e provedores

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Embedding de texto** é um **vetor denso de números reais** que representa o significado semântico de um trecho de texto. Textos semanticamente similares produzem vetores próximos no espaço.

Já visto introdutoriamente em `04-tokens-embeddings-contexto.md`. Aqui aprofundamos com foco em **uso prático**.

## Por que importa

Embeddings são a base de:
- **Busca semântica** (encontrar trechos relevantes por significado, não por palavras-chave)
- **RAG** (recuperar contexto para injetar em LLMs)
- **Clustering** e **classificação** simples
- **Detecção de duplicatas semânticas**

## Modelo de embedding vs LLM

São modelos **diferentes**:
- LLM (GPT, Claude): gera texto.
- Modelo de embedding (text-embedding-3, voyage-3): transforma texto em vetor.

Você usa ambos juntos em um pipeline RAG, mas são serviços/APIs separados.

## Características de um embedding

Para `"Como configurar SSL no Nginx?"` com `text-embedding-3-small`:
- **Dimensões**: 1536 (vetor com 1536 floats)
- **Magnitude**: aproximadamente normalizada (||v|| ≈ 1)
- **Determinístico**: mesma entrada → mesmo vetor (mesmo modelo, mesma versão)

## Geometria do significado

No espaço vetorial:
- Vetores próximos = significados próximos
- Direções podem ter significado (relações como "rei - homem + mulher ≈ rainha", embora menos confiável em modelos modernos)

Exemplo conceitual de proximidade:
```
"Como configurar SSL"          ──┐
"Tutorial de HTTPS"            ──┤  todos próximos
"Setup TLS no servidor"        ──┘

"Receita de bolo"              ──── distante
```

Note: a similaridade é **estatística**, não infalível. Edge cases existem.

## Similaridade

### Cosseno
A medida padrão para embeddings:

```
cos(A, B) = (A · B) / (||A|| ||B||)

Range: [-1, 1]
1.0  → idênticos
0.0  → ortogonais (sem relação)
-1.0 → opostos (raríssimo em modelos modernos)
```

### Dot product
Se vetores são normalizados (||v|| = 1), `dot(A, B) == cos(A, B)`. Provedores como OpenAI normalizam, então dot product = cosine similarity, e dot é mais barato.

### Euclidiana
Distância clássica. Em embeddings normalizados, equivale matematicamente a cosine similarity (transformação monotônica). Geralmente cosine é a forma "natural".

### Snippet em Go

```go
func cosine(a, b []float32) float32 {
    if len(a) != len(b) { panic("dimensoes diferentes") }
    var dot, na, nb float32
    for i := range a {
        dot += a[i] * b[i]
        na  += a[i] * a[i]
        nb  += b[i] * b[i]
    }
    return dot / (sqrt32(na) * sqrt32(nb))
}

// Para vetores normalizados:
func dot(a, b []float32) float32 {
    var s float32
    for i := range a {
        s += a[i] * b[i]
    }
    return s
}
```

## Limites e cuidados

### 1. Normalização do texto antes de embeddar
Maiúsculas, espaços extras, pontuação podem mudar o vetor (pouco, mas mudam). Para indexação, normalize:
- Trim espaços
- Lowercase em alguns casos (cuidado com nomes próprios)
- Remover ruído consistente

### 2. Tamanho do trecho importa
- **Muito curto** (1-2 palavras): pouca informação semântica.
- **Muito longo** (1000+ tokens): embedding "mistura" temas, perde precisão.
- **Sweet spot**: 100-500 tokens em geral. Depende do caso. Detalhado em `12-rag-arquitetura.md`.

### 3. Versão do modelo
Embeddings de **modelos diferentes** vivem em **espaços diferentes** e não são comparáveis. Embeddings de **versões diferentes do mesmo modelo** também podem ser incompatíveis.

Sempre versione:
```
embedding_model: "text-embedding-3-small"
embedding_version: "v1"
indexed_at: "2025-01-15T10:00:00Z"
```

Se mudar de modelo: re-indexe tudo.

### 4. Custo
Embeddings são **muito mais baratos** que LLMs (ex: $0.02 / 1M tokens vs $3 / 1M tokens em LLMs comuns). Mas indexar bases enormes ainda custa. Estimativa:
```
1M docs * 500 tokens = 500M tokens
500M / 1M * $0.02 = $10 para indexar
```

Re-indexar em mudança de modelo: mesmo custo de novo.

### 5. Idiomas
Modelos multilíngues (Cohere multilingual, voyage-3) embeddam textos em vários idiomas no **mesmo espaço**. Permite busca crosslingual ("query em português, docs em inglês").

Modelos monolíngues (alguns OpenAI antigos) podem ser inferiores fora do inglês. Modelos modernos (text-embedding-3) são razoáveis em vários idiomas, mas teste no seu domínio.

## Modelos comuns (2025)

| Modelo | Provedor | Dim | Contexto | Custo (USD/1M tok) | Notas |
|--------|----------|-----|----------|---------------------|-------|
| text-embedding-3-small | OpenAI | 1536 | 8k | ~0.02 | Bom default geral |
| text-embedding-3-large | OpenAI | 3072 | 8k | ~0.13 | Mais qualidade, mais caro |
| voyage-3 | Voyage AI | 1024 | 32k | ~0.06 | Excelente em retrieval, contexto longo |
| voyage-code-3 | Voyage AI | 1024 | 32k | — | Especializado em código |
| embed-multilingual-v3.0 | Cohere | 1024 | 512 tok | ~0.10 | Multilíngue |
| Anthropic | — | — | — | — | **Não oferece embeddings** |

> Anthropic não tem API de embeddings. Use OpenAI, Voyage ou Cohere e combine com Claude para geração.

## Snippet ilustrativo: gerando embedding

```go
import "github.com/sashabaranov/go-openai"

func embed(ctx context.Context, text string) ([]float32, error) {
    cli := openai.NewClient(os.Getenv("OPENAI_API_KEY"))
    resp, err := cli.CreateEmbeddings(ctx, openai.EmbeddingRequest{
        Model: openai.SmallEmbedding3,
        Input: []string{text},
    })
    if err != nil { return nil, err }
    if len(resp.Data) == 0 { return nil, fmt.Errorf("sem dados") }
    return resp.Data[0].Embedding, nil
}
```

## Batching

Para indexar muitos docs, faça **batch**:
```go
req := openai.EmbeddingRequest{
    Model: openai.SmallEmbedding3,
    Input: []string{doc1, doc2, doc3, ..., doc100}, // até limite do provedor
}
```

Reduz overhead de HTTP e custo. Limite típico: 8-32k tokens por batch.

## Casos de uso além de RAG

### 1. Detecção de duplicatas semânticas
Threshold de similaridade > 0.95 → provavelmente duplicata.

### 2. Clustering
Use k-means sobre embeddings para agrupar docs por tema:
```go
import "github.com/muesli/clusters"
// k-means clusterer
```

### 3. Classificação por kNN
Para classificar texto novo: pegue os K embeddings mais próximos com label conhecido, vote. Mais barato e rápido que LLM em alguns casos.

### 4. Recomendação
Embed dos itens (livros, produtos), busca por similaridade no que o usuário já consumiu.

### 5. Similaridade entre queries
Detectar perguntas duplicadas em um sistema de Q&A.

## Limites conhecidos

1. **Não capturam negação bem**: "amo gatos" e "odeio gatos" podem ficar mais próximos do que deveriam.
2. **Sensíveis a léxico**: sinônimos próximos, mas não idênticos.
3. **Perdem nuance em textos longos**: melhor chunkar.
4. **Não entendem instruções**: embedar "encontre erros" não cria vetor "de erros".

## Embeddings com instrução (modelos especializados)

Alguns modelos (E5, BGE-instruct) aceitam **prefixos de instrução**:
```
"Represent this sentence for searching relevant passages: como configurar SSL?"
```

Melhora retrieval em alguns casos. Verifique a documentação do modelo.

## Armadilhas comuns

1. **Misturar modelos**: indexou com `embedding-ada-002`, busca com `embedding-3-small` → resultados aleatórios.
2. **Não normalizar**: alguns modelos retornam vetores não-normalizados; verifique.
3. **Embeddings em produção sem cache**: re-embeddar mesmo texto muitas vezes desperdiça custo. Hashize input e cache.
4. **Texto vazio**: provedor pode retornar erro ou vetor lixo. Filtre antes.
5. **Confiar cegamente em similaridade**: 0.85 pode ser irrelevante em um domínio e ótimo em outro. Calibre por amostra.

## Conexões

- Pré-requisito: `04-tokens-embeddings-contexto.md`
- Próximo: `12-rag-arquitetura.md`
- Aplicação: `13-vector-db-pgvector.md`, `14-rag-avancado.md`
