# Glossário rápido

Atalhos para os termos mais usados. Para a versão completa e linkada, veja [`conteudo/A1-glossario.md`](./conteudo/A1-glossario.md).

---

## Por categoria

### Modelos e mecânica básica

| Termo | Definição rápida |
|-------|-----------------|
| **LLM** | Modelo de linguagem grande, base de todo o plano |
| **Token** | Unidade processada pelo LLM (~3-4 chars em PT) |
| **Embedding** | Vetor denso que representa significado de texto |
| **Context window** | Tokens que cabem em uma chamada (input+output) |
| **Temperature** | Aleatoriedade da geração (0 = determinístico) |
| **Top-p / nucleus** | Sampling dos tokens com massa de prob acumulada ≤ p |
| **Streaming** | Receber resposta token-a-token |
| **TTFT** | Time to first token (latência percebida) |

### Prompts e saída

| Termo | Definição rápida |
|-------|-----------------|
| **System prompt** | Instruções do sistema, separadas do user input |
| **Few-shot** | Incluir exemplos no prompt |
| **Chain of thought (CoT)** | "Pense passo a passo" antes de responder |
| **Structured output** | Saída forçada em JSON/schema |
| **Stop sequence** | String que faz o modelo parar de gerar |

### Agentes

| Termo | Definição rápida |
|-------|-----------------|
| **Agente** | LLM em loop com tools, decidindo ações para um objetivo |
| **Tool / Function calling** | Função que o LLM pode chamar |
| **Loop de agente** | plan → act → observe → repeat |
| **ReAct** | Reasoning + Acting alternados |
| **Plan-and-Execute** | Planeja primeiro, executa depois |
| **Reflection** | Agente avalia e corrige próprio output |
| **Subagent** | Agente especializado chamado por um orchestrator |
| **Multi-agent** | Sistema com múltiplos agentes coordenados |
| **Workflow vs Agente** | Workflow: passos fixos. Agente: passos decididos pelo LLM |

### Anthropic specifics

| Termo | Definição rápida |
|-------|-----------------|
| **MCP** | Model Context Protocol — serve tools/resources/prompts a hosts |
| **Skill** | Pacote (instrução + arquivos) que estende capacidade do agente |
| **Prompt caching** | Cachear prefixo do prompt; hits custam 10% do input |

### RAG

| Termo | Definição rápida |
|-------|-----------------|
| **RAG** | Retrieval-Augmented Generation — recuperar contexto antes de gerar |
| **Chunking** | Dividir documentos em pedaços para indexar |
| **Vector DB** | Banco para busca por similaridade |
| **pgvector** | Extensão Postgres para vetores |
| **Cosine similarity** | Métrica padrão entre embeddings |
| **HNSW / IVFFlat** | Índices vetoriais aproximados |
| **Hybrid search** | Combina busca semântica + lexical (BM25) |
| **Re-ranking** | Reordenar candidatos com modelo mais preciso |

### Operação

| Termo | Definição rápida |
|-------|-----------------|
| **Eval** | Medir qualidade do sistema sistematicamente |
| **Guardrails** | Validações antes/depois de chamar LLM |
| **Prompt injection** | Ataque via input que sobrescreve instruções |
| **Spotlighting** | Marcar dados externos para o LLM tratá-los como dados |
| **Quantization** | Reduzir precisão de pesos (Q4, Q8) |
| **Hallucination** | LLM gera info falsa com confiança |
| **Batch API** | API assíncrona com desconto (~50%) |

---

## Por confusão comum

| Confunde-se | Diferença |
|-------------|-----------|
| **Workflow vs Agente** | Workflow: fluxo fixo. Agente: LLM decide próximo passo |
| **Tool vs Skill** | Tool: função invocável. Skill: pacote de contexto + arquivos |
| **MCP vs Tool use** | Tool use: spec de função no prompt. MCP: protocolo cliente-servidor para tools |
| **Embedding vs Token** | Token: unidade textual. Embedding: vetor que representa significado |
| **Fine-tuning vs RAG** | Fine-tuning: muda pesos do modelo. RAG: injeta contexto via prompt |
| **Subagent vs Tool** | Subagent: agente independente com loop próprio. Tool: função pura |
| **Top-k vs Top-p** | Top-k: N tokens mais prováveis. Top-p: tokens cumulativos até massa p |

---

Para definições completas, exemplos de código e armadilhas, veja [`conteudo/A1-glossario.md`](./conteudo/A1-glossario.md).
