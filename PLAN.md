# Plano de Aprendizado: IA para Desenvolvedor Sênior Go

> **Perfil do aprendiz**: dev sênior com forte familiaridade em Go.
> **Objetivo**: construir produtos com LLMs.
> **Tempo disponível**: 5–8h/semana.
> **Preferência de stack**: Go-first; Python só quando inevitável.
> **Provedor LLM principal**: Anthropic (Claude).
> **Vector DB**: pgvector.
> **Local LLM**: Ollama (Fase 5).
> **Projeto-âncora**: **DevAssist** — CLI em Go que evolui ao longo das fases.
> **Duração total estimada**: ~12 semanas (3 meses).

---

## Princípios

1. **Go-first, Python só em casos pontuais** (apenas para entender conceitos via notebooks ou explorar fine-tuning, que é opcional).
2. **Projeto-âncora único** evoluindo em cada fase, evitando dispersão.
3. **Teoria mínima viável**: o suficiente para tomar decisões arquiteturais, sem buracos de coelho matemáticos.
4. **Ciclo semanal**: ~60% código, ~30% leitura/vídeo, ~10% experimentação livre.
5. **A IA é tutora, não executora.** Veja `AGENTS.md`.

---

## Projeto-âncora: DevAssist

Uma CLI em Go que evolui ao longo das fases:

| Fase | O que ele faz |
|------|---------------|
| 2 | Conversa com LLM via API, com streaming e prompt customizável |
| 3 | Indexa código/docs locais, responde perguntas com RAG |
| 4 | Vira um agente com tools (executar comandos, ler arquivos), com subagents e servidor MCP |
| 5 | Suporta modelo local via Ollama; carrega múltiplas Skills; observável |

---

## Resumo do Roadmap

| Fase | Semanas | Entregável | Foco |
|------|---------|------------|------|
| 1. Fundamentos + Vocabulário Agentic | 1-2 | Notas + glossário | Conceitos sem código |
| 2. LLM básico | 3-5 | DevAssist v1 (chat CLI + tools) | API Claude, streaming, prompts |
| 3. RAG | 6-8 | DevAssist v2 (RAG sobre docs) | Embeddings + pgvector |
| 4. Agentes + Subagents + MCP | 9-10 | DevAssist v3 (agente multi + MCP) | Tool loops, multi-agent, MCP |
| 5. Skills + Local + Produção | 11-12 | DevAssist v4 (Skills + Ollama + observ.) | Skills, modelo local, eval |

---

## Fase 1 — Fundamentos + Vocabulário Agentic (Semanas 1-2)

**Meta**: entender vocabulário e o suficiente sobre arquitetura para tomar decisões. Sair com fluência em jargão agentic mesmo sem ter implementado nada.

### Semana 1 — Fundamentos técnicos
- [ ] 3Blue1Brown — série "Neural Networks" (4 vídeos, ~1h)
- [ ] Jay Alammar — "The Illustrated Transformer"
- [ ] Jay Alammar — "The Illustrated GPT-2"
- [ ] Vicki Boykis — "What are embeddings?" (capítulos 1-3)

### Semana 2 — Vocabulário moderno + Agentic
- [ ] Karpathy — "Intro to Large Language Models" (1h, sem código)
- [ ] Anthropic — Prompt Engineering docs
- [ ] OpenAI Cookbook (skim, marcar exemplos para depois)
- [ ] **Anthropic — "Building effective agents"** (leitura passiva)
- [ ] Anthropic — posts sobre Claude Skills e Claude Code
- [ ] Criar **glossário pessoal** mapeando:
  - Agent vs Workflow
  - Tool vs Skill vs Resource (MCP)
  - Single agent vs Multi-agent vs Subagent
  - ReAct, Plan-and-Execute, Reflexion, Orchestrator-Workers

**Saída**: glossário escrito por você + capacidade de ler discussões sobre IA sem se sentir perdido no jargão.

---

## Fase 2 — LLMs como consumidor em Go (Semanas 3-5)

**Meta**: dominar API de LLMs com Go idiomático.

### Semana 3 — Setup e primeiro contato
- [ ] Configurar conta Anthropic, exportar `ANTHROPIC_API_KEY`
- [ ] SDK: `github.com/anthropics/anthropic-sdk-go`
- [ ] Construir CLI mínima: stdin → LLM → stdout
- [ ] Implementar **streaming** com canais Go

### Semana 4 — Padrões avançados
- [ ] **Function calling / tool use**
- [ ] Structured output (JSON schemas)
- [ ] System prompts vs user prompts, few-shot examples
- [ ] Retry com backoff, rate limits, tratamento de erros

### Semana 5 — Engenharia de prompt
- [ ] Anthropic — "Prompt Engineering Interactive Tutorial"
- [ ] Técnicas: chain-of-thought, XML tagging (Claude), role prompting
- [ ] Adicionar testes na CLI: prompts versionados + golden files

**Saída**: DevAssist v1 — chat CLI com tools básicas, streaming, testes.

---

## Fase 3 — RAG e Embeddings (Semanas 6-8)

**Meta**: construir aplicações que usam dados próprios.

### Semana 6 — Embeddings
- [ ] API de embeddings (OpenAI `text-embedding-3-small` ou Voyage)
- [ ] Similaridade cosseno, dimensões, custo
- [ ] Implementar busca vetorial naive em memória (slice + cosseno)

### Semana 7 — Vector DB com pgvector
- [ ] Subir Postgres + pgvector via Docker
- [ ] Pipeline: chunking → embedding → indexação → query
- [ ] Estratégias de chunking (fixed, semantic, recursive)

### Semana 8 — RAG real
- [ ] Hybrid search (BM25 + vetor)
- [ ] Re-ranking (Cohere Rerank API ou alternativa)
- [ ] Avaliação: ragas-style metrics em Go
- [ ] Integrar tudo no DevAssist v2

**Saída**: DevAssist v2 — indexa um repositório/docs e responde com citações.

---

## Fase 4 — Agentes, Subagents e MCP (Semanas 9-10)

**Meta**: ir além de Q&A — construir sistemas que agem.

### Semana 9 — Agente único bem-feito
- [ ] Releitura profunda de "Building effective agents" (Anthropic)
- [ ] Implementar **do zero em Go** o loop de agente:
  - Estado da conversa
  - Histórico de tool calls
  - Limite de iterações
  - Condições de parada
  - Tratamento de erros e tool retries
- [ ] Comparar com `langchaingo` (estudo, não dependência)
- [ ] Exercício: classificar Cursor, Claude Code, OpenCode, Devin, v0 segundo a taxonomia

### Semana 10 — Subagents + MCP
- [ ] **Multi-agent no DevAssist**:
  - 1 orchestrator
  - 2 workers especializados (`code-explorer`, `test-writer`)
  - Coordenação via tool calls
- [ ] **MCP**: transformar DevAssist em servidor MCP
  - SDK: `github.com/modelcontextprotocol/go-sdk`
  - Expor tools, resources, prompts
  - Testar com Claude Desktop ou OpenCode como cliente
- [ ] **Skills (introdução)**: ler spec, criar 1 skill simples

**Saída**: DevAssist v3 — agente multi-agent, servidor MCP, primeira skill.

---

## Fase 5 — Skills, Local e Produção (Semanas 11-12)

**Meta**: maturar o produto com skills múltiplas, modelo local e observabilidade.

### Semana 11 — Skills múltiplas + Local LLM
- [ ] Criar 3-4 skills para o DevAssist:
  - `code-review` — instruções + checklist + exemplos
  - `commit-message` — convenções + templates
  - `bug-investigation` — passos estruturados + scripts auxiliares
  - `release-notes` — template + scripts de extração de commits
- [ ] Praticar:
  - Quando uma skill deve existir vs ser tool
  - Skills compostas (uma chama outra)
  - Skills com scripts vs apenas markdown
- [ ] Ollama: rodar Llama 3.x ou Qwen localmente
- [ ] Cliente Go: `github.com/ollama/ollama/api`
- [ ] DevAssist: alternar entre Claude e local via flag
- [ ] Conceitos: quantização (Q4, Q8), context window, VRAM

### Semana 12 — Observabilidade e Avaliação
- [ ] Langfuse self-hosted (Docker) — tracing de LLM
- [ ] Custos, latência, qualidade — instrumentar tudo
- [ ] Tracing de agente multi-step (cada tool call, cada subagent)
- [ ] Testes de regressão de prompts
- [ ] Guardrails: validação de input/output, defesa contra prompt injection

**Saída**: DevAssist v4 — production-ready, observável, com fallback local e suite de avaliação.

---

## Tabela de Conceitos × Momento de Aprendizado

| Conceito | Quando | Profundidade |
|----------|--------|--------------|
| Agent (definição) | Sem 2 | Conceitual |
| Tool use / function calling | Sem 4 | Implementação |
| Agentic patterns (ReAct, etc.) | Sem 9 | Implementação |
| Single-agent loop | Sem 9 | Implementação profunda |
| Subagents / Multi-agent | Sem 10 | Implementação prática |
| MCP | Sem 10 | Servidor próprio em Go |
| Skills (intro) | Sem 10 | 1 skill simples |
| Skills (profundo) | Sem 11 | 3-4 skills, padrões avançados |
| Observabilidade agentic | Sem 12 | Tracing + eval |

---

## Recursos Consolidados

### Leitura
- Anthropic Docs (prompt engineering, agents, MCP, skills)
- Simon Willison's blog
- Hamel Husain — posts sobre avaliação de LLMs
- Jay Alammar — "Illustrated" series

### Vídeos
- 3Blue1Brown (fundamentos visuais)
- Karpathy — "Neural Networks: Zero to Hero"
- Karpathy — "Intro to LLMs"

### Comunidades
- r/LocalLLaMA
- Hacker News
- GoLang Discord — canal #ai

### Ferramentas Go a conhecer
- `langchaingo` — referência de patterns
- `ollama/ollama` — local LLMs
- `pgvector-go` — vector DB
- `modelcontextprotocol/go-sdk` — MCP
- Langfuse / OpenLLMetry — observability

---

## Pontos de Validação Semanais

A cada fim de fase, auto-checkpoint:
- Consigo explicar os conceitos em voz alta sem consultar?
- O código que escrevi é idiomático em Go ou estou copiando padrões Python?
- Estou medindo qualidade ou só "achando que funciona"?

---

## Riscos e Armadilhas

1. **Buraco de teoria**: matemática de transformers é fascinante mas não ajuda a construir produtos. Pule sem culpa.
2. **Reinventar `langchaingo`**: estude o código para aprender padrões; em projetos reais, código direto costuma ganhar.
3. **Pular avaliação**: ponha eval na Fase 3, não no final.
4. **Ignorar custos**: instrumente custo desde a Fase 2.
5. **Sem 10 sobrecarregada**: subagents + MCP + skills é muita coisa; permita transbordar para Sem 11.
6. **Multi-agent prematuro**: resista a usar subagents quando 1 agente bom resolve.
