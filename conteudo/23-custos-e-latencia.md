# 23 — Engenharia de Custos e Latência

> **Fase**: Fase 5 — Produção &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 04, 05, 09
>
> **Você aprende**: Engenharia de custo e latência em LLMs e agentes

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

- **Custo**: gasto monetário por chamada/usuário/feature, dominado por tokens consumidos.
- **Latência**: tempo entre request e resposta completa (e TTFT = time to first token).

Ambos são **trade-offs centrais** com qualidade. Um sistema bom equilibra os três.

## Por que importa

Em produção, a fatura cresce silenciosamente:
- Histórico de conversa infla
- Eval custa
- Retries gastam
- Agentes iteram

Latência alta mata UX. 5s de espera num chat é eternidade.

## Calculando custo

### Por chamada
```
custo = (input_tokens × preço_input + output_tokens × preço_output) / 1.000.000
```

Tabela aproximada (USD por 1M tokens, 2025, **verifique sempre**):

| Modelo | Input | Output |
|--------|-------|--------|
| Claude 3.5 Sonnet | 3.00 | 15.00 |
| Claude 3.5 Haiku | 1.00 | 5.00 |
| Claude 3 Opus | 15.00 | 75.00 |
| GPT-4o | 2.50 | 10.00 |
| GPT-4o mini | 0.15 | 0.60 |
| GPT-4 Turbo | 10.00 | 30.00 |
| Gemini 1.5 Pro | 1.25 | 5.00 |
| Embeddings (3-small) | 0.02 | — |

Output é tipicamente 3-5x mais caro que input. Reduzir output economiza.

### Por usuário/feature
```
total = Σ chamadas
```

Trace por user_id, feature_tag, etc.

### Em agentes
Custo cresce com iterações:
```
custo_total = Σ_iter (input_iter + output_iter)
```

Cada iteração re-envia todo histórico → custo é **quadrático no nº de iterações** se não otimizar.

## Estratégias de redução de custo

### 1. Modelo certo para o trabalho
Não use Sonnet onde Haiku basta:
- Classificação simples → Haiku, GPT-4o-mini
- Extração de campos → mini
- Reasoning complexo, code → Sonnet, GPT-4o
- Tarefas de fronteira → Opus, GPT-4

Cascata: tente modelo barato primeiro, fallback para grande se baixa confiança.

### 2. Prompt enxuto
- Remova instruções redundantes
- Use few-shot só quando ajuda
- Resuma histórico longo
- Quebre tarefas (chamada menor cada uma)

### 3. RAG em vez de contexto longo
Em vez de mandar 50k tokens, recupere top-5 trechos (~2k tokens). Custo despenca, qualidade frequentemente sobe.

### 4. Prompt caching (Anthropic)

Anthropic permite cachear porções estáveis do prompt:
```go
SystemPrompt: anthropic.F([]anthropic.TextBlockParam{{
    Text: anthropic.F(longSystemPrompt),
    CacheControl: anthropic.F(anthropic.CacheControlEphemeralParam{
        Type: anthropic.F(anthropic.CacheControlEphemeralTypeEphemeral),
    }),
}})
```

- TTL ~5 min (refresh ao usar)
- Hits custam **10% do preço normal de input**
- Misses custam **125% do preço normal** (escrita)

Ideal para: agentes com system prompt longo + tools fixas.

### 5. Cache de respostas
Para queries determinísticas e repetidas:
```go
key := hash(model + prompt + params)
if cached, ok := cache.Get(key); ok {
    return cached
}
resp := llm.Call(...)
cache.Set(key, resp, ttl)
```

Custo zero em cache hit. Cuidado:
- T > 0 → mesma chave pode ter respostas diferentes (cache nem sempre justifica)
- Personalização → chave precisa incluir user

### 6. Batching
Para tarefas paralelas independentes (classificação em massa, embeddings):
- OpenAI Batch API: 50% desconto, latência até 24h
- Anthropic Batch (bedrock, etc.)

Para workloads não-real-time (ETL noturno).

### 7. Streaming early stop
Em chat, se usuário cancela, aborte:
```go
ctx, cancel := context.WithCancel(parentCtx)
go func() { <-userCloseSignal; cancel() }()
```

Economiza tokens não gerados.

### 8. Compressão de histórico
Em conversas longas, sumarize histórico antigo:
```
A cada N turnos:
  resumo = LLM("resuma esta conversa em 100 palavras: ...")
  histórico = [system, resumo, últimos K turnos]
```

Mantém custo constante com perda controlada.

### 9. Tool descriptions enxutas
Tools longas inflam input. Descrições devem ser claras mas concisas. Schemas focados.

### 10. max_tokens apertado
Defina realisticamente. Para classificação binária, 8 tokens basta. Não defaulte 4096 sempre.

### 11. Modelos locais para tarefas específicas
Classificação interna, embedding interno → Ollama. Reserve API externa para tarefas que precisam.

### 12. Eval em subset

Não rode eval full em cada PR. Subset rápido em PR; full nightly.

## Latência: de onde vem

```
[Cliente] → [Rede] → [Provedor] → [Modelo (geração)] → [Rede] → [Cliente]
```

Decomposição típica para Claude Sonnet, prompt 2k input, 500 output:
- Rede ida + volta: ~100-300ms
- Tempo de fila no provedor: 0-1s (varia)
- TTFT (primeiro token): 500ms-1500ms
- Tokens/s gerados: ~50-100 tok/s para modelos grandes
- Total: **3-8s** para resposta completa

Modelos pequenos (Haiku, GPT-4o-mini) são mais rápidos: TTFT 200-500ms, ~150-300 tok/s.

## Estratégias de redução de latência

### 1. Streaming
TTFT importa mais que tempo total. Stream para o usuário começar a ver imediatamente.

### 2. Modelo rápido
Haiku, mini → 2-3x mais rápido que Sonnet/4o.

### 3. Output curto
LLM passa a maior parte do tempo gerando. Pedidos curtos respondem rapidamente.

```
"Responda em UMA frase" → 300ms
"Responda detalhadamente" → 5s
```

### 4. Paralelização
Em agentes, chamadas paralelas (tools independentes, multi-agent) reduzem wall-clock:
```go
var wg sync.WaitGroup
for _, q := range queries {
    wg.Add(1)
    go func(q string) {
        defer wg.Done()
        // chamada paralela
    }(q)
}
wg.Wait()
```

### 5. Prompt caching (Anthropic)
Hits são também **mais rápidos** (skip processamento de prefix).

### 6. Speculative decoding (provedor)
Algumas APIs ou runtimes locais usam um modelo pequeno para "adivinhar" tokens, validando com modelo grande. Acelera. Você não controla diretamente, mas alguns provedores oferecem.

### 7. Edge / proximidade
- Use região do provedor mais próxima
- Mantenha conexões persistentes (HTTP/2, keep-alive)

### 8. Skip retry desnecessário
Retry adiciona latência. Não retente erros não-retriáveis.

## Trade-offs

| Mudança | Custo | Latência | Qualidade |
|---------|-------|----------|-----------|
| Modelo menor | ↓ | ↓ | ↓ |
| Streaming | = | TTFT ↓ | = |
| RAG vs contexto longo | ↓ | ↓ | ≈ ou ↑ |
| Mais retries | ↑ | ↑ | ↑ |
| Output longo | ↑ | ↑ | depende |
| Prompt cache | ↓ | ↓ | = |
| Cache de resposta | ↓ | ↓↓ | risco |

## Padrões de produção

### Budget guardrails
```go
// Limita custo por requisição
if estimatedCost(req) > maxCostPerRequest {
    return ErrTooExpensive
}

// Limita custo total por usuário/dia
if userDailyCost(user) > userDailyLimit {
    return ErrQuotaExceeded
}
```

### SLO de latência
Defina:
- p50 < 2s
- p95 < 8s
- p99 < 15s

Alerte se violar. Optimize quando degradar.

### Observabilidade de custo
Dashboard com:
- Custo total (hora, dia, mês)
- Top users / features por custo
- Tokens médios input/output
- Hit rate de prompt cache

### Alertas
- Custo/hora > X → alerta
- p95 latência > Y → alerta

## Otimizações específicas para agentes

Agentes inflacionam custo facilmente. Foque em:

### 1. Limitar iterações
`max_iters` razoável (5-15). Acima disso, geralmente é loop.

### 2. Tools enxutas
Descrições concisas. Schemas mínimos. Outputs resumidos antes de devolver ao LLM.

### 3. Compactar tool outputs
Não devolva 50KB de log cru:
```go
return summarizeForLLM(rawOutput, maxTokens)
```

### 4. Prompt cache
System + tools + few-shot → coloque em cache. Em agentes longos, economia compensa muito.

### 5. Modelo certo por subagent
Orchestrator com Sonnet; workers com Haiku quando viável.

### 6. Detectar loops
Se mesma tool com mesmos args N vezes seguidas → abort.

## Snippet: rastreamento de custo em Go

```go
type CostTracker struct {
    mu     sync.Mutex
    total  float64
    perTag map[string]float64
}

func (c *CostTracker) Track(model string, inT, outT int, tags map[string]string) {
    cost := computeCost(model, inT, outT)
    c.mu.Lock()
    defer c.mu.Unlock()
    c.total += cost
    for k, v := range tags {
        c.perTag[k+":"+v] += cost
    }
}

func computeCost(model string, inT, outT int) float64 {
    p := prices[model]
    return float64(inT)/1e6*p.Input + float64(outT)/1e6*p.Output
}
```

## Quando otimizar

Premature optimization aplica:
1. **Faça funcionar primeiro** com modelo capaz e prompt direto
2. **Meça** custo e latência
3. **Identifique gargalos** (qual chamada custa mais?)
4. **Otimize** o gargalo
5. **Repita**

Não comece otimizando antes de medir.

## Cost ceiling como feature

Em alguns produtos, expor "modo econômico" vs "modo de qualidade":
- Econômico: Haiku, RAG menor, max_iters menor
- Qualidade: Sonnet, RAG amplo, sem limite

Usuário escolhe. Você instrumenta.

## Exemplo numérico

Cenário: chat com RAG, 1000 queries/dia, prompt típico 5k tokens, resposta 500 tokens, Sonnet:

```
input:  1000 × 5k × $3 / 1M  = $15
output: 1000 × 500 × $15 / 1M = $7.5
total:  $22.5/dia ≈ $675/mês
```

Otimizações:
- RAG reduz para 2k input → $6 + $7.5 = $13.5 (-40%)
- Prompt cache hits 80% sobre 1k tokens fixos → -10%
- Output em média 300 → $13.5 + $4.5 = $18 (-20%)

Cumulativo, fica em ~$280/mês. Mensurável, sustentável.

## Armadilhas comuns

1. **Default `max_tokens` alto**: respostas longas inflacionam.
2. **Histórico crescendo**: contexto sobe linearmente sem reset.
3. **Eval rodando demais**: full eval em CI roda em cada PR = $$$.
4. **Cache de prompt sem hit**: você paga 25% extra na escrita sem o desconto na leitura. Verifique hit rate.
5. **Modelo overkill**: Opus para classificar texto = exagero.
6. **Sem alerta de orçamento**: descobre na fatura.
7. **Retry sem cap**: 5 retries × erro caro = 5x.

## Conexões

- Pré-requisitos: `04-tokens-embeddings-contexto.md`, `05-parametros-de-geracao.md`, `09-streaming-e-erros.md`, `21-observabilidade-eval.md`
- Aprofundamento: `20-llms-locais.md` (alternativa para custo zero por inferência)
- Final dos conceitos. Apêndices: `A1-glossario.md`, `A2-cheatsheet-go.md`
