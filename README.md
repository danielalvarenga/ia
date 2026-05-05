# IA para Desenvolvedor Sênior Go

> Plano de aprendizado de 12 semanas, em português, focado em **construir produtos com LLMs em Go**.

Repositório de estudo estruturado: do "o que é um token?" até multi-agent + MCP + Skills + observabilidade em produção.

---

## Por onde começar

| Se você quer... | Vá para |
|-----------------|---------|
| **Trilha guiada de estudo** (jornada explicativa) | [`conteudo/TRILHA.md`](./conteudo/TRILHA.md) ⭐ |
| Ver o roteiro completo | [`PLAN.md`](./PLAN.md) |
| Estudar conceito por conceito | [`conteudo/`](./conteudo/) (25 documentos) |
| Entender como interagir com a IA tutora | [`AGENTS.md`](./AGENTS.md) |
| Lookup rápido de termos | [`GLOSSARIO.md`](./GLOSSARIO.md) |
| Acompanhar seu progresso | [`STUDY-LOG.md`](./STUDY-LOG.md) |

> 📖 **Primeira vez?** Comece pela [`TRILHA.md`](./conteudo/TRILHA.md) — é o guia narrado que conecta tudo. Depois use o [`PLAN.md`](./PLAN.md) para o ritmo semanal.

---

## Mapa do plano

```mermaid
flowchart LR
    F1[Fase 1<br/>Fundamentos<br/>Sem 1-2] --> F2[Fase 2<br/>LLM básico<br/>Sem 3-5]
    F2 --> F3[Fase 3<br/>RAG<br/>Sem 6-8]
    F3 --> F4[Fase 4<br/>Agentes + MCP<br/>Sem 9-10]
    F4 --> F5[Fase 5<br/>Skills + Prod<br/>Sem 11-12]

    F1 -.entrega.-> N[📝 Glossário pessoal]
    F2 -.entrega.-> V1[🔧 DevAssist v1<br/>chat CLI]
    F3 -.entrega.-> V2[🔧 DevAssist v2<br/>+ RAG]
    F4 -.entrega.-> V3[🔧 DevAssist v3<br/>+ agente + MCP]
    F5 -.entrega.-> V4[🔧 DevAssist v4<br/>+ Skills + obs.]
```

### Resumo das 5 fases

| Fase | Semanas | Foco | Conceitos | Entregável |
|------|---------|------|-----------|------------|
| **1** | 1-2 | Fundamentos + vocabulário | LLMs, transformers, embeddings, agentic | Glossário pessoal |
| **2** | 3-5 | API de LLM em Go | Streaming, tools, prompts, structured output | DevAssist v1 |
| **3** | 6-8 | RAG | Embeddings, pgvector, chunking, hybrid search | DevAssist v2 |
| **4** | 9-10 | Agentes + MCP | Loop, multi-agent, MCP server | DevAssist v3 |
| **5** | 11-12 | Skills + produção | Skills, Ollama, observabilidade, eval | DevAssist v4 |

---

## Estrutura do repositório

```
ia/
├── README.md            ← você está aqui
├── PLAN.md              ← roadmap detalhado (12 semanas)
├── AGENTS.md            ← regras para a IA tutora
├── GLOSSARIO.md         ← lookup rápido de termos
├── STUDY-LOG.md         ← template de diário de estudo
└── conteudo/            ← 25 documentos didáticos (PT-BR)
    ├── README.md        ← índice de referência
    ├── TRILHA.md        ← jornada guiada e explicativa ⭐
    ├── 01-…05           ← Fase 1: fundamentos
    ├── 06-…10           ← Fase 2: prompts, tools, streaming
    ├── 11-…14           ← Fase 3: RAG, embeddings, pgvector
    ├── 15-…19           ← Fase 4: agentes, multi-agent, MCP, Skills
    ├── 20-…23           ← Fase 5: local, observabilidade, segurança, custos
    └── A1-A2            ← apêndices: glossário e cheatsheet Go
```

---

## Quick start

### 1. Configure o ambiente

Pré-requisitos:
- Go 1.22+
- Docker (para pgvector na Fase 3 e Langfuse na Fase 5)
- Conta Anthropic com `ANTHROPIC_API_KEY`
- (Fase 3) Conta OpenAI ou Voyage para embeddings
- (Fase 5) Ollama instalado

> ⚠️ **Nada disso é necessário ainda na Fase 1.** Apenas leitura.

### 2. Comece a estudar

```bash
# Abra o roteiro
$EDITOR PLAN.md

# Comece pelo primeiro doc
$EDITOR conteudo/01-fundamentos-ia-ml-dl-llm.md
```

### 3. Marque progresso

Copie [`STUDY-LOG.md`](./STUDY-LOG.md) e atualize semanalmente. Mantém ritmo e reflexão.

---

## Filosofia

### A IA é tutora, não executora

Veja [`AGENTS.md`](./AGENTS.md). Resumo:

- ✅ A IA explica, mostra exemplos, revisa código que **você** escreveu
- ❌ A IA não escreve o DevAssist por você
- 🎯 Objetivo: aprendizado **duradouro**, não entrega rápida

### Auto-suficiência do conteúdo

Os 25 documentos em [`conteudo/`](./conteudo/) cobrem **todos os conceitos** do plano em PT-BR. Você não precisa de leituras externas obrigatórias — embora referências externas estejam linkadas para aprofundamento.

### Go-first

Snippets ilustrativos são em Go. Python só é mencionado quando inevitável (ex: alguns notebooks de visualização).

---

## Trilha recomendada

### Para quem tem pressa (caminho mínimo)
Leia em ordem: [`01`](./conteudo/01-fundamentos-ia-ml-dl-llm.md) → [`04`](./conteudo/04-tokens-embeddings-contexto.md) → [`06`](./conteudo/06-vocabulario-agentic.md) → [`07`](./conteudo/07-prompt-engineering.md) → [`08`](./conteudo/08-tool-use-function-calling.md) → [`12`](./conteudo/12-rag-arquitetura.md) → [`15`](./conteudo/15-agentes-fundamentos.md) → [`18`](./conteudo/18-mcp-protocol.md). ~10h de leitura.

### Para quem quer profundidade (caminho completo)
Leitura linear de 01 a 23 + apêndices, alinhada à evolução do DevAssist. ~25h de leitura + ~50h de implementação.

### Para quem já sabe LLMs e quer só agentic
Pule para [`06`](./conteudo/06-vocabulario-agentic.md) e leia 06 → 23, com foco em 15-19.

---

## Validação semanal

A cada fim de semana, responda:

- [ ] Consigo explicar o conceito da semana **em voz alta** sem consultar?
- [ ] Implementei algo (mesmo pequeno) — não só li?
- [ ] Estou medindo qualidade ou só "achando que funciona"?
- [ ] Atualizei o `STUDY-LOG.md`?

---

## Riscos comuns

| Risco | Mitigação |
|-------|-----------|
| 🕳️ Buraco de teoria (matemática de transformers) | Pule sem culpa — não ajuda a construir produtos |
| 🔁 Reinventar `langchaingo` | Estude o código para padrões; em produção, prefira código direto |
| 📊 Pular avaliação | Comece eval na Fase 3, não no final |
| 💸 Ignorar custos | Instrumente custo desde a Fase 2 |
| 🤹 Multi-agent prematuro | Resista — 1 agente bom resolve 80% dos casos |

---

## Stack escolhida

| Camada | Escolha | Por quê |
|--------|---------|---------|
| LLM principal | **Claude (Anthropic)** | Melhor para agentic, tool use, MCP nativo |
| Embeddings | OpenAI / Voyage | Anthropic não oferece embeddings |
| Vector DB | **pgvector** | Postgres já é parte da stack típica; sem dep extra |
| Agente | **Implementar do zero em Go** | Aprendizado profundo sem framework |
| MCP | `modelcontextprotocol/go-sdk` | Oficial |
| LLM local | **Ollama** | Mais simples para dev macOS |
| Observabilidade | Langfuse + OTel | Self-hosted, dados em casa |

---

## Contribuições

Repositório pessoal de estudo. PRs externos não são esperados, mas issues com sugestões de melhoria são bem-vindas.

## Licença

[MIT](./LICENSE)
