# 15 — Agentes: Fundamentos

> **Fase**: Fase 4 — Agentes &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 06, 08
>
> **Você aprende**: O que é um agente e padrões (ReAct, Plan-Execute, Reflexion)

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

Um **agente** é um sistema onde um LLM **orquestra dinamicamente seu próprio fluxo de trabalho**, escolhendo quais ações tomar (via tools) com base em estado atual, em loop, até atingir um objetivo ou esgotar recursos.

Distinção fundamental (Anthropic):
- **Workflow**: dev controla o fluxo, LLM preenche partes.
- **Agente**: LLM controla o fluxo, dev define as ferramentas e limites.

## Por que importa

Agentes são o padrão por trás de Claude Code, Cursor (parcialmente), Devin, OpenCode, e da maioria dos copilots modernos. Compreender a arquitetura permite:
- Escolher entre workflow e agente apropriadamente
- Diagnosticar comportamento errático
- Projetar tools que funcionam bem com agentes
- Avaliar quando multi-agent ajuda ou prejudica

## Quando usar agente vs workflow

Anthropic recomenda **começar com workflows** e usar agentes apenas quando:
- O fluxo de trabalho não é previsível
- Há muitas ramificações que dependem de resultados intermediários
- Flexibilidade > previsibilidade

Workflows são:
- **Mais previsíveis**: você sabe a sequência exata de chamadas
- **Mais baratos**: sem iterações imprevistas
- **Mais fáceis de avaliar**: testes determinísticos
- **Mais seguros**: lógica explícita, menos surpresas

Use agente quando:
- A tarefa requer exploração ("investigue este bug")
- A sequência de passos depende do mundo ("organize esta pasta de docs")
- Há decisões intermediárias inerentemente complexas

## Padrões agentic principais

### 1. ReAct (Reasoning + Acting)

Padrão clássico (2022). Loop:
```
Thought: o que preciso fazer?
Action: chamar tool X com args Y
Observation: [resultado da tool]
Thought: o que faço com isso?
Action: ...
...
Thought: tenho a resposta.
Final Answer: ...
```

Em modelos modernos com tool use nativo, ReAct é **implícito**: o modelo pensa em texto, depois emite tool call, recebe resultado, continua.

### 2. Plan-and-Execute

Antes de agir, agente faz um **plano completo**:
```
Plano:
1. Listar arquivos no diretório
2. Para cada arquivo .go, contar linhas
3. Reportar maior arquivo

Execução:
- Chama list_files(dir)
- Para cada arquivo, chama line_count(file)
- Compõe resposta
```

Vantagem: planos coerentes, fácil debugar.
Desvantagem: planos podem se desalinhar com a realidade; precisa replanejar.

Variação: **plan-react híbrido** — gera plano inicial, mas adapta em ReAct durante execução.

### 3. Reflexion / Self-Critique

Agente **revisa sua própria saída** antes de finalizar:
```
1. Gera resposta
2. Critica: "isso atende ao pedido? está correto?"
3. Revisa
4. Repete N vezes
```

Útil em tarefas onde qualidade > velocidade (escrita longa, código complexo, prova matemática).

Implementação simples:
```
gerar(query)
critica = avaliar(query, resposta)
while critica.precisa_revisao and iter < limite:
    resposta = revisar(query, resposta, critica)
    critica = avaliar(query, resposta)
return resposta
```

### 4. Tool-using agent (puro)

O padrão default de modelos modernos:
```
Loop:
  resposta = LLM(historico)
  if resposta.tool_calls:
      executa, anexa resultados
  else:
      retorna resposta final
```

Combina ReAct, function calling, e iteração simples. Funciona muito bem para 80% dos casos.

### 5. Code-writing agent

Agente que escreve código como mecanismo de ação:
```
Em vez de chamar tool específica, gera código Python/Go/SQL
Sistema executa em sandbox
Resultado volta ao agente
```

Mais flexível (qualquer ação expressível em código), mais perigoso (sandbox é crítico).
Exemplos: Code Interpreter (OpenAI), Devin.

### 6. Multi-agent / Subagents

Tópico próprio em `17-multi-agent-subagents.md`.

## Componentes de um agente

### Prompt do sistema (persona + instruções)
Define o "espírito" do agente:
```
Você é um assistente de devops. Use as ferramentas para investigar incidentes.
Quando encontrar a causa raiz, responda concisamente com:
1. Causa
2. Impacto
3. Remediação sugerida

Use no máximo 8 chamadas de ferramentas. Pare se já tiver causa raiz.
```

### Tools (capacidades)
Conjunto de ferramentas registradas. O agente escolhe quando e como usar. Ver `08-tool-use-function-calling.md`.

### Loop de execução
Estrutura que orquestra: chamar LLM → executar tools → repetir. Detalhado em `16-loop-de-agente.md`.

### Estado / Memória
- **Conversação**: histórico de mensagens.
- **Scratchpad**: notas internas que o agente mantém.
- **Memória externa**: persistência entre sessões (vector DB, KV store).

### Limites e guardrails
- Max iterations
- Max tokens consumidos
- Timeout
- Whitelisted tools por contexto
- Validações pós-tool

## Característica essencial: o LLM decide

Em um agente real:
- O dev **não programa** "se chegou X, faça Y, senão Z"
- O LLM lê o estado e **decide o próximo passo**
- O dev controla as **ferramentas, prompts e limites**

Isso é o que torna agentes poderosos e perigosos:
- Poderoso: lida com casos não previstos
- Perigoso: pode tomar decisões inesperadas; precisa de guardrails

## Quando agentes brilham

- **Investigação**: "investigue por que o serviço X está lento"
- **Pesquisa**: "encontre os 3 melhores caminhos para fazer Y"
- **Refactor exploratório**: "modernize o uso de Foo neste repo"
- **Operações com muitos passos imprevisíveis**

## Quando agentes falham

- **Tarefas com SLA apertado**: agentes são lentos
- **Tarefas determinísticas**: workflow ganha
- **Loops sutis**: sem boa condição de parada, gastam tokens à toa
- **Modelos pequenos**: qualidade despenca; agentes precisam de modelos competentes

## Anatomia da Anthropic — "Building effective agents"

A Anthropic publicou um framework conceitual com:

### Building blocks
- **Augmented LLM**: LLM com acesso a tools, memory, retrieval.

### Workflows (recomendados antes de agentes)
1. **Prompt chaining**: passos sequenciais, output de um vira input do próximo.
2. **Routing**: classifica e roteia para handler especializado.
3. **Parallelization**: roda em paralelo, agrega.
4. **Orchestrator-workers (workflow form)**: orquestrador divide trabalho fixo entre workers.
5. **Evaluator-optimizer**: gerador + avaliador em loop, com critério de parada definido.

### Agents
Quando workflows não bastam, agentes:
- Recebem objetivo
- Decidem ações
- Iteram até completar ou falhar

A linha entre "evaluator-optimizer workflow" e "agente puro" é tênue. O critério é **quem decide quando parar e o que fazer a seguir** — código (workflow) ou modelo (agente).

## Diretrizes de design

1. **Mantenha simples**: a complexidade emerge naturalmente; não adicione antes da hora.
2. **Tools focadas**: cada tool faz uma coisa bem. Schemas claros.
3. **Prompts robustos**: instrua sobre quando NÃO usar tools, quando parar, formato da resposta final.
4. **Limites firmes**: max iterations, timeouts, tokens caps.
5. **Observabilidade**: registre cada passo. Sem isso, debug é impossível.
6. **Humano no loop**: para ações destrutivas, pause e pergunte.
7. **Determinismo onde possível**: baixa temperatura, prompts versionados.

## Padrões de prompt para agentes

```
Você é um agente que [propósito].

# Ferramentas disponíveis
Você tem acesso às seguintes tools: [lista].

# Como agir
1. Pense passo a passo antes de cada ação.
2. Use ferramentas quando precisar de informação que não tem.
3. Pare quando o objetivo for atingido.
4. Se não conseguir progredir após 3 tentativas, pare e explique.

# Formato da resposta final
Quando terminar, escreva:
RESPOSTA:
[sua resposta]

# Limites
- Use no máximo 10 chamadas de ferramentas.
- Não tome ações destrutivas sem confirmação.
```

## Avaliando um agente

Métricas:
- **Task completion rate**: das N tarefas, quantas foram completadas?
- **Steps to completion**: média de iterações por tarefa
- **Cost per task**: tokens (e $) consumidos
- **Tool error rate**: % de chamadas com erro
- **Loop detection**: tasks que estouraram limite de iterações

Eval de agente é mais complexo que eval de single-call: precisa simular tarefas completas e medir resultados, não strings.

## Armadilhas comuns

1. **Agentificar tudo**: muitos casos resolvem com workflow.
2. **Sem condição de parada robusta**: agente pensa que precisa "fazer mais um passo" sempre.
3. **Tools mal nomeadas**: agente escolhe a errada repetidamente.
4. **Prompt do sistema vago**: comportamento errático.
5. **Não logar tool calls**: impossível debugar.
6. **Modelo barato demais**: agentes precisam de Claude Sonnet+/GPT-4+. Modelos pequenos viram bagunça.

## Conexões

- Pré-requisitos: `06-vocabulario-agentic.md`, `08-tool-use-function-calling.md`
- Próximo: `16-loop-de-agente.md`
- Multi-agent: `17-multi-agent-subagents.md`
- Padronização: `18-mcp-protocol.md`
- Avaliação: `21-observabilidade-eval.md`
- Segurança: `22-seguranca-guardrails.md`
