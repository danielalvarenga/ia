# A1 — Glossário

> **Fase**: Apêndice &nbsp;·&nbsp; **Leitura**: consulta &nbsp;·&nbsp; **Nível**: referência &nbsp;·&nbsp; **Pré-requisitos**: —
>
> **Você aprende**: Lookup completo de termos com links para os docs

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


Glossário consolidado dos termos usados ao longo do conteúdo. Em ordem alfabética. Cada termo aponta para o(s) doc(s) onde é tratado em profundidade.

## A

**ACL (Agentic Coding Loop)**
Loop básico de agente de código: planejar → executar tool → observar → decidir. Ver `15`, `16`.

**ACT (Agent Computer Interface)**
Interface entre agente e o "computador" (FS, shell, browser). Define quais capacidades o agente tem. Ver `15`.

**Adam / AdamW**
Otimizadores usados no treinamento de redes neurais. Não relevante para uso de LLMs prontos. Menção em `02`.

**ADF (Atlassian Document Format)**
Formato JSON estruturado da Atlassian. Não relacionado a IA, mas aparece em integrações.

**Agente**
Sistema que usa LLM para decidir ações em loop, com tools, em direção a um objetivo. Ver `15`, `16`.

**Alucinação (hallucination)**
LLM gerando informação falsa com confiança. Mitigação via RAG, structured output, eval. Ver `01`, `12`, `21`.

**Anthropic**
Empresa criadora do Claude. Provedor central deste plano. Ver `08`, `15`, `19`.

**Approval / Human-in-the-loop**
Padrão onde humano confirma ações sensíveis do agente. Ver `15`, `22`.

**ASCII / Tokenização**
LLMs operam sobre tokens, não chars. Ver `04`.

**Attention (mecanismo de atenção)**
Operação central do Transformer: cada token "olha" para outros e pondera. Ver `03`.

## B

**Backpropagation**
Algoritmo de treinamento de redes neurais. Conceito de fundo, não usado em runtime. Ver `02`.

**Batch API**
APIs assíncronas com desconto (~50%) e SLA de horas. Ideal para workloads não-real-time. Ver `23`.

**BPE (Byte Pair Encoding)**
Algoritmo de tokenização. Ver `04`.

**Blast radius**
O pior que pode acontecer se algo der errado. Limite isso. Ver `22`.

## C

**Cache (prompt caching)**
Anthropic permite cachear prefixos de prompt; hits custam 10% do input. Ver `23`.

**Chain of thought (CoT)**
Pedir ao modelo para "pensar passo a passo" antes da resposta. Ver `07`.

**Chunk / Chunking**
Dividir documentos em pedaços para indexar em RAG. Ver `12`, `14`.

**Claude**
Família de modelos da Anthropic. Sonnet, Haiku, Opus. Ver `08`, `15`.

**Constraint decoding**
Forçar saída a seguir gramática/schema. Ver `10`.

**Context window**
Tokens que cabem em uma chamada (input+output). Ver `04`.

**Cosine similarity**
Métrica padrão entre embeddings. Ver `11`.

**CRAG (Corrective RAG)**
Variante de RAG que avalia e corrige a recuperação. Ver `14`.

## D

**DevAssist**
Projeto-âncora do plano: CLI Go evolutiva. Ver `PLAN.md`.

**Distillation**
Técnica de treinar modelo menor a partir de modelo grande. Modelos "Haiku" e "mini" usam isso.

**Dropout**
Regularização em redes neurais. Conceito de fundo. Ver `02`.

## E

**Embedding**
Vetor denso que representa significado de texto. Ver `04`, `11`.

**Encoder / Decoder**
Arquiteturas de Transformer. LLMs modernos são decoder-only. Ver `03`.

**Eval (avaliação)**
Medir qualidade do sistema sistematicamente. Ver `21`.

**Exfiltration**
Atacante extrai dados via prompt injection. Ver `22`.

## F

**Fallback**
Plano B em caso de erro/baixa confiança. Ver `09`, `21`.

**Few-shot**
Incluir exemplos no prompt. Ver `07`.

**Fine-tuning**
Treinar modelo em dados próprios. Geralmente desnecessário se RAG/prompt resolvem.

**Function calling**
Ver "Tool use". Ver `08`.

## G

**Gemini**
Família de modelos Google. Ver `23`.

**Generator (em RAG)**
Componente que recebe contexto e gera resposta. Ver `12`.

**GGUF**
Formato de pesos quantizados usado por llama.cpp/Ollama. Ver `20`.

**GPT**
Família OpenAI. GPT-4, GPT-4o, etc. Ver `23`.

**Guardrails**
Validações antes/depois de chamar LLM. Ver `22`.

## H

**Haiku**
Modelo Claude pequeno e rápido. Ver `23`.

**Hallucination**
Ver "Alucinação".

**Hybrid search**
Combinação de busca semântica (embedding) e lexical (BM25). Ver `14`.

**HNSW**
Algoritmo de índice vetorial aproximado. Ver `13`.

## I

**IVFFlat**
Índice vetorial baseado em clusters (pgvector). Ver `13`.

**Iteração / Loop de agente**
Cada passo plan→act→observe. Ver `16`.

## J

**Jailbreak**
Variante de prompt injection focada em violar salvaguardas. Ver `22`.

**JSON Schema**
Especificação de estrutura JSON, usada para tools e structured output. Ver `08`, `10`.

## K

**KV cache**
Cache interno do modelo durante geração. Importa para latência local. Ver `20`.

## L

**LangChain / LlamaIndex**
Frameworks Python para LLM apps. Não usados aqui (Go-first).

**Latency / Latência**
Tempo de resposta. Ver `23`.

**LLM (Large Language Model)**
Modelo de linguagem grande, base do plano. Ver `01`.

**LoRA**
Técnica de fine-tuning eficiente. Conceito de fundo.

## M

**MCP (Model Context Protocol)**
Protocolo Anthropic para servir tools/resources/prompts a hosts. Ver `18`.

**max_tokens**
Limite de tokens na resposta. Ver `05`.

**Multi-agent**
Sistemas com múltiplos agentes especializados coordenados. Ver `17`.

## N

**N-gram**
Sequência de N tokens. Conceito histórico de NLP.

## O

**Ollama**
Runtime local para LLMs. Ver `20`.

**OpenAI**
Provedor de GPT, embeddings. Ver `08`, `23`.

**Opus**
Modelo Claude maior. Ver `23`.

**OWASP LLM Top 10**
Lista de riscos em LLM apps. Ver `22`.

## P

**pgvector**
Extensão Postgres para vetores. Ver `13`.

**PII (Personally Identifiable Information)**
Dados pessoais. Cuidar em logs/prompt. Ver `21`, `22`.

**Planner / Plan-and-execute**
Padrão onde agente planeja antes de agir. Ver `16`, `17`.

**Pretraining**
Fase inicial de treinamento do modelo em corpus massivo.

**Prompt caching**
Ver "Cache".

**Prompt engineering**
Arte de construir prompts. Ver `07`.

**Prompt injection**
Ataque via input que tenta sobrescrever instruções. Ver `22`.

## Q

**Quantization**
Reduzir precisão de pesos (Q4, Q5, Q8). Ver `20`.

## R

**RAG (Retrieval-Augmented Generation)**
Recuperar contexto e injetar antes do LLM gerar. Ver `12`, `14`.

**Re-ranking**
Reordenar candidatos com modelo mais preciso. Ver `14`.

**Retry**
Repetir após falha transitória. Ver `09`.

**Retriever**
Componente que busca trechos relevantes. Ver `12`.

**ReAct**
Padrão de agente: Reasoning + Acting. Ver `15`, `16`.

**Reflection**
Agente avalia e corrige próprio output. Ver `16`.

## S

**Sandboxing**
Isolar execução de tools (Docker, VM). Ver `22`.

**Self-RAG**
RAG com auto-avaliação se precisa recuperar mais. Ver `14`.

**Skills (Anthropic)**
Pacotes de instrução+arquivos que estendem capacidade do agente. Ver `19`.

**SLO**
Service Level Objective. Defina para latência/qualidade. Ver `23`.

**Sonnet**
Modelo Claude médio (default). Ver `08`, `23`.

**Spotlighting**
Técnica de marcar dados externos para o LLM tratá-los como dados, não comandos. Ver `22`.

**Stop sequence**
String que faz o modelo parar de gerar. Ver `05`.

**Streaming**
Receber resposta token-a-token. Ver `09`.

**Structured output**
Forçar resposta em JSON/schema. Ver `10`.

**Subagent**
Agente especializado chamado por orchestrator. Ver `17`.

**System prompt**
Instruções de sistema, separadas do user input. Ver `07`.

## T

**Temperature**
Controla aleatoriedade da geração. Ver `05`.

**Tiktoken**
Tokenizer da OpenAI. Ver `04`.

**Token**
Unidade processada pelo LLM. Ver `04`.

**Tool / Tool use**
Função que o LLM pode chamar. Ver `08`.

**Top-k / Top-p (nucleus)**
Estratégias de sampling. Ver `05`.

**TPM / RPM**
Tokens-per-minute / Requests-per-minute. Limites de rate. Ver `09`.

**Transformer**
Arquitetura base dos LLMs. Ver `03`.

**TTFT (time to first token)**
Latência até o primeiro token sair. Ver `09`, `23`.

## V

**Vector DB**
Banco para busca por similaridade. Ver `13`.

**Voyage AI**
Provedor de embeddings de alta qualidade. Ver `11`.

## W

**Workflow vs Agent**
Workflow: passos fixos. Agente: passos decididos pelo LLM. Ver `15`.

## Z

**Zero-shot**
Pedir tarefa sem exemplos. Ver `07`.
