# Conteúdo Conceitual — Trilha de 25 documentos

Material didático auto-suficiente em PT-BR. Cada documento cobre um conceito do `PLAN.md` com profundidade adequada a um dev sênior, sem buracos de coelho matemáticos.

> 📚 **Quer uma jornada guiada e explicativa pelos 25 docs?** Veja [`TRILHA.md`](./TRILHA.md) — explica o porquê de cada doc, conexões entre eles e perguntas de checkpoint.
>
> Este `README.md` é o **índice de referência**. Use a `TRILHA.md` para leitura sequencial.

> Os snippets de código são **ilustrativos**. A implementação do DevAssist é sua, conforme [`../AGENTS.md`](../AGENTS.md).

---

## Mapa visual

```mermaid
flowchart TB
    subgraph F1["Fase 1 — Fundamentos (Sem 1-2)"]
        D01[01 IA/ML/DL/LLM]
        D02[02 Redes neurais]
        D03[03 Transformers]
        D04[04 Tokens/embeddings]
        D05[05 Parâmetros geração]
        D06[06 Vocabulário agentic]
    end

    subgraph F2["Fase 2 — LLM básico (Sem 3-5)"]
        D07[07 Prompt engineering]
        D08[08 Tool use]
        D09[09 Streaming/erros]
        D10[10 Structured output]
    end

    subgraph F3["Fase 3 — RAG (Sem 6-8)"]
        D11[11 Embeddings profundo]
        D12[12 RAG arquitetura]
        D13[13 pgvector]
        D14[14 RAG avançado]
    end

    subgraph F4["Fase 4 — Agentes (Sem 9-10)"]
        D15[15 Agentes fundamentos]
        D16[16 Loop de agente]
        D17[17 Multi-agent]
        D18[18 MCP]
        D19[19 Skills]
    end

    subgraph F5["Fase 5 — Produção (Sem 11-12)"]
        D20[20 LLMs locais]
        D21[21 Observabilidade]
        D22[22 Segurança]
        D23[23 Custos/latência]
    end

    F1 --> F2 --> F3 --> F4 --> F5
    A1[A1 Glossário]
    A2[A2 Cheatsheet Go]
```

---

## Índice detalhado

Legenda:
- ⏱️ tempo estimado de leitura
- 🎯 nível: introdutório / aplicado / avançado
- 🧩 pré-requisitos

### Fase 1 — Fundamentos (Sem 1-2)

| # | Documento | ⏱️ | 🎯 | 🧩 |
|---|-----------|-----|-----|-----|
| 01 | [Fundamentos IA/ML/DL/LLM](./01-fundamentos-ia-ml-dl-llm.md) | 20min | introdutório | — |
| 02 | [Redes neurais essenciais](./02-redes-neurais-essenciais.md) | 25min | introdutório | 01 |
| 03 | [Transformers e atenção](./03-transformers-e-atencao.md) | 30min | introdutório | 02 |
| 04 | [Tokens, embeddings, contexto](./04-tokens-embeddings-contexto.md) | 25min | aplicado | 03 |
| 05 | [Parâmetros de geração](./05-parametros-de-geracao.md) | 20min | aplicado | 04 |
| 06 | [Vocabulário agentic](./06-vocabulario-agentic.md) | 25min | introdutório | 04 |

### Fase 2 — LLM básico (Sem 3-5)

| # | Documento | ⏱️ | 🎯 | 🧩 |
|---|-----------|-----|-----|-----|
| 07 | [Prompt engineering](./07-prompt-engineering.md) | 35min | aplicado | 04, 05 |
| 08 | [Tool use / function calling](./08-tool-use-function-calling.md) | 35min | aplicado | 07 |
| 09 | [Streaming e erros](./09-streaming-e-erros.md) | 25min | aplicado | 08 |
| 10 | [Structured output](./10-structured-output.md) | 25min | aplicado | 08 |

### Fase 3 — RAG (Sem 6-8)

| # | Documento | ⏱️ | 🎯 | 🧩 |
|---|-----------|-----|-----|-----|
| 11 | [Embeddings em profundidade](./11-embeddings-em-profundidade.md) | 30min | aplicado | 04 |
| 12 | [RAG: arquitetura](./12-rag-arquitetura.md) | 35min | aplicado | 11 |
| 13 | [Vector DB: pgvector](./13-vector-db-pgvector.md) | 30min | aplicado | 12 |
| 14 | [RAG avançado](./14-rag-avancado.md) | 35min | avançado | 13 |

### Fase 4 — Agentes (Sem 9-10)

| # | Documento | ⏱️ | 🎯 | 🧩 |
|---|-----------|-----|-----|-----|
| 15 | [Agentes: fundamentos](./15-agentes-fundamentos.md) | 35min | aplicado | 06, 08 |
| 16 | [Loop de agente](./16-loop-de-agente.md) | 35min | aplicado | 15 |
| 17 | [Multi-agent / subagents](./17-multi-agent-subagents.md) | 30min | avançado | 16 |
| 18 | [MCP (Model Context Protocol)](./18-mcp-protocol.md) | 35min | aplicado | 15 |
| 19 | [Skills (Anthropic)](./19-skills-anthropic.md) | 30min | aplicado | 18 |

### Fase 5 — Produção (Sem 11-12)

| # | Documento | ⏱️ | 🎯 | 🧩 |
|---|-----------|-----|-----|-----|
| 20 | [LLMs locais (Ollama)](./20-llms-locais.md) | 30min | aplicado | 04 |
| 21 | [Observabilidade e eval](./21-observabilidade-eval.md) | 35min | avançado | 16 |
| 22 | [Segurança e guardrails](./22-seguranca-guardrails.md) | 30min | avançado | 08, 15 |
| 23 | [Custos e latência](./23-custos-e-latencia.md) | 30min | aplicado | 04, 05, 09 |

### Apêndices

| # | Documento | ⏱️ | Para quê |
|---|-----------|-----|----------|
| A1 | [Glossário](./A1-glossario.md) | consulta | Lookup de termos |
| A2 | [Cheatsheet Go para IA](./A2-cheatsheet-go.md) | consulta | Libs e snippets |

**Total**: ~12h de leitura + tempo de prática equivalente.

---

## Como ler

### 🧭 Trilha guiada (recomendado)
Use [`TRILHA.md`](./TRILHA.md) — explica a jornada conceito a conceito, com conexões e perguntas de checkpoint.

### 📚 Leitura linear acompanhando o plano
Siga o `PLAN.md`. Cada doc mapeia para 1-2 dias de estudo dentro da semana correspondente.

### 🎯 Leitura sob demanda
Use o índice acima como referência durante implementação. Bookmark os apêndices.

### 🔄 Releitura na Fase 4
Os documentos 15-19 ganham profundidade quando você for implementar. Releia.

---

## Padrão de cada documento

Todos seguem a mesma estrutura para previsibilidade:

1. **Definição precisa** — o conceito em 1-2 frases
2. **Por que importa** — onde aparece em produtos reais
3. **Como funciona** — explicação com profundidade adequada
4. **Exemplos** — código ilustrativo (Go quando aplicável)
5. **Armadilhas comuns** — onde devs se confundem
6. **Conexões** — links para outros docs

---

## Convenções

- 📖 = leitura recomendada externa
- ✏️ = exercício prático sugerido
- ⚠️ = armadilha
- 💡 = insight prático
- 🔗 = link entre docs

---

## Trilha rápida (caminho mínimo)

Se você quer chegar a "agente funcionando" mais rápido:

`01` → `04` → `06` → `07` → `08` → `09` → `12` → `15` → `16` → `18`

~6h de leitura. Pula RAG avançado, multi-agent, observabilidade. Volte depois para preencher.
