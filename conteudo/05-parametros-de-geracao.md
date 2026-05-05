# 05 — Parâmetros de Geração

> **Fase**: Fase 1 — Fundamentos &nbsp;·&nbsp; **Leitura**: 20min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 04
>
> **Você aprende**: Temperature, top_p, top_k, penalties — quando ajustar cada um

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

Parâmetros que controlam **como** o LLM amostra o próximo token a partir da distribuição de probabilidade prevista. Influenciam **criatividade, determinismo, formato e custo** das respostas.

## Por que importa

Os mesmos prompt e modelo podem gerar respostas drasticamente diferentes mudando esses parâmetros. Erros típicos:
- Modelo "alucina" mais do que deveria → temperatura alta demais
- Resposta sempre igual → temperatura zero quando se quer variação
- Resposta cortada no meio → `max_tokens` baixo
- Modelo gera repetições → falta de penalty

## Distribuição de probabilidade

Em cada passo, o modelo computa uma **distribuição sobre todo o vocabulário** (e.g., 50k+ tokens). A amostragem decide qual sair.

```
Vocabulário: ["gato", "cão", "peixe", ...]
Probabilidades: [0.65, 0.20, 0.05, ...]
```

Os parâmetros abaixo modificam essa distribuição antes de amostrar.

## Parâmetros principais

### `temperature`

Reescala a distribuição. Range típico: 0.0 a 2.0.

- **0.0**: sempre escolhe o token mais provável (determinístico, ou quase).
- **0.7**: padrão equilibrado.
- **1.0**: distribuição original.
- **>1.0**: mais aleatório, mais criativo, mais alucinações.

```
prob(token) ∝ exp(logit / temperature)
```

Quanto menor T, mais "concentrada" fica a distribuição no token mais provável.

**Quando usar o quê**:
- `0.0` — extração estruturada, classificação, function calling
- `0.3-0.5` — Q&A factual, RAG
- `0.7` — conversação geral, resumo
- `0.9+` — geração criativa, brainstorm

### `top_p` (nucleus sampling)

Considera apenas os tokens cuja **probabilidade acumulada** atinge p. Range: 0.0 a 1.0.

```
top_p = 0.9 → considera os tokens mais prováveis até somar 90% da massa
```

Filtra a "cauda longa" de tokens muito improváveis. Em texto natural, top_p baixo (0.9-0.95) reduz alucinações sem perder fluência.

### `top_k`

Considera apenas os k tokens mais prováveis. Mais simples que top_p, menos adaptativo.

```
top_k = 40 → só amostra entre os 40 tokens mais prováveis
```

Anthropic e OpenAI expõem top_p e/ou top_k em alguns endpoints. Use **um ou outro**, raramente ambos.

### `max_tokens`

Limite de tokens **gerados na resposta**. Não inclui o input.

- Atingir `max_tokens` = resposta truncada bruscamente.
- Para chat normal, dimensione com folga (e.g., 1024-4096).
- Para function calling com schemas pequenos, 256 pode bastar.

### `stop_sequences`

Lista de strings que, se geradas, param a saída imediatamente.

```go
StopSequences: []string{"\n\n", "###", "FIM"}
```

Útil para:
- Forçar formato (parar antes de gerar texto extra)
- Evitar "vazamento" de turnos de conversa em prompts de completion
- Encerrar listas com delimitador

### `seed` (alguns provedores)

Fixa a aleatoriedade. Mesmo prompt + mesmo seed + mesmo modelo → mesma resposta (geralmente). Útil para testes.

> Note: nem todos provedores suportam. Anthropic não tem seed público. OpenAI suporta com garantia "best-effort".

### `frequency_penalty` e `presence_penalty` (OpenAI)

Combatem repetição.

- **frequency_penalty**: reduz probabilidade de tokens já vistos, proporcional à frequência.
- **presence_penalty**: reduz probabilidade de tokens já vistos, independente da frequência (binário).

Range: -2.0 a 2.0. Padrão 0. Use 0.3-0.7 para aliviar repetições.

Anthropic não expõe esses parâmetros.

## Determinismo de fato

Mesmo com `temperature=0`, respostas podem variar entre execuções por:
- **Não-determinismo de hardware** (GPUs paralelas)
- **Atualizações silenciosas do provedor**
- **Roteamento entre datacenters**

Para reproducibilidade real:
- Use `seed` quando disponível
- Snapshot da versão do modelo (e.g., `claude-3-5-sonnet-20241022`, não `claude-3-5-sonnet-latest`)
- Aceite que LLMs são **probabilísticos por natureza**

## Snippet ilustrativo (Go com Anthropic SDK)

```go
import "github.com/anthropics/anthropic-sdk-go"

resp, err := client.Messages.New(ctx, anthropic.MessageNewParams{
    Model:       anthropic.F("claude-3-5-sonnet-20241022"),
    MaxTokens:   anthropic.F(int64(1024)),
    Temperature: anthropic.F(0.0),
    Messages: anthropic.F([]anthropic.MessageParam{
        anthropic.NewUserMessage(anthropic.NewTextBlock("Liste 3 cores em JSON.")),
    }),
})
```

## Casos de uso e parâmetros sugeridos

| Caso | Temperature | top_p | max_tokens |
|------|-------------|-------|------------|
| Extração JSON | 0.0 | — | conforme schema |
| Classificação | 0.0 | — | 8-32 |
| Q&A factual / RAG | 0.2 | 0.9 | 512-1024 |
| Resumo | 0.3 | 0.95 | proporcional ao input |
| Chat geral | 0.7 | 0.95 | 1024-2048 |
| Brainstorm | 0.9 | 0.95 | 2048+ |
| Code generation | 0.2 | 0.95 | conforme tarefa |

## Interação entre parâmetros

- `temperature=0` torna `top_p`/`top_k` quase irrelevantes (sempre pega top-1).
- Combinar T alta com top_p baixo pode dar resultados estranhos.
- Em produção, **fixe** os parâmetros e monitore via observabilidade. Ver `21-observabilidade-eval.md`.

## Armadilhas comuns

1. **Achar que `temperature=0` garante determinismo**: não garante. Aproxima.
2. **Usar T alto em function calling**: aumenta chance de schema inválido. Use T=0.
3. **Esquecer `max_tokens`**: respostas longas explodem custo silenciosamente.
4. **Mudar parâmetros e modelo juntos**: você não sabe o que mudou. Mude um por vez ao iterar.

## Conexões

- Anterior: `04-tokens-embeddings-contexto.md`
- Próximo: `06-vocabulario-agentic.md`
- Aplicação: `07-prompt-engineering.md`, `08-tool-use-function-calling.md`
