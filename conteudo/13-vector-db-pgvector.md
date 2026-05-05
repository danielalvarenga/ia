# 13 — Vector DB: pgvector e Alternativas

> **Fase**: Fase 3 — RAG &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 12
>
> **Você aprende**: pgvector na prática, índices HNSW/IVFFlat, alternativas

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Vector database** é um sistema otimizado para **armazenar vetores densos** e responder consultas de **similaridade** (top-K mais próximos) com baixa latência, mesmo com milhões/bilhões de vetores.

## Por que importa

Busca exata em milhões de vetores via cosine: O(N·d) por query. Para 10M vetores de 1536 dim, isso é ~15 bilhões de multiplicações — inviável. Vector DBs usam **índices aproximados** (HNSW, IVF) que reduzem para O(log N) na prática, com pequena perda de precisão.

## Por que pgvector

Você já conhece Postgres. **pgvector** é uma extensão que adiciona tipo `vector` e operadores de similaridade.

Vantagens:
- Integra com seu stack Postgres existente
- Transações ACID, joins, filtros relacionais
- Sem novo serviço para operar
- Maturidade do Postgres em backup, replicação, etc.

Limitações:
- Performance abaixo de DBs dedicados (Qdrant, Pinecone, Weaviate) em casos extremos
- Configuração de índice exige conhecimento (HNSW vs IVFFlat)
- Escalonamento horizontal de Postgres é mais complexo que de DBs cloud-native

Para a maioria dos casos no plano (até dezenas de milhões de vetores), pgvector é mais que suficiente.

## Setup básico

### Docker
```yaml
# docker-compose.yml
services:
  postgres:
    image: pgvector/pgvector:pg16
    environment:
      POSTGRES_PASSWORD: senha
    ports:
      - "5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

### Ativar extensão
```sql
CREATE EXTENSION IF NOT EXISTS vector;
```

## Schema

```sql
CREATE TABLE chunks (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    text        TEXT NOT NULL,
    embedding   vector(1536) NOT NULL,
    source      TEXT,
    section     TEXT,
    metadata    JSONB,
    created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- Índice para busca rápida
CREATE INDEX ON chunks USING hnsw (embedding vector_cosine_ops);

-- Índices auxiliares para filtros
CREATE INDEX ON chunks (source);
CREATE INDEX ON chunks USING GIN (metadata);
```

> A dimensão (`1536`) deve corresponder ao modelo de embedding. text-embedding-3-small = 1536; voyage-3 = 1024; etc.

## Operadores

| Operador | Distância | Equivalente |
|----------|-----------|-------------|
| `<->` | Euclidiana (L2) | distance |
| `<#>` | Negative inner product | -dot |
| `<=>` | Cosine distance | 1 - cosine_similarity |

Para top-K **mais similares** com cosine:
```sql
SELECT id, text, 1 - (embedding <=> $1) AS similarity
FROM chunks
ORDER BY embedding <=> $1
LIMIT 5;
```

## Tipos de índice

### HNSW (Hierarchical Navigable Small World)
- **Recomendado para a maioria dos casos**
- Alta qualidade de recall
- Construção mais lenta, queries rápidas
- Parâmetros:
  - `m` (default 16): conexões por nó (mais = melhor recall, mais memória)
  - `ef_construction` (default 64): qualidade da construção
  - `ef_search` (runtime): qualidade da busca (mais = lento + preciso)

```sql
CREATE INDEX ON chunks USING hnsw (embedding vector_cosine_ops)
WITH (m = 16, ef_construction = 64);

-- Em runtime:
SET hnsw.ef_search = 100;
```

### IVFFlat
- Mais rápido para construir, menos memória
- Recall menor
- Bom para datasets grandes onde HNSW não cabe na RAM
- Parâmetro `lists`: número de clusters

```sql
CREATE INDEX ON chunks USING ivfflat (embedding vector_cosine_ops)
WITH (lists = 100);
```

Regra de bolso para `lists`: `sqrt(n_rows)`.

### Sem índice
Para até ~10k vetores, busca exata é viável e dá recall 100%. Use:
```sql
SELECT * FROM chunks ORDER BY embedding <=> $1 LIMIT 5;
```

Sem índice, Postgres faz scan completo. OK para protótipos.

## Filtros + busca vetorial

Combine filtros relacionais com busca vetorial:

```sql
SELECT id, text
FROM chunks
WHERE source = 'docs/api.md'
  AND created_at > NOW() - INTERVAL '30 days'
ORDER BY embedding <=> $1
LIMIT 5;
```

> Cuidado: HNSW pode ter recall reduzido com filtros muito restritivos (poucos candidatos passam). Considere usar **partial indexes** ou ajustar `ef_search`.

## Snippet em Go (pgx)

```go
import (
    "github.com/jackc/pgx/v5"
    "github.com/pgvector/pgvector-go"
)

type ChunkStore struct{ conn *pgx.Conn }

func (s *ChunkStore) Insert(ctx context.Context, c Chunk) error {
    _, err := s.conn.Exec(ctx, `
        INSERT INTO chunks (text, embedding, source, metadata)
        VALUES ($1, $2, $3, $4)
    `, c.Text, pgvector.NewVector(c.Embedding), c.Source, c.Metadata)
    return err
}

func (s *ChunkStore) Search(ctx context.Context, queryVec []float32, k int) ([]Chunk, error) {
    rows, err := s.conn.Query(ctx, `
        SELECT id, text, source, metadata, 1 - (embedding <=> $1) AS sim
        FROM chunks
        ORDER BY embedding <=> $1
        LIMIT $2
    `, pgvector.NewVector(queryVec), k)
    if err != nil { return nil, err }
    defer rows.Close()
    
    var out []Chunk
    for rows.Next() {
        var c Chunk; var sim float32
        if err := rows.Scan(&c.ID, &c.Text, &c.Source, &c.Metadata, &sim); err != nil {
            return nil, err
        }
        c.Similarity = sim
        out = append(out, c)
    }
    return out, rows.Err()
}
```

## Inserção em batch

Para indexar muitos chunks, use COPY:

```go
rows := pgx.CopyFromSlice(len(chunks), func(i int) ([]any, error) {
    c := chunks[i]
    return []any{c.Text, pgvector.NewVector(c.Embedding), c.Source}, nil
})

_, err := conn.CopyFrom(ctx, pgx.Identifier{"chunks"}, []string{"text","embedding","source"}, rows)
```

Ordem de magnitude mais rápido que INSERTs separados.

## Tuning de performance

### Memória
HNSW guarda o índice na RAM (compartilhado com cache). Calcule: `~(d * 4 bytes + m * 4 bytes) * n_rows`.
Para 10M vetores 1536 dim com m=16: ~70 GB — você precisa de muita RAM ou particionar.

### work_mem e maintenance_work_mem
Para construir índices grandes:
```sql
SET maintenance_work_mem = '8GB';
CREATE INDEX ON chunks USING hnsw (embedding vector_cosine_ops);
```

### Particionamento
Para datasets gigantes:
```sql
CREATE TABLE chunks (...) PARTITION BY HASH (source);
CREATE TABLE chunks_p0 PARTITION OF chunks FOR VALUES WITH (MODULUS 4, REMAINDER 0);
-- ...
```

Cada partição tem seu índice HNSW.

## Alternativas a pgvector

### Qdrant
- Escrito em Rust, super rápido
- Cliente Go oficial via gRPC
- Filtros ricos, payloads JSON
- Self-hosted (gratuito) ou cloud
- Bom quando você quer um vector DB dedicado

### Weaviate
- Schema-driven, GraphQL-like queries
- Suporta múltiplas modalidades (texto, imagem)
- Self-hosted ou cloud

### Pinecone
- SaaS managed
- Fácil de usar
- Caro em escala
- Sem versão self-hosted

### Milvus
- Open source, escalável
- Mais complexo de operar
- Bom para escala extrema

### Redis Stack (RediSearch + vector)
- Latência ultra-baixa
- Limitado em features de query
- Bom para casos onde Redis já está no stack

### Elasticsearch / OpenSearch
- Híbrido nativo: BM25 + kNN vetorial
- Bom para cases que querem busca lexical forte

### Em memória (FAISS via cgo, ou puro Go)
- Sem persistência (você gere)
- Útil para protótipos ou datasets pequenos in-memory

## Decisão prática

| Caso | Escolha |
|------|---------|
| Já tenho Postgres, < 10M vetores | pgvector |
| Quero dedicar serviço, controle total | Qdrant |
| Quero managed, sem dor de operar | Pinecone |
| Híbrido BM25+vetor é prioridade | OpenSearch |
| Protótipo rápido | Em memória |

## Backup e re-indexação

### Backup
pgvector é só Postgres — `pg_dump` funciona, mas o tipo `vector` exige a extensão no destino:
```bash
pg_dump --no-owner --no-privileges meudb > backup.sql
```

### Re-indexação (mudança de modelo)
Se mudar o modelo de embedding:
1. Crie nova coluna ou tabela
2. Re-embeddar todos os textos
3. Atualizar
4. Atualizar índice
5. Atualizar config no aplicativo

Faça gradualmente em produção: dual-write durante transição.

## Métricas e monitoramento

Acompanhe:
- **Tempo de query (p95, p99)**
- **Recall** (compare resultados aproximados com brute-force em amostra)
- **Tamanho do índice** vs RAM disponível
- **Hit/miss de cache** (Postgres shared_buffers)

## Armadilhas comuns

1. **Índice errado para o operador**: índice criado com `vector_l2_ops` mas query usa `<=>` (cosine) → não usa índice.
2. **Dimensão errada**: insert com vetor de tamanho diferente do declarado → erro.
3. **HNSW em RAM insuficiente**: queries ficam lentíssimas com swap. Monitore.
4. **Filtros sem índice**: combinação ruim de filtro + vetorial gera scan. Crie índices em colunas de filtro.
5. **Atualização sem REINDEX**: índices HNSW degradam com muitos updates/deletes. Reindex periodicamente.
6. **Não definir `ef_search`**: padrão pode ser conservador para seu caso.

## Conexões

- Pré-requisito: `11-embeddings-em-profundidade.md`, `12-rag-arquitetura.md`
- Próximo: `14-rag-avancado.md`
