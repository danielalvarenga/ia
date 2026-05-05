# Trilha de Aprendizado — Jornada Guiada

> Este é seu **mapa narrado** pela pasta de conteúdo. Diferente do `README.md` que é índice/referência, aqui contamos a **jornada**: por que cada doc existe, como ele se conecta com o anterior, o que ficar atento e que pergunta usar para validar o entendimento.
>
> Use como **guia de leitura sequencial**. Para referência rápida, use [`README.md`](./README.md). Para roteiro de semanas e implementação, use [`../PLAN.md`](../PLAN.md).

---

## Como esta trilha está organizada

A jornada vai do **abstrato ao concreto** e do **concreto ao operável**:

```
Como funciona um LLM por dentro    →    Como uso na prática     →    Como dou superpoderes (RAG, agentes)    →    Como coloco em produção
        Fase 1                              Fase 2                              Fases 3 e 4                              Fase 5
```

Cada documento é uma **resposta a uma pergunta natural** que surge depois de entender o anterior. Quando algo parecer abstrato demais, lembre: a próxima fase pega isso e usa.

A cada conceito, há uma **pergunta de checkpoint** para você se fazer antes de avançar. Não decore — explique em voz alta. Se travar, releia ou pergunte à IA tutora (lembre do [`AGENTS.md`](../AGENTS.md)).

---

# Fase 1 — Fundamentos

> **Pergunta-chave da fase**: "O que é um LLM e por que ele responde do jeito que responde?"
>
> Esta fase é **só leitura**. Resista à pressa de codar — o vocabulário aqui sustenta tudo o que vem depois.

## [01 — Fundamentos: IA, ML, DL, LLM](./01-fundamentos-ia-ml-dl-llm.md)

A primeira coisa a desconfundir: **LLMs são uma instância de Deep Learning, que é uma instância de Machine Learning, que é uma das tantas técnicas de IA**. As pessoas misturam esses termos o tempo todo, e isso atrapalha discussões técnicas.

Você precisa dessa hierarquia clara porque ela define **o que esperar do modelo**: um LLM faz inferência probabilística sobre tokens, não "raciocínio simbólico". Saber isso muda como você projeta prompts, espera erros (alucinação) e mede qualidade.

**Conexão para frente**: o conceito de "modelo treinado em dados" prepara o terreno para entender por que ele tem **knowledge cutoff** e por que você vai precisar de RAG mais tarde.

> 🤔 **Checkpoint**: você consegue explicar a alguém leigo a diferença entre IA, ML e LLM em três frases curtas?

## [02 — Redes neurais essenciais](./02-redes-neurais-essenciais.md)

Você não vai treinar uma rede neural neste plano — então por que estudar isso? Porque sem o **modelo mental** de "camadas, pesos, ativações" você fica preso a metáforas vagas como "o LLM pensa". Este doc te dá o esqueleto sem a matemática pesada.

O ponto importante é entender que o modelo é **uma função matemática gigantesca com bilhões de parâmetros**, e que tudo que ele "sabe" está codificado naqueles números. Isso desmistifica e ao mesmo tempo te prepara para entender por que **fine-tuning é caro** e **prompt engineering é barato**.

> 🤔 **Checkpoint**: por que dizemos que o conhecimento do modelo está "nos pesos"? O que isso implica praticamente?

## [03 — Transformers e atenção](./03-transformers-e-atencao.md)

Aqui está a peça central: **atenção** é o mecanismo que faz o GPT/Claude funcionarem. Para cada token que está sendo gerado, o modelo "olha" todos os tokens anteriores e decide quais são relevantes. É essa operação que dá ao modelo a capacidade de manter contexto.

Você não precisa derivar as fórmulas. O que precisa é **ter intuição** de:
- por que **prompts longos custam mais** (atenção é quadrática no tamanho)
- por que **a ordem das informações no prompt importa**
- por que **modelos têm janela de contexto finita**

**Conexão para frente**: tudo que você aprenderá em prompt engineering (Fase 2) faz mais sentido quando você sabe que o modelo está literalmente "olhando" pro prompt inteiro a cada token.

> 🤔 **Checkpoint**: por que faz diferença colocar a instrução no início ou no fim de um prompt longo?

## [04 — Tokens, embeddings, contexto](./04-tokens-embeddings-contexto.md)

Este é o doc mais **operacionalmente útil** da Fase 1. Tudo que você fizer com LLMs vai esbarrar em tokens: custo é em tokens, latência é proporcional a tokens, contexto é medido em tokens.

Embedding é o "irmão" do token: a representação numérica densa que captura significado. Por enquanto basta entender o que é. Vamos aprofundar na Fase 3 quando ele virar protagonista no RAG.

**Atenção especial**: a noção de **janela de contexto** vai aparecer em quase toda decisão arquitetural. "Cabe no contexto?" é a pergunta de ouro.

> 🤔 **Checkpoint**: você consegue estimar quantos tokens tem um texto de 1000 palavras em português? Por que importa saber isso?

## [05 — Parâmetros de geração](./05-parametros-de-geracao.md)

Temperature, top_p, top_k, penalties, max_tokens — os botões que você gira para mudar como o modelo gera. Saber **quando girar cada um** evita 80% dos problemas de qualidade.

Regra prática que você vai usar muito: **temperature baixa para tarefas determinísticas (extração, classificação) e mais alta para criativas (escrita, brainstorm)**. Nada disso é mágico, é só amostragem probabilística.

**Conexão para frente**: na Fase 4, agentes vão se beneficiar de temperatura baixa em decisões de tool e mais alta em geração de texto final.

> 🤔 **Checkpoint**: você está construindo um classificador de intenção. Que valor de temperature usa e por quê?

## [06 — Vocabulário agentic](./06-vocabulario-agentic.md)

O grande "destravador" da Fase 1. Quando você ler discussões sobre IA hoje, vai ver **agente, tool, skill, MCP, subagent, ReAct, orchestrator-workers** sendo usados como se todo mundo soubesse o que é. Spoiler: pouca gente sabe direito.

Este doc te dá um glossário **ativo** — não decorado, mas com critérios para distinguir conceitos. Especialmente importante: a distinção **agente vs workflow**, e **tool vs skill**. Vai usar essas distinções na Fase 4.

**Por que ler isso já na Fase 1**: para você conseguir ler artigos sobre Claude Code, Cursor, Devin, MCP — sem precisar pausar a cada parágrafo. Vai consolidar de verdade quando implementar na Fase 4.

> 🤔 **Checkpoint**: explique em uma frase a diferença entre agente e workflow. Em outra frase, entre tool e skill.

---

✅ **Fim da Fase 1**. Você agora consegue ler textos técnicos sobre LLMs sem se sentir perdido. Próxima parada: usar isso na prática.

---

# Fase 2 — LLM como consumidor

> **Pergunta-chave da fase**: "Como eu, em Go, faço um LLM responder o que eu quero, de forma confiável?"
>
> Aqui começa o código. A partir daqui, cada doc te dá ferramentas para construir o **DevAssist v1**.

## [07 — Prompt engineering](./07-prompt-engineering.md)

Não existe "prompt mágico". O que existe são **padrões repetíveis** que melhoram qualidade: roles claros, instruções específicas, few-shot examples, estrutura com tags, chain-of-thought quando for raciocínio.

Este doc é o **canivete suíço** do prompt. Anti-padrões também: pedir ao modelo "seja criativo" ou "seja conciso" sem critério mensurável é prompt-gambiarra.

Para Claude especificamente, a Anthropic recomenda **XML tags** (`<input>...</input>`) para delimitar partes do prompt. Use.

**Conexão para frente**: tudo que você fizer em tools, RAG e agentes vai depender desse fundamento. Prompt ruim invalida arquitetura boa.

> 🤔 **Checkpoint**: dado um prompt mal estruturado, você consegue listar 3 melhorias concretas baseadas em padrões deste doc?

## [08 — Tool use / function calling](./08-tool-use-function-calling.md)

A **mudança de paradigma** aqui é grande: o LLM deixa de "só responder texto" e passa a poder **chamar funções suas**. Você descreve as funções (nome, parâmetros, schema), e o modelo decide quando chamar e com que argumentos.

Este é o substrato de **toda agentic**. Sem tool use, não existe agente. Sem agente, você só tem um chatbot.

A primeira armadilha é tratar tool use como mágica. **Não é**. Modelo recebe um system prompt extra com a descrição das tools e devolve uma estrutura JSON dizendo "quero chamar X com args Y". Você executa, devolve o resultado, modelo continua. Nada além disso.

**Conexão para frente**: na Fase 4 isso vira loop. Por enquanto, foque em fazer **uma tool funcionar bem**.

> 🤔 **Checkpoint**: por que precisamos enviar a descrição das tools em toda chamada (não tem "estado")?

## [09 — Streaming e erros](./09-streaming-e-erros.md)

UX matter. Esperar 8 segundos por uma resposta completa parece eternidade. Streaming resolve: você recebe o texto token a token e exibe imediatamente.

Em Go, streaming combina lindamente com **canais e contextos**. Você vai usar `context.WithCancel` para abortar quando o usuário fecha, `select` para multiplexar eventos. É um caso de uso onde Go brilha.

A parte de **erros** é igualmente importante: rate limits (`429`), timeouts, retries com backoff exponencial, idempotência. LLMs falham mais que APIs CRUD comuns. Aceite e prepare.

**Conexão para frente**: agentes têm muitos pontos de falha. Cada chamada precisa do mesmo tratamento robusto.

> 🤔 **Checkpoint**: dado um `429 Rate Limited` com header `Retry-After: 5`, qual sua estratégia em Go? E se o erro for `500`?

## [10 — Structured output](./10-structured-output.md)

Texto livre é difícil de usar programaticamente. Você quer **JSON com schema garantido** quando vai consumir a resposta. Provedores oferecem várias formas: JSON mode, schema enforcement, prompting estruturado, validação posterior.

A regra: **quando a saída vai virar dado**, force estrutura. Quando vai pra olho humano, deixe natural.

Pegadinha comum: o LLM "quase sempre" gera JSON válido — exceto quando não gera. Validação no seu código é **obrigatória**, mesmo com schema enforcement do provedor. Cinto e suspensório.

**Conexão para frente**: tools usam structured output (argumentos das funções). Multi-agent passa dados estruturados entre agentes. Tudo na Fase 4 depende de você dominar isso.

> 🤔 **Checkpoint**: quando você usa structured output e quando deixa o modelo responder em texto livre? Que critério você aplica?

---

✅ **Fim da Fase 2**. Você sabe falar com LLM em Go com confiança: streaming, erros, tools, JSON. Hora de dar memória ao modelo.

---

# Fase 3 — RAG e Embeddings

> **Pergunta-chave da fase**: "Como faço o LLM responder sobre **meus dados**, sem retreinar nada?"
>
> RAG é a técnica que está em 80% dos produtos LLM em produção hoje. Domine.

## [11 — Embeddings em profundidade](./11-embeddings-em-profundidade.md)

Voltamos aos embeddings, agora como protagonistas. Um embedding é um **vetor que representa significado**: textos parecidos viram vetores próximos no espaço, mensurável por similaridade cosseno.

Esse "espaço de significado" é o que permite **busca semântica**: você procura por "como autenticar usuário" e encontra um doc que fala em "implementação de login JWT" sem precisar das mesmas palavras.

Decisões práticas que você vai tomar: **qual provedor** (OpenAI `3-small` é ótimo custo-benefício; Voyage para alta qualidade), **qual dimensão** (mais dimensões ≈ mais qualidade, mais custo, mais espaço), **como custar** isso.

**Conexão para frente**: RAG inteiro pivota em embeddings. Vector DB armazena embeddings. Hybrid search combina embeddings com BM25.

> 🤔 **Checkpoint**: dois textos têm cosseno 0.85. Isso é "muito parecido"? Como você decide o threshold no seu domínio?

## [12 — RAG: arquitetura](./12-rag-arquitetura.md)

A arquitetura é simples e poderosa:

```
indexação:  doc → chunks → embeddings → vector DB
consulta:   pergunta → embedding → busca k vizinhos → injeta no prompt → LLM gera com contexto
```

A complexidade está nos detalhes: **como chunkar** (fixed? semantic? hierárquico?), **quanto recuperar** (top-3? top-10?), **como injetar** no prompt sem estourar contexto, **como mostrar fontes**.

Erro mais comum: **chunkar mal**. Chunks muito grandes diluem similaridade; muito pequenos perdem contexto. Para código Go, chunkar por **função/struct** é melhor que por número fixo de tokens.

**Conexão para frente**: este é o esqueleto. Na 13 e 14 você acrescenta carne (DB e técnicas avançadas).

> 🤔 **Checkpoint**: você está indexando uma base de Markdown técnica. Que estratégia de chunking você usa e por quê?

## [13 — Vector DB: pgvector](./13-vector-db-pgvector.md)

Você poderia usar Pinecone, Weaviate, Qdrant — todos ótimos. Aqui escolhemos **pgvector**: extensão do Postgres que dá vetores nativos, sem nova infra. Se sua stack já tem Postgres (a maioria tem), não há razão para adicionar outro DB.

O que precisa entender bem: **índices vetoriais**. `IVFFlat` (rápido de construir, qualidade ok) vs `HNSW` (mais lento de construir, melhor qualidade). E os operadores: `<=>` cosine, `<->` L2, `<#>` inner product.

Pegadinha: índices só ajudam acima de certa escala. Em 10k chunks, scan sequencial pode ser mais rápido. Meça antes de otimizar.

> 🤔 **Checkpoint**: quando você usa HNSW e quando IVFFlat? Que trade-offs você considera?

## [14 — RAG avançado](./14-rag-avancado.md)

RAG simples funciona em 70% dos casos. Os outros 30% exigem **técnicas de cima do esqueleto**:

- **Query rewriting**: transforma a pergunta antes de buscar (síncrono com histórico, expansão semântica)
- **Hybrid search**: combina busca vetorial com BM25 (lexical) — em geral 10-20% melhor
- **Re-ranking**: pega top-50 do retrieval rápido e reordena com modelo mais preciso
- **Self-RAG / CRAG**: RAG que se autoavalia e refina

E **avaliação**: como saber se seu RAG está bom? Métricas: recall@k, precisão, fidelidade da resposta às fontes. Sem isso você muda parâmetros no escuro.

**Conexão para frente**: muitas dessas técnicas (re-ranking, query rewriting) podem virar tools ou subagents na Fase 4.

> 🤔 **Checkpoint**: seu RAG está retornando contexto irrelevante. Que técnica você tenta primeiro e por quê?

---

✅ **Fim da Fase 3**. Você tem um sistema que responde sobre **seus dados** com qualidade mensurável. Próximo salto: dar agência ao LLM.

---

# Fase 4 — Agentes, MCP e Skills

> **Pergunta-chave da fase**: "Como faço o LLM **agir** no mundo, não só responder texto?"
>
> Aqui o salto é grande. Agentes mudam a natureza do produto: de chat para colaborador.

## [15 — Agentes: fundamentos](./15-agentes-fundamentos.md)

Releitura **profunda** após você ter implementado tools (Fase 2). Agora os conceitos do doc 06 ganham contexto: **um agente é um LLM em loop com tools, decidindo o próximo passo até atingir um objetivo**.

Padrões nomeados — ReAct, Plan-and-Execute, Reflexion — são **abstrações de loops**, não algoritmos rígidos. Você vai escolher por trade-offs: ReAct é flexível e bom para exploração; Plan-and-Execute é eficiente quando o plano é robusto; Reflexion ajuda em tarefas onde o agente pode autoavaliar.

Essencial: o **manifesto da Anthropic "Building Effective Agents"** vive aqui. Mensagem central: prefira **workflows** sempre que possível; use **agentes** apenas quando o caminho é genuinamente imprevisível.

> 🤔 **Checkpoint**: você está construindo um sistema que processa tickets de suporte. Workflow ou agente? Defenda sua escolha.

## [16 — Loop de agente](./16-loop-de-agente.md)

A anatomia do loop, em código. **Estado** (mensagens, histórico de tool calls), **iterações** (com `max_iters` para não vazar custo), **condições de parada** (resposta final, erro irrecuperável, limite atingido), **erros** (tool falha, modelo alucina argumento).

Em Go, o loop é mecanicamente simples: `for {}` com `select` em contexto, chamadas de tool, atualização de mensagens. A complexidade é **conceitual**: o que fazer quando o agente entra em loop semântico (chama mesma tool com args parecidos)? Quando força parada?

**Insight**: agentes bons têm **observabilidade no design**. Cada iteração loga: prompt enviado, decisão do modelo, tool chamada, resultado. Sem isso, debug é impossível.

**Conexão para frente**: este loop é o "kernel" que você vai expandir em multi-agent (17), expor via MCP (18) e instrumentar (21).

> 🤔 **Checkpoint**: implemente mentalmente uma condição de parada para "agente entrou em loop". Que sinal você usa?

## [17 — Multi-agent / subagents](./17-multi-agent-subagents.md)

Tentação grande, armadilha maior. Multi-agent é **orchestrator + workers especializados** — útil quando há divisão clara de responsabilidades, paralelismo possível, contextos diferentes.

A regra de ouro: **não use multi-agent quando 1 agente bom resolve**. Cada agente extra é um ponto de falha, custo extra, latência extra. A maioria dos "produtos multi-agent" hoje são marketing.

Quando vale: pesquisa profunda (1 agente busca, vários processam fontes em paralelo), revisão de código (planner + reviewer + tester), pipelines de geração com etapas de qualidade.

**Conexão para frente**: padrão se combina com MCP (18) — cada subagent pode ser servido por servidor MCP separado.

> 🤔 **Checkpoint**: você tem um agente que está ficando complexo demais. Sintomas que sugerem dividir em multi-agent? E sintomas que sugerem **não** dividir?

## [18 — MCP (Model Context Protocol)](./18-mcp-protocol.md)

MCP é o **USB-C da IA**: protocolo padrão para que **hosts** (Claude Desktop, Claude Code, IDEs) se conectem a **servidores** que oferecem tools, resources e prompts. Em vez de cada IDE reimplementar suas integrações, todas falam MCP.

Por que importa: você pode **servir capacidades do DevAssist** para qualquer host MCP-compatível. E **consumir** capacidades de outros servidores (filesystem, git, GitHub, etc.) sem código próprio.

Em Go, o SDK oficial é `github.com/modelcontextprotocol/go-sdk`. Servidor: registra tools com schemas, escuta via stdio ou HTTP. Cliente: conecta, lista tools, chama, propaga resultado para o LLM.

**Conexão para frente**: combina com Skills (19) — uma skill pode usar tools servidas por MCP.

> 🤔 **Checkpoint**: você tem 5 produtos LLM internos com tools próprias. Faz sentido todas exporem via MCP? Quando sim, quando não?

## [19 — Skills (Anthropic)](./19-skills-anthropic.md)

Skills são **pacotes de contexto**: instruções (`SKILL.md`) + arquivos auxiliares (templates, scripts, checklists). O agente carrega a skill quando relevante e ganha capacidade focada — tipo "modo revisor de código", "modo arquiteto de SQL".

Diferença chave de tool: tool é **uma função**. Skill é **um conjunto de instruções + recursos** que pode usar várias tools. Skill é mais "humano" — como contratar um especialista para uma tarefa.

Quando vale criar skill: tarefa repetitiva com **convenções fortes** (escrever release notes do seu jeito, gerar migrações no padrão da empresa). Não vale para tarefa simples: tool resolve.

**Conexão para frente**: na Fase 5 você cria 3-4 skills para o DevAssist. Aqui é a teoria; lá vem a prática.

> 🤔 **Checkpoint**: você quer que seu agente revise PRs no padrão da empresa. Você cria uma skill ou modifica o system prompt? Por quê?

---

✅ **Fim da Fase 4**. Você tem um agente real, com multi-agent quando faz sentido, falando MCP. Falta operacionalizar.

---

# Fase 5 — Produção

> **Pergunta-chave da fase**: "Como faço esse sistema **rodar** sem queimar dinheiro nem virar pesadelo de operação?"
>
> Aqui você sai do "funciona na minha máquina" para "funciona em produção, mensurável, seguro, sustentável".

## [20 — LLMs locais (Ollama)](./20-llms-locais.md)

LLM local não é só hobby. Em alguns cenários é **necessário**: dados sensíveis que não podem sair da rede, latência baixíssima para tarefas simples, custo zero por inferência em volume alto.

Ollama é o caminho mais fácil: instalou, `ollama pull llama3.2`, tem servidor HTTP rodando. Cliente Go: `github.com/ollama/ollama/api`. Para classificação, extração e tarefas com regras claras, modelos 7-13B quantizados (Q4, Q8) entregam bem.

**Limites**: modelos locais são piores em raciocínio complexo, agentic, tool use sofisticado. Use para **camadas baratas** (filtros, classificadores) e mantenha Claude/GPT para o que é difícil.

> 🤔 **Checkpoint**: você está construindo classificador de PII em volume alto. Local ou API? Defenda com 3 critérios.

## [21 — Observabilidade e eval](./21-observabilidade-eval.md)

A diferença entre brinquedo e produto: **medir**. Tracing de cada chamada (input, output, custo, latência), datasets de eval para regressão, alertas para qualidade caindo.

Stack pragmático: `slog` estruturado para logs, OpenTelemetry para traces, Langfuse self-hosted para visualização. Para eval, golden files de prompts versionados rodando em CI — quando o modelo atualiza ou prompt muda, você sabe se quebrou algo.

Insight contraintuitivo: **eval qualitativa** (humano aprova/rejeita N exemplos) é mais útil que métrica numérica complexa quando a saída é texto.

**Conexão para frente**: observabilidade é pré-requisito para guardrails (22) e otimização de custo (23).

> 🤔 **Checkpoint**: você acabou de mudar um prompt importante. Como sabe se a mudança melhorou ou piorou — sem subjetividade?

## [22 — Segurança e guardrails](./22-seguranca-guardrails.md)

LLMs em produção têm vetores de ataque novos: **prompt injection** (input que tenta sobrescrever instruções), exfiltração de dados, abuso de tools. Não dá para confiar só no system prompt.

Defesa em camadas:
- **Validação de input** (tamanho, padrões suspeitos)
- **Spotlighting** (delimitar dados externos para o modelo tratá-los como dados, não comandos)
- **Whitelisting de tools** e sandboxing de execução
- **Aprovação humana** para ações destrutivas
- **Output filtering** (nunca renderize markdown/HTML do LLM em superfícies sensíveis sem sanitizar)

Pegadinha: muitos guardrails são **ilusão de segurança**. Bypassáveis. A defesa real é arquitetural: limitar o que o agente **pode** fazer, não só o que ele **deveria** fazer.

> 🤔 **Checkpoint**: seu agente tem tool `executar_sql`. Que camadas de defesa você implementa, em ordem de prioridade?

## [23 — Custos e latência](./23-custos-e-latencia.md)

Custos de LLM crescem **silenciosamente**. Histórico que cresce sem podar, retries em loop, agentes iterando sem limite — fatura aparece no fim do mês.

Estratégias que valem ouro:
- **Cascata de modelos**: Haiku/mini para tarefas simples, Sonnet para difíceis
- **Prompt caching** (Anthropic): hits a 10% do preço; em agentes com system prompt grande, economia é enorme
- **Compactar histórico** em conversas longas
- **Cache de respostas** quando determinístico
- **Limites por usuário/feature** (quotas + alertas)

Latência: **streaming melhora UX** mais que reduzir tempo total. Modelos pequenos respondem em ~300ms (Haiku) vs ~3s (Sonnet) — escolha pelo perfil de tarefa.

> 🤔 **Checkpoint**: seu agente está custando 10x o esperado. Que três coisas você investiga primeiro?

---

✅ **Fim da Fase 5**. DevAssist agora é um produto. Observável, seguro, com custo controlado, modo local opcional.

---

# Apêndices

## [A1 — Glossário completo](./A1-glossario.md)

Use durante leitura do plano e dos próprios docs. Termos em ordem alfabética com link para o doc onde são tratados em profundidade. Volte aqui sempre que cruzar com termo conhecido mas vago.

## [A2 — Cheatsheet de bibliotecas Go para IA](./A2-cheatsheet-go.md)

Referência rápida das libs do plano: SDK Anthropic, OpenAI, MCP, Ollama, pgvector + pgx, observabilidade. Snippets prontos para colar e adaptar. Use durante implementação.

---

# O que fazer ao terminar

Ao completar a trilha:

1. **Releia o `PLAN.md`**: agora cada item faz sentido com profundidade.
2. **Atualize o [`STUDY-LOG.md`](../STUDY-LOG.md)**: documente o que aprendeu, o que ainda dá nó.
3. **Volte na Fase 4**: agentes têm muitas camadas; segunda leitura sempre revela mais.
4. **Use o DevAssist**: o produto que você construiu é seu **playground permanente** para testar conceitos novos que surgem na área.

A área se mexe rápido. O que **não muda** é a fundação: tokens, atenção, embeddings, loops, observabilidade. Você tem isso agora.

> 🤔 **Checkpoint final**: você consegue ler hoje o release notes de qualquer modelo novo (Claude X, GPT-Y) e avaliar **com critério** se é relevante para o seu caso de uso?
