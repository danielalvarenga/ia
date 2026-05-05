# 09 — Streaming, Erros e Resiliência

> **Fase**: Fase 2 — LLM básico &nbsp;·&nbsp; **Leitura**: 25min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 08
>
> **Você aprende**: Streaming, retries, rate limits, observability básica

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

- **Streaming**: receber a resposta do LLM **token a token** (ou em chunks pequenos), em vez de esperar a resposta completa.
- **Resiliência**: lidar com falhas (rate limit, timeout, erro 5xx, schema inválido) de forma que o sistema se recupere graciosamente.

## Por que importa

LLMs respondem **lentamente** comparados a APIs tradicionais (segundos a minutos para respostas longas). Streaming melhora UX dramaticamente. E como APIs falham, retries e tratamento de erro são pré-requisito de produção.

## Streaming

### Como funciona

A API mantém uma conexão HTTP aberta (geralmente Server-Sent Events) e envia eventos conforme o modelo gera:

```
event: message_start
data: {"id": "msg_01...", ...}

event: content_block_start
data: {"index": 0, "content_block": {"type": "text", "text": ""}}

event: content_block_delta
data: {"index": 0, "delta": {"type": "text_delta", "text": "Olá"}}

event: content_block_delta
data: {"index": 0, "delta": {"type": "text_delta", "text": ", "}}

event: content_block_delta
data: {"index": 0, "delta": {"type": "text_delta", "text": "como"}}

...

event: message_stop
data: {}
```

Você concatena os deltas para reconstruir a resposta.

### Vantagens
- **Latência percebida**: usuário vê tokens aparecerem imediatamente.
- **Fail fast**: pode cancelar cedo se a resposta saiu fora do esperado.
- **Streaming UI**: chats com efeito de digitação.

### Desvantagens
- **Mais complexo de implementar**
- **Requer manter conexão aberta** (gerenciamento de timeout)
- **Tool use streaming é mais difícil**: o modelo não terminou de decidir até o fim

### Padrão Go com canais

Streaming é caso de uso ideal para canais Go:

```go
func streamResponse(ctx context.Context, prompt string) <-chan string {
    out := make(chan string)
    go func() {
        defer close(out)
        stream := client.Messages.NewStreaming(ctx, anthropic.MessageNewParams{
            Model:     anthropic.F("claude-3-5-sonnet-20241022"),
            MaxTokens: anthropic.F(int64(1024)),
            Messages:  anthropic.F([]anthropic.MessageParam{anthropic.NewUserMessage(anthropic.NewTextBlock(prompt))}),
        })
        for stream.Next() {
            event := stream.Current()
            if delta, ok := event.AsContentBlockDelta(); ok {
                if td, ok := delta.Delta.AsTextDelta(); ok {
                    select {
                    case out <- td.Text:
                    case <-ctx.Done():
                        return
                    }
                }
            }
        }
        if err := stream.Err(); err != nil {
            // logar/propagar
        }
    }()
    return out
}

// Uso:
for chunk := range streamResponse(ctx, "Conte uma história curta") {
    fmt.Print(chunk)
}
```

### Streaming + tool use

Em Anthropic, durante streaming você pode receber blocos `tool_use` parcialmente. Você só executa a tool **após o bloco fechar**:

```
content_block_start (tool_use)
content_block_delta (input_json_delta) — JSON parcial
content_block_delta (input_json_delta) — mais JSON
content_block_stop — agora você tem o JSON completo
```

## Erros e resiliência

### Tipos de erro

| Erro | Causa | Estratégia |
|------|-------|-----------|
| 401 Unauthorized | Chave inválida | Verificar config, abortar |
| 429 Rate limit | Limite atingido | Backoff exponencial + retry |
| 500/502/503 | Erro do provedor | Backoff + retry |
| 529 Overloaded (Anthropic) | Provedor sobrecarregado | Backoff + retry, considerar fallback |
| Timeout | Resposta demorou | Aumentar timeout, ou abortar |
| Context length exceeded | Input grande demais | Truncar/resumir input |
| Invalid request | Schema/parâmetro errado | Não retentar, corrigir |
| Tool result malformatted | Saída quebrou parser | Validar antes de enviar |

### Retry com backoff exponencial

```go
func callWithRetry(ctx context.Context, req Request) (Response, error) {
    var resp Response
    var err error
    backoff := 500 * time.Millisecond
    maxAttempts := 5
    
    for attempt := 0; attempt < maxAttempts; attempt++ {
        resp, err = client.Call(ctx, req)
        if err == nil {
            return resp, nil
        }
        
        if !isRetryable(err) {
            return resp, err
        }
        
        // jitter para evitar thundering herd
        sleep := backoff + time.Duration(rand.Int63n(int64(backoff)))
        
        select {
        case <-time.After(sleep):
            backoff *= 2
        case <-ctx.Done():
            return resp, ctx.Err()
        }
    }
    return resp, fmt.Errorf("máximo de tentativas: %w", err)
}

func isRetryable(err error) bool {
    var apiErr *anthropic.Error
    if errors.As(err, &apiErr) {
        return apiErr.StatusCode == 429 ||
               apiErr.StatusCode == 529 ||
               apiErr.StatusCode >= 500
    }
    // timeouts e erros de rede
    return errors.Is(err, context.DeadlineExceeded) ||
           strings.Contains(err.Error(), "connection")
}
```

### Rate limits

Provedores limitam:
- **Requests por minuto** (RPM)
- **Tokens por minuto** (TPM)
- **Tokens por dia** (TPD)

Anthropic e OpenAI retornam headers como:
```
anthropic-ratelimit-requests-limit: 1000
anthropic-ratelimit-requests-remaining: 850
anthropic-ratelimit-requests-reset: 2025-01-01T12:00:00Z
```

Use esses headers para **autoregular**:
```go
if remaining < 10 {
    time.Sleep(timeUntilReset)
}
```

### Timeouts

Sempre defina timeout no contexto:
```go
ctx, cancel := context.WithTimeout(ctx, 60*time.Second)
defer cancel()
```

LLMs podem demorar mais que APIs comuns. 30-120s são razoáveis para chat. Para streaming, use timeout **mais longo no overall** mas **timeout por chunk** mais curto.

### Circuit breaker

Se o provedor está fora, parar de tentar economiza tempo:

```go
import "github.com/sony/gobreaker"

cb := gobreaker.NewCircuitBreaker(gobreaker.Settings{
    Name:        "anthropic",
    MaxRequests: 3,
    Timeout:     30 * time.Second,
    ReadyToTrip: func(c gobreaker.Counts) bool {
        return c.ConsecutiveFailures > 5
    },
})

resp, err := cb.Execute(func() (any, error) {
    return client.Call(ctx, req)
})
```

### Fallback

Tem orçamento? Tenha fallback entre provedores ou modelos:

```
1. Tenta Claude 3.5 Sonnet
2. Se 529, tenta GPT-4o
3. Se ambos falham, devolve mensagem de erro amigável
```

Cuidado: prompts otimizados para um modelo podem não funcionar igual em outro. Teste.

## Observabilidade básica

Mesmo na Fase 2, instrumente:

```go
type CallMetrics struct {
    Model       string
    InputTokens int
    OutputTokens int
    Latency     time.Duration
    Cost        float64
    Error       error
}

func instrumentedCall(ctx context.Context, req Request) (Response, error) {
    start := time.Now()
    resp, err := client.Call(ctx, req)
    
    metric := CallMetrics{
        Model:        req.Model,
        InputTokens:  resp.Usage.InputTokens,
        OutputTokens: resp.Usage.OutputTokens,
        Latency:      time.Since(start),
        Cost:         computeCost(resp.Usage),
        Error:        err,
    }
    metricsExporter.Emit(metric)
    return resp, err
}
```

Aprofundamento em `21-observabilidade-eval.md`.

## Cancelamento

Use `context.Context` em todas as chamadas para suportar cancelamento:

```go
ctx, cancel := context.WithCancel(parentCtx)

// Algum sinal de cancelamento (ex: usuário fechou conexão)
go func() {
    <-userClosed
    cancel()
}()

resp, err := client.Call(ctx, req)
// SDK respeita ctx.Done() e fecha o stream
```

Em streaming, isso é especialmente importante: se o usuário abandona, você economiza tokens (e dinheiro).

## Padrões de produção

### 1. Idempotency keys
Para tools que escrevem (ex: enviar email), passe `idempotency_key` para evitar duplicação em retries.

### 2. Dead letter queue
Se uma chamada falha após retries, persista para análise/reprocesso.

### 3. Quota por usuário/tenant
Não deixe um usuário consumir toda sua quota:
```go
limiter := rate.NewLimiter(10, 20) // 10 req/s, burst 20
if !limiter.Allow() { return ErrThrottled }
```

### 4. Circuit-aware streaming
Em streaming, abortar cedo se chunks param de chegar:
```go
ticker := time.NewTicker(10 * time.Second)
for {
    select {
    case chunk := <-stream:
        // processa
        ticker.Reset(10 * time.Second)
    case <-ticker.C:
        cancel() // sem chunk em 10s = aborta
        return ErrStalled
    }
}
```

## Armadilhas comuns

1. **Retry de erros não-retriáveis**: 400/401 não vão melhorar com retry. Não desperdice tentativas.
2. **Backoff sem jitter**: clientes sincronizados retornam todos juntos, refazendo o congestionamento.
3. **Timeout curto em streaming**: stream pode demorar mais que `30s` no overall, embora chunks cheguem rápido.
4. **Esquecer de fechar streams**: leak de conexão. Use `defer stream.Close()`.
5. **Não logar usage tokens**: você só vai descobrir o estouro do orçamento na fatura.

## Conexões

- Anterior: `08-tool-use-function-calling.md`
- Próximo: `10-structured-output.md`
- Aprofundamento produção: `21-observabilidade-eval.md`, `23-custos-e-latencia.md`
