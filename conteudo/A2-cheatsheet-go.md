# A2 — Cheatsheet de Bibliotecas Go para IA

> **Fase**: Apêndice &nbsp;·&nbsp; **Leitura**: consulta &nbsp;·&nbsp; **Nível**: referência &nbsp;·&nbsp; **Pré-requisitos**: —
>
> **Você aprende**: Bibliotecas Go para IA: SDKs, snippets, padrões

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


Referência rápida das libs Go usadas no plano. Sempre verifique versão atual antes de usar.

## SDK Anthropic (Claude)

**Repo**: `github.com/anthropics/anthropic-sdk-go`

```bash
go get github.com/anthropics/anthropic-sdk-go
```

### Básico
```go
import (
    "context"
    "github.com/anthropics/anthropic-sdk-go"
    "github.com/anthropics/anthropic-sdk-go/option"
)

client := anthropic.NewClient(
    option.WithAPIKey(os.Getenv("ANTHROPIC_API_KEY")),
)

msg, err := client.Messages.New(ctx, anthropic.MessageNewParams{
    Model:     anthropic.F(anthropic.ModelClaude3_5SonnetLatest),
    MaxTokens: anthropic.F(int64(1024)),
    Messages: anthropic.F([]anthropic.MessageParam{
        anthropic.NewUserMessage(anthropic.NewTextBlock("Olá")),
    }),
})
```

### Streaming
```go
stream := client.Messages.NewStreaming(ctx, params)
for stream.Next() {
    event := stream.Current()
    switch ev := event.AsUnion().(type) {
    case anthropic.ContentBlockDeltaEvent:
        if td, ok := ev.Delta.AsUnion().(anthropic.TextDelta); ok {
            fmt.Print(td.Text)
        }
    }
}
if err := stream.Err(); err != nil { /* ... */ }
```

### Tool use
```go
tools := []anthropic.ToolUnionUnionParam{
    anthropic.ToolParam{
        Name:        anthropic.F("get_weather"),
        Description: anthropic.F("Pega tempo de uma cidade"),
        InputSchema: anthropic.F(interface{}(map[string]any{
            "type": "object",
            "properties": map[string]any{
                "city": map[string]any{"type": "string"},
            },
            "required": []string{"city"},
        })),
    },
}
// Adicionar Tools: anthropic.F(tools) em MessageNewParams
```

### Prompt caching
```go
SystemPrompt: anthropic.F([]anthropic.TextBlockParam{{
    Type: anthropic.F(anthropic.TextBlockParamTypeText),
    Text: anthropic.F(longSystemPrompt),
    CacheControl: anthropic.F(anthropic.CacheControlEphemeralParam{
        Type: anthropic.F(anthropic.CacheControlEphemeralTypeEphemeral),
    }),
}})
```

## SDK OpenAI

**Repo**: `github.com/openai/openai-go`

```bash
go get github.com/openai/openai-go
```

```go
import "github.com/openai/openai-go"

client := openai.NewClient(
    option.WithAPIKey(os.Getenv("OPENAI_API_KEY")),
)

resp, err := client.Chat.Completions.New(ctx, openai.ChatCompletionNewParams{
    Model: openai.F(openai.ChatModelGPT4o),
    Messages: openai.F([]openai.ChatCompletionMessageParamUnion{
        openai.UserMessage("Olá"),
    }),
})
```

### Embeddings (usado em RAG)
```go
emb, err := client.Embeddings.New(ctx, openai.EmbeddingNewParams{
    Model: openai.F(openai.EmbeddingModelTextEmbedding3Small),
    Input: openai.F[openai.EmbeddingNewParamsInputUnion](
        openai.EmbeddingNewParamsInputArrayOfStrings{"texto1", "texto2"},
    ),
})
// emb.Data[i].Embedding → []float64
```

## MCP (Model Context Protocol)

**Repo**: `github.com/modelcontextprotocol/go-sdk`

```bash
go get github.com/modelcontextprotocol/go-sdk
```

### Servidor MCP
```go
import (
    "github.com/modelcontextprotocol/go-sdk/mcp"
)

server := mcp.NewServer(&mcp.Implementation{
    Name:    "meu-servidor",
    Version: "0.1.0",
}, nil)

mcp.AddTool(server, &mcp.Tool{
    Name:        "soma",
    Description: "soma dois números",
}, func(ctx context.Context, req *mcp.CallToolRequest, args SomaArgs) (*mcp.CallToolResult, any, error) {
    return &mcp.CallToolResult{
        Content: []mcp.Content{&mcp.TextContent{Text: fmt.Sprint(args.A + args.B)}},
    }, nil, nil
})

if err := server.Run(ctx, &mcp.StdioTransport{}); err != nil { ... }
```

### Cliente MCP
```go
client := mcp.NewClient(&mcp.Implementation{Name: "meu-cliente"}, nil)
session, _ := client.Connect(ctx, &mcp.StdioTransport{...}, nil)
defer session.Close()

tools, _ := session.ListTools(ctx, nil)
result, _ := session.CallTool(ctx, &mcp.CallToolParams{
    Name: "soma",
    Arguments: map[string]any{"a": 2, "b": 3},
})
```

## Ollama

**Repo**: `github.com/ollama/ollama/api`

```bash
go get github.com/ollama/ollama/api
```

```go
import "github.com/ollama/ollama/api"

client, _ := api.ClientFromEnvironment()  // usa OLLAMA_HOST

req := &api.GenerateRequest{
    Model:  "llama3.2",
    Prompt: "Por que o céu é azul?",
}
err := client.Generate(ctx, req, func(resp api.GenerateResponse) error {
    fmt.Print(resp.Response)
    return nil
})
```

### Chat
```go
chatReq := &api.ChatRequest{
    Model: "llama3.2",
    Messages: []api.Message{
        {Role: "user", Content: "olá"},
    },
}
client.Chat(ctx, chatReq, func(resp api.ChatResponse) error {
    fmt.Print(resp.Message.Content)
    return nil
})
```

### Embedding
```go
er := &api.EmbeddingRequest{
    Model:  "nomic-embed-text",
    Prompt: "texto",
}
resp, _ := client.Embeddings(ctx, er)
// resp.Embedding → []float64
```

## pgvector + pgx

**Repos**:
- `github.com/pgvector/pgvector-go`
- `github.com/jackc/pgx/v5`

```bash
go get github.com/pgvector/pgvector-go
go get github.com/jackc/pgx/v5
```

### Setup DB (SQL)
```sql
CREATE EXTENSION vector;
CREATE TABLE chunks (
    id BIGSERIAL PRIMARY KEY,
    content TEXT,
    embedding vector(1536)
);
CREATE INDEX ON chunks USING hnsw (embedding vector_cosine_ops);
```

### Inserir
```go
import (
    "github.com/jackc/pgx/v5/pgxpool"
    "github.com/pgvector/pgvector-go"
)

pool, _ := pgxpool.New(ctx, os.Getenv("DATABASE_URL"))

embedding := pgvector.NewVector(vec)  // vec []float32
_, err := pool.Exec(ctx,
    "INSERT INTO chunks (content, embedding) VALUES ($1, $2)",
    content, embedding)
```

### Buscar similar
```go
queryVec := pgvector.NewVector(qvec)
rows, _ := pool.Query(ctx,
    `SELECT content, embedding <=> $1 AS distance
     FROM chunks
     ORDER BY embedding <=> $1
     LIMIT 5`, queryVec)
defer rows.Close()
for rows.Next() {
    var content string
    var distance float64
    rows.Scan(&content, &distance)
}
```

Operadores:
- `<=>` cosine distance
- `<->` L2 (euclidiana)
- `<#>` inner product (negativo)

## CLI / TUI helpers

### Cobra (CLI framework)
**Repo**: `github.com/spf13/cobra`
```bash
go get github.com/spf13/cobra@latest
```

### Bubble Tea (TUI)
**Repo**: `github.com/charmbracelet/bubbletea`
```bash
go get github.com/charmbracelet/bubbletea
```

### Lip Gloss (styling)
**Repo**: `github.com/charmbracelet/lipgloss`

## JSON Schema validação

**Repo**: `github.com/santhosh-tekuri/jsonschema/v6`

```go
import "github.com/santhosh-tekuri/jsonschema/v6"

c := jsonschema.NewCompiler()
sch, _ := c.Compile("schema.json")
err := sch.Validate(data)
```

Útil para validar structured output do LLM.

## Logging estruturado

### slog (stdlib)
```go
import "log/slog"

logger := slog.New(slog.NewJSONHandler(os.Stdout, nil))
logger.Info("llm_call",
    "model", "claude-3-5-sonnet",
    "input_tokens", 1234,
    "output_tokens", 567,
    "duration_ms", 1500,
)
```

### zerolog
**Repo**: `github.com/rs/zerolog`

## Tracing / OpenTelemetry

```bash
go get go.opentelemetry.io/otel
go get go.opentelemetry.io/otel/sdk
go get go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc
```

```go
import "go.opentelemetry.io/otel"

tracer := otel.Tracer("devassist")
ctx, span := tracer.Start(ctx, "llm.call")
defer span.End()
span.SetAttributes(
    attribute.String("model", "claude-3-5-sonnet"),
    attribute.Int("tokens.input", 1234),
)
```

## HTTP / Retries

### retry-go
**Repo**: `github.com/avast/retry-go/v4`

```go
err := retry.Do(
    func() error { return callLLM() },
    retry.Attempts(3),
    retry.Delay(time.Second),
    retry.DelayType(retry.BackOffDelay),
)
```

## Concorrência útil

### errgroup
```go
import "golang.org/x/sync/errgroup"

g, ctx := errgroup.WithContext(ctx)
for _, q := range queries {
    q := q
    g.Go(func() error {
        return process(ctx, q)
    })
}
if err := g.Wait(); err != nil { ... }
```

### semaphore
```go
import "golang.org/x/sync/semaphore"

sem := semaphore.NewWeighted(5)  // max 5 concurrent
sem.Acquire(ctx, 1)
go func() {
    defer sem.Release(1)
    // chamada LLM
}()
```

## Markdown / Output

### glamour (renderiza markdown no terminal)
**Repo**: `github.com/charmbracelet/glamour`

```go
out, _ := glamour.Render(markdownText, "dark")
fmt.Println(out)
```

## Testes

### testify
```bash
go get github.com/stretchr/testify
```

```go
import "github.com/stretchr/testify/require"

require.NoError(t, err)
require.Equal(t, expected, actual)
```

### golden files
Padrão para validar output:
```go
expected, _ := os.ReadFile("testdata/foo.golden")
require.Equal(t, string(expected), actual)
```

## Configuração

### viper
**Repo**: `github.com/spf13/viper` (para config files complexas)

### Para casos simples
- `os.Getenv` + `flag` da stdlib
- `github.com/caarlos0/env/v11` (env vars com tags)

## Resumo: stack mínimo para DevAssist

```go
require (
    github.com/anthropics/anthropic-sdk-go    // LLM
    github.com/openai/openai-go               // embeddings
    github.com/jackc/pgx/v5                   // postgres
    github.com/pgvector/pgvector-go           // vector ops
    github.com/modelcontextprotocol/go-sdk    // MCP (fase 4)
    github.com/ollama/ollama/api              // local (opcional)
    github.com/spf13/cobra                    // CLI
    github.com/charmbracelet/bubbletea        // TUI (opcional)
)
```

Mantenha dependências enxutas. Cada lib é débito.

## Conexões

- Pré-requisitos: todos os docs anteriores
- Próximo passo: começar a implementar DevAssist conforme `PLAN.md`
