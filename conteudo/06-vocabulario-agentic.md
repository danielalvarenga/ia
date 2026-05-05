# 06 — Vocabulário Agentic

> **Fase**: Fase 1 — Fundamentos &nbsp;·&nbsp; **Leitura**: 25min &nbsp;·&nbsp; **Nível**: introdutório &nbsp;·&nbsp; **Pré-requisitos**: 04
>
> **Você aprende**: Vocabulário agentic ativo: agente, tool, skill, MCP, subagent

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


> Glossário ativo dos termos que aparecem o tempo todo em discussões de IA hoje. Leia este antes de implementar qualquer coisa na Fase 4.

## Conceitos centrais

### Agent (agente)
Um sistema onde um LLM **dirige seu próprio fluxo de trabalho**, decidindo quais ações tomar (via tools) com base no estado atual, em loop, até atingir um objetivo.

> Definição da Anthropic: "Sistemas em que LLMs orquestram dinamicamente seus próprios processos e uso de ferramentas, mantendo controle sobre como realizam tarefas."

Não é agente:
- Pipeline pré-definido onde o LLM só preenche partes
- Sistema rígido com lógica de fluxo no código
- Single call sem ferramentas

É agente:
- LLM recebe objetivo, escolhe tool, vê resultado, decide próximo passo, repete
- Tem condição de parada (objetivo atingido, limite de iterações, erro)

### Workflow
Caminho **pré-definido pelo desenvolvedor**, onde LLMs são chamados em pontos específicos para tarefas específicas. O fluxo é fixo, não emerge da decisão do LLM.

Exemplos de workflows:
- **Prompt chaining**: saída de um prompt vira entrada do próximo, em ordem fixa.
- **Routing**: classifica input e roteia para um de N pipelines.
- **Parallelization**: roda mesma tarefa N vezes em paralelo, agrega.
- **Orchestrator-workers (workflow)**: orquestrador decompõe tarefa e distribui — mas o fluxo de decomposição é pré-definido.

**Diferença crucial**: em workflow, o **dev controla o fluxo**; em agente, o **LLM controla o fluxo**.

> Anthropic recomenda começar com workflows e só usar agentes quando flexibilidade for realmente necessária.

### Agentic
Adjetivo. "Sistema agentic" = sistema que exibe comportamento de agente. Termo guarda-chuva incluindo agentes puros e workflows complexos. É marketing tanto quanto técnica — desconfie.

### Tool (ferramenta)
Função externa que o LLM pode **chamar** para obter informação ou executar ação. O LLM não executa; ele **emite uma chamada estruturada** que seu código executa e devolve o resultado.

Exemplos:
- `get_weather(city)` — busca clima
- `read_file(path)` — lê arquivo
- `execute_sql(query)` — roda query
- `send_email(to, subject, body)` — envia email

Detalhado em `08-tool-use-function-calling.md`.

### Function calling
**Sinônimo de tool use** no contexto de OpenAI. Anthropic prefere "tool use". Mesmo conceito.

### Skill (Anthropic)
Pacote auto-contido que expande as capacidades de um agente, contendo:
- **Instruções** (markdown explicando como fazer X)
- **Scripts opcionais** (executáveis auxiliares)
- **Recursos** (templates, dados, exemplos)

Diferente de tool: tool é uma chamada de função; **skill é conhecimento contextual** que o agente carrega quando relevante.

Detalhado em `19-skills-anthropic.md`.

### Resource (MCP)
Conteúdo somente-leitura exposto por um servidor MCP que o cliente pode incluir no contexto. Ex: arquivo, snippet de DB, documento.

Tools = "o que você pode FAZER". Resources = "o que você pode LER".

### Subagent / Multi-agent
- **Subagent**: agente invocado por outro agente como uma ferramenta especializada.
- **Multi-agent**: sistema com múltiplos agentes coordenados.

Padrões:
- **Orchestrator-workers**: 1 agente principal delega a especialistas.
- **Hierarchical**: árvore de agentes com escopos diferentes.
- **Parallel**: vários agentes investigam em paralelo, resultados consolidados.

Detalhado em `17-multi-agent-subagents.md`.

### MCP (Model Context Protocol)
Padrão aberto da Anthropic para **expor tools, resources e prompts** entre hosts (ex: Claude Desktop, OpenCode) e servidores.

Resolve o problema "cada IDE/app tem sua própria forma de plugar tools". Com MCP, você escreve um servidor uma vez e qualquer cliente compatível usa.

Detalhado em `18-mcp-protocol.md`.

## Padrões agentic

### ReAct (Reasoning + Acting)
Loop onde o agente **alterna pensamento e ação**:

```
Thought: preciso saber o clima em São Paulo.
Action: get_weather(city="São Paulo")
Observation: 22°C, ensolarado.
Thought: agora posso responder.
Final Answer: o clima em São Paulo está agradável...
```

Em prática, modelos modernos com tool use nativo já implementam ReAct implicitamente, sem precisar do template original.

### Plan-and-Execute
Agente faz um **plano completo** antes de executar:

```
1. Plano: verificar clima → escolher restaurante → reservar mesa
2. Execução: chama tools 1, 2, 3 conforme plano
3. Replanejamento se algo falhar
```

Vantagem: planos coerentes em tarefas longas.
Desvantagem: planos podem ser otimistas ou se desalinhar com a realidade.

### Reflexion
Agente **critica e refina** sua própria saída:

```
1. Gera resposta
2. Critica: "isso atende ao que foi pedido?"
3. Revisa
4. Repete N vezes ou até critério
```

Útil em tarefas onde qualidade > velocidade (escrita, código complexo).

### Orchestrator-workers
Agente principal **decompõe tarefa** e delega a sub-agentes especializados.

```
Orchestrator: "preciso refatorar este código"
  ↓ delega
Worker A (code-explorer): "aqui estão as dependências"
Worker B (test-writer): "aqui estão os testes existentes"
  ↓ orchestrator consolida e age
```

### Self-correction / Critic-Actor
Dois papéis: um gera, outro critica. Pode ser mesmo modelo com prompts diferentes ou modelos distintos.

## Termos de implementação

### Loop de agente
A estrutura recorrente:
```
while not done:
  resposta = chamar_llm(historico)
  if resposta.tem_tool_call:
      resultado = executar_tool(resposta.tool_call)
      historico.append(resposta)
      historico.append(resultado)
  else:
      done = True
```

### Tool schema
Descrição estruturada (JSON Schema) de uma tool: nome, descrição, parâmetros. O LLM lê isso para saber como chamar.

### Tool result
Resultado da execução, devolvido ao LLM no próximo turno.

### Iteration limit (max steps)
Limite de iterações do loop. Sem isso, agentes podem entrar em loop infinito.

### State
O que o agente "sabe" no momento. Em implementações simples, é o histórico de mensagens. Em sistemas complexos, pode incluir memória externa, scratchpad, etc.

### Memory
- **Curto prazo**: contexto da conversa atual (histórico).
- **Longo prazo**: persistência entre sessões (geralmente via vector DB).

### Guardrails
Validações antes/depois de chamadas ao LLM. Bloqueiam input malicioso, sanitizam saída, impõem políticas. Ver `22-seguranca-guardrails.md`.

### Prompt injection
Ataque onde input do usuário tenta sobrescrever instruções do sistema. Ver `22-seguranca-guardrails.md`.

### Eval (avaliação)
Medição sistemática da qualidade das saídas do agente/LLM. Ver `21-observabilidade-eval.md`.

## Termos de modelo

### Foundation model
Modelo base treinado em enorme corpus, usado como ponto de partida para várias aplicações. GPT-4, Claude, Llama são foundation models.

### Instruct / Chat tuning
Foundation model **ajustado** para seguir instruções e conversar. Quase todos modelos consumidos hoje são instruct/chat (Claude, GPT-4, Llama Instruct).

### RLHF (Reinforcement Learning from Human Feedback)
Técnica de ajuste pós-treino usando feedback humano para alinhar modelo a preferências.

### Fine-tuning
Treinar mais o modelo com seus dados, ajustando pesos. Ver `23-custos-e-latencia.md` e `02-redes-neurais-essenciais.md`.

### LoRA / QLoRA
Técnicas de fine-tuning **eficientes** (treinam apenas camadas pequenas adicionadas, não o modelo inteiro). Tornam fine-tuning viável em GPU comum.

### Quantização
Reduzir precisão dos pesos (de FP16 para INT8, INT4) para rodar em hardware menor com mínima perda de qualidade. Ver `20-llms-locais.md`.

### Distillation
Treinar modelo pequeno para imitar modelo grande. "Comprime" capacidades.

## Padrões anti-agentic (cuidado com hype)

1. **"Faz tudo virar agente"**: muitos problemas resolvem com workflow ou single call.
2. **"Multi-agent é melhor que single-agent"**: multi-agent é mais caro, mais lento, mais errático. Use só quando justifica.
3. **"AGI/AGI-lite"**: termos vagos. Foque em métricas concretas.
4. **"Agente autônomo 100%"**: humanos no loop continuam essenciais para tarefas críticas.

## Como classificar produtos reais

Exercício mental: dado um produto, identifique:

| Aspecto | Pergunta |
|---------|----------|
| Workflow ou agente? | O fluxo é pré-definido ou o LLM decide? |
| Single ou multi-agent? | Quantos LLMs distintos rodando? |
| Tools? | Quais ações ele pode tomar? |
| Memória? | Persiste entre sessões? |
| Skills? | Tem conhecimento modular carregável? |
| Humano no loop? | Em que pontos? |

Aplique isso em Cursor, Claude Code, Devin, v0, OpenCode quando estudar na Sem 9.

## Conexões

- Anterior: `05-parametros-de-geracao.md`
- Aprofundamento: `15-agentes-fundamentos.md` (Fase 4)
- Glossário consolidado: `A1-glossario.md`
