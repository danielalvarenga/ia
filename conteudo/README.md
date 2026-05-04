# Conteúdo Conceitual — IA para Desenvolvedor Sênior Go

Esta pasta contém todo o material conceitual necessário para seguir o `PLAN.md` sem depender de leituras externas. Cada documento é auto-contido, em português, com exemplos e snippets ilustrativos.

> Os snippets de código aqui são **ilustrativos** — servem para entender conceitos. A implementação do DevAssist é sua, conforme `AGENTS.md`.

## Índice

### Fase 1 — Fundamentos
1. [`01-fundamentos-ia-ml-dl-llm.md`](./01-fundamentos-ia-ml-dl-llm.md) — IA, ML, DL, LLMs: o que são e como se relacionam
2. [`02-redes-neurais-essenciais.md`](./02-redes-neurais-essenciais.md) — Redes neurais sem matemática pesada
3. [`03-transformers-e-atencao.md`](./03-transformers-e-atencao.md) — Transformers, atenção e como GPT funciona por dentro
4. [`04-tokens-embeddings-contexto.md`](./04-tokens-embeddings-contexto.md) — Tokens, embeddings, janela de contexto
5. [`05-parametros-de-geracao.md`](./05-parametros-de-geracao.md) — Temperature, top_p, top_k, penalties
6. [`06-vocabulario-agentic.md`](./06-vocabulario-agentic.md) — Agent, tool, skill, subagent, MCP — glossário ativo

### Fase 2 — LLMs como consumidor
7. [`07-prompt-engineering.md`](./07-prompt-engineering.md) — Prompts: técnicas, padrões, anti-padrões
8. [`08-tool-use-function-calling.md`](./08-tool-use-function-calling.md) — Function calling em profundidade
9. [`09-streaming-e-erros.md`](./09-streaming-e-erros.md) — Streaming, retries, rate limits, observability básica
10. [`10-structured-output.md`](./10-structured-output.md) — JSON mode, schemas, validação

### Fase 3 — RAG e Embeddings
11. [`11-embeddings-em-profundidade.md`](./11-embeddings-em-profundidade.md) — Como embeddings funcionam, similaridade, custo
12. [`12-rag-arquitetura.md`](./12-rag-arquitetura.md) — RAG: chunking, indexação, recuperação
13. [`13-vector-db-pgvector.md`](./13-vector-db-pgvector.md) — pgvector e alternativas
14. [`14-rag-avancado.md`](./14-rag-avancado.md) — Hybrid search, re-ranking, avaliação

### Fase 4 — Agentes
15. [`15-agentes-fundamentos.md`](./15-agentes-fundamentos.md) — O que é um agente, padrões (ReAct, Plan-Execute, Reflexion)
16. [`16-loop-de-agente.md`](./16-loop-de-agente.md) — Anatomia de um loop de agente
17. [`17-multi-agent-subagents.md`](./17-multi-agent-subagents.md) — Orchestrator-workers e padrões multi-agent
18. [`18-mcp-protocol.md`](./18-mcp-protocol.md) — Model Context Protocol em detalhe
19. [`19-skills-anthropic.md`](./19-skills-anthropic.md) — Skills: o que são, quando usar

### Fase 5 — Produção
20. [`20-llms-locais.md`](./20-llms-locais.md) — Ollama, quantização, trade-offs
21. [`21-observabilidade-eval.md`](./21-observabilidade-eval.md) — Tracing, métricas, avaliação
22. [`22-seguranca-guardrails.md`](./22-seguranca-guardrails.md) — Prompt injection, defesas, guardrails
23. [`23-custos-e-latencia.md`](./23-custos-e-latencia.md) — Engenharia de custo e latência

### Apêndices
24. [`A1-glossario.md`](./A1-glossario.md) — Glossário consolidado
25. [`A2-cheatsheet-go.md`](./A2-cheatsheet-go.md) — Cheatsheet de bibliotecas Go para IA

---

## Como ler

- **Leitura linear** acompanhando o `PLAN.md`: cada documento mapeia para 1-2 dias de estudo.
- **Leitura sob demanda**: use o índice como referência durante a implementação.
- **Releitura na Fase 4**: documentos 15-19 ganham profundidade quando você for implementar.

## Filosofia

Cada documento segue o padrão:

1. **Definição precisa** — o conceito em 1-2 frases.
2. **Por que importa** — onde aparece em produtos reais.
3. **Como funciona** — explicação com profundidade adequada.
4. **Exemplos** — código ilustrativo (Go quando aplicável).
5. **Armadilhas comuns** — onde devs se confundem.
6. **Conexões** — links para outros documentos da pasta.
