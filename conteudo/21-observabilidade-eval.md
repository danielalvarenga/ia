# 21 — Observabilidade e Avaliação

> **Fase**: Fase 5 — Produção &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: avançado &nbsp;·&nbsp; **Pré-requisitos**: 16
>
> **Você aprende**: Tracing, métricas, eval datasets e regression

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

- **Observabilidade**: capacidade de **inspecionar e diagnosticar** o comportamento do sistema LLM em produção via logs, métricas e traces.
- **Avaliação (eval)**: medição **sistemática e reproduzível** da qualidade das saídas do LLM contra critérios definidos.

Sem essas duas, você está voando às cegas.

## Por que importa

LLMs são:
- **Probabilísticos** (mesma entrada → saídas diferentes)
- **Caros** (cada chamada custa)
- **Sensíveis** a mudanças sutis (modelo, prompt, parâmetro)

Sem observabilidade você não consegue:
- Diagnosticar regressões
- Entender custo real
- Detectar bugs sutis em agentes (loops, tool errors)

Sem eval você não consegue:
- Saber se uma mudança melhorou ou piorou
- Comparar prompts/modelos/abordagens
- Detectar drift de qualidade ao longo do tempo

## Observabilidade

### Dimensões a observar

1. **Logs estruturados**: cada chamada com input, output, parâmetros, metadata.
2. **Métricas**: latência, custo, tokens, erros, taxa de sucesso.
3. **Traces**: para agentes/multi-step, ver toda a árvore de chamadas.
4. **Eventos**: tool calls, decisões, fallbacks, retries.

### Esquema mínimo de log

```json
{
  "timestamp": "2025-01-15T10:30:45Z",
  "request_id": "req_abc",
  "user_id": "...",
  "session_id": "...",
  "operation": "agent.iteration",
  "model": "claude-3-5-sonnet-20241022",
  "input_tokens": 1234,
  "output_tokens": 567,
  "latency_ms": 4321,
  "cost_usd": 0.012,
  "temperature": 0.0,
  "input": "<prompt truncado ou hash>",
  "output": "<resposta truncada ou hash>",
  "tool_calls": [{"name": "search", "duration_ms": 120}],
  "stop_reason": "end_turn",
  "error": null
}
```

Cuidado com PII e dados sensíveis. Hashie ou mascare antes de logar.

### Snippet em Go (logger estruturado)

```go
import "log/slog"

func instrumented(ctx context.Context, req Req, fn func() (Resp, error)) (Resp, error) {
    start := time.Now()
    resp, err := fn()
    
    cost := computeCost(resp.Usage)
    slog.InfoContext(ctx, "llm_call",
        "model", req.Model,
        "input_tokens", resp.Usage.InputTokens,
        "output_tokens", resp.Usage.OutputTokens,
        "latency_ms", time.Since(start).Milliseconds(),
        "cost_usd", cost,
        "temperature", req.Temperature,
        "stop_reason", resp.StopReason,
        "error", errOrNil(err),
    )
    return resp, err
}
```

### Tracing (OpenTelemetry)

Para agentes, cada iteração e cada tool call viram **spans** em uma trace:

```go
import "go.opentelemetry.io/otel"

ctx, span := otel.Tracer("agent").Start(ctx, "agent.run")
defer span.End()
span.SetAttributes(attribute.String("model", model))

for iter := 0; iter < max; iter++ {
    iterCtx, iterSpan := tracer.Start(ctx, "agent.iteration")
    // chamar LLM, executar tools (cada tool é span filho)
    iterSpan.End()
}
```

Visualize em Jaeger, Tempo, Honeycomb, etc.

### Plataformas dedicadas a LLM

- **Langfuse** (open source, self-host): tracing de LLMs, eval, prompt management
- **LangSmith** (LangChain): SaaS, integração natural com LangChain
- **Helicone** (open source): proxy que intercepta chamadas e logga
- **Phoenix** (Arize): tracing + eval
- **OpenLLMetry** (Traceloop): instrumentação OTel para LLMs
- **Honeycomb / DataDog**: APMs gerais com extensões LLM

### Langfuse self-hosted (recomendado no plano)

```yaml
# docker-compose.yml
services:
  langfuse-server:
    image: langfuse/langfuse:latest
    environment:
      DATABASE_URL: postgres://...
      NEXTAUTH_SECRET: ...
      SALT: ...
    ports:
      - "3000:3000"
```

Cliente Go: integra via SDK ou OTel.

## Métricas-chave

### Latência
- **TTFT (Time To First Token)**: quanto demora para começar a gerar (importante em streaming)
- **Total latency**: do request à última token
- **Per-iteration** (em agentes)

### Custo
- **Por requisição**
- **Por usuário/sessão**
- **Por dia/mês**
- **Por feature**

Calcule custo em tempo real para detectar explosões. Use tabela de preços por modelo:
```go
var prices = map[string]struct{ Input, Output float64 }{
    "claude-3-5-sonnet-20241022": {3.0, 15.0},  // por 1M tokens
    "gpt-4o": {2.5, 10.0},
}

func computeCost(model string, inT, outT int) float64 {
    p := prices[model]
    return float64(inT)/1e6 * p.Input + float64(outT)/1e6 * p.Output
}
```

### Tokens
- Input/output médio
- Distribuição (p50, p95, p99)
- Trends (input crescendo = histórico inflando)

### Erros
- **Taxa de erro**: 4xx, 5xx, timeouts
- **Tipos**: rate limit, context exceeded, malformed
- **Retry success rate**: quantas chamadas que deram erro foram resolvidas no retry

### Para agentes
- **Iterações por task**: distribuição
- **Tool error rate**: % de chamadas de tool com erro
- **Task completion rate**: tasks que terminaram normalmente
- **Hit max_iters**: % que estourou limite (sinal de loop)

## Avaliação (Eval)

### O ciclo

1. **Define golden set**: pares (input, expected) representativos
2. **Roda sistema** sobre golden set
3. **Compara** outputs com expected
4. **Reporta** métricas
5. **Itera** mudanças

### Tipos de comparação

#### Exata
```python
output == expected
```
Funciona para classificação e extração estruturada.

#### Regex / contém
```python
re.search(pattern, output)
```
Para casos onde forma exata varia mas substring é estável.

#### Fuzzy
- Distância de Levenshtein
- BLEU/ROUGE (tradução, sumarização) — métricas tradicionais NLP
- Embedding similarity entre output e expected

#### LLM-as-judge

Usa um LLM (geralmente top-tier: Claude, GPT-4) para julgar saídas:

```
Prompt do juiz:
"Você é um avaliador. Compare as duas respostas.

Pergunta: {q}
Resposta esperada: {expected}
Resposta gerada: {actual}

Avalie de 1-5 se a resposta gerada captura a essência da esperada.
Justifique. Retorne JSON: {score, reasoning}"
```

Pros: lida com semântica.
Contras: custa, varia, pode ter viés do próprio juiz.

Calibre comparando com avaliações humanas em amostra.

### Categorias de eval para RAG

- **Faithfulness**: resposta usa só o contexto?
- **Answer relevance**: responde à pergunta?
- **Context precision**: trechos recuperados foram úteis?
- **Context recall**: contexto cobre o necessário?

### Para agentes

- **Task success**: terminou com sucesso?
- **Tool selection**: escolheu tools corretas?
- **Efficiency**: número de iterações vs ótimo
- **Robustness**: lida com erros sem travar?

### Estrutura de eval em Go

```go
type EvalCase struct {
    Name     string
    Input    string
    Expected string
    Metadata map[string]any
}

type EvalResult struct {
    Case      EvalCase
    Output    string
    Score     float64
    Passed    bool
    Latency   time.Duration
    Cost      float64
    Reasoning string
}

func runEval(ctx context.Context, cases []EvalCase, sys System, judge Judge) []EvalResult {
    results := make([]EvalResult, 0, len(cases))
    for _, c := range cases {
        start := time.Now()
        out, _ := sys.Run(ctx, c.Input)
        score, reason := judge.Judge(ctx, c, out)
        results = append(results, EvalResult{
            Case: c, Output: out, Score: score,
            Passed: score >= 0.7, Latency: time.Since(start),
            Reasoning: reason,
        })
    }
    return results
}
```

Reporte agregado:
```
Eval em 50 casos:
  Pass rate: 84%
  Avg latency: 2.3s
  Avg cost: $0.012
  Failures (8 cases):
    - case_22: score 0.4 — "resposta omitiu fonte"
    - case_31: score 0.3 — "alucinou nome"
    ...
```

### Versionamento

Versione tudo:
- Prompts (git)
- Modelo (snapshot, não "latest")
- Golden set (git, com timestamps)
- Resultados de eval (artifacts)

Permite comparar runs.

### Eval em CI

Rode eval em PR/commit:
```yaml
# CI pipeline
- name: Run LLM eval
  run: go run ./eval -gold testdata/golden.json -out results.json
- name: Check regression
  run: go run ./eval -compare main.json results.json -threshold 0.05
```

Falha CI se passou de threshold de regressão.

### Custo de eval

Eval é caro: rodar 100 casos com top model + judge custa. Estratégias:
- **Subset rápido** em PR; full eval em main
- **Sample** stratificado em vez de full
- **Cache** outputs estáveis

### Online eval

Em produção, amostre saídas e avalie em tempo real:
```
Para cada N requisições, copia (input, output) para queue de eval
Worker consome queue, roda judge, registra score
```

Detecta drift sem onerar a maioria das requisições.

## Drift e A/B testing

### Drift
Qualidade caindo ao longo do tempo? Causas:
- Modelo do provedor atualizado silenciosamente
- Distribuição de inputs mudou
- Cache poisoning, base de conhecimento desatualizada

Detecte com eval contínua sobre golden set fixo + amostragem online.

### A/B
Roda duas versões (prompt A vs B; modelo X vs Y). Aleatoriza usuários. Compare métricas e custos.

```go
func chooseVariant(userID string) string {
    h := hash(userID) % 100
    if h < 50 { return "v1" }
    return "v2"
}
```

## Relatórios para humanos

Saídas de eval devem ser **legíveis**:

```markdown
# Eval Report — 2025-01-15

## Overview
- Cases: 50
- Pass rate: 84% (-2% vs last week)
- Avg latency: 2.3s
- Avg cost: $0.012

## Failures
1. case_22 (score 0.4): "resposta omitiu fonte"
   Input: ...
   Expected: ...
   Got: ...

## Comparison vs baseline
| Metric | Baseline | Current | Δ |
|--------|----------|---------|---|
| Pass rate | 86% | 84% | -2% |
| Cost | $0.011 | $0.012 | +9% |
```

Inclua exemplos de falhas para investigação.

## Padrões de produção

### Sampling de logs
Não logue 100% (custo de storage). Mas garanta:
- 100% de erros
- 100% de chamadas com latência > p99
- Amostra representativa do resto

### Tagging
Adicione tags em todas as chamadas para slicing:
```
tags: ["feature:rag", "user_segment:beta", "version:v2"]
```

### Alerts
Defina alertas:
- Custo/hora > X → alerta
- Taxa de erro > Y% → alerta
- p95 latência > Z → alerta

## Armadilhas comuns

1. **Logar tudo sem ofuscar PII**: vaza dados sensíveis.
2. **Eval só em "happy path"**: produção tem edge cases.
3. **LLM-as-judge sem validação**: o juiz pode ser tendencioso.
4. **Golden set engessado**: não reflete realidade evolutiva.
5. **Sem comparar runs**: melhorias percebidas não confirmadas numericamente.
6. **Métrica única**: latência subiu mas custo caiu? Métrica única esconde isso.
7. **Sem alerta de custo**: você descobre na fatura.

## Conexões

- Pré-requisitos: praticamente todos os anteriores
- Aplica-se a: RAG (`14-rag-avancado.md`), agentes (`15-agentes-fundamentos.md`)
- Próximo: `22-seguranca-guardrails.md`
- Custos: `23-custos-e-latencia.md`
