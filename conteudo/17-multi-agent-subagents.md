# 17 — Multi-Agent e Subagents

> **Fase**: Fase 4 — Agentes &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: avançado &nbsp;·&nbsp; **Pré-requisitos**: 16
>
> **Você aprende**: Orchestrator-workers, subagents, quando vale e quando não

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

- **Multi-agent system**: arquitetura com **múltiplos agentes** (LLMs + tools + loops próprios) coordenando para resolver uma tarefa.
- **Subagent**: agente invocado por outro agente como uma "ferramenta especializada" — o caller delega; o subagent tem seu próprio loop, tools e contexto.

## Por que importa (com cautela)

Multi-agent é tendência, mas é também over-engineering frequente. Anthropic recomenda explicitamente: **comece com um agente bem-feito**.

Use multi-agent **quando** justifica:
- Tarefa naturalmente decomponível em sub-problemas
- Sub-problemas exigem **especialização** (prompts, tools, modelos diferentes)
- Volume de contexto tão grande que um único agente não cabe ou perde foco

Não use quando:
- Single agent resolve com 1 ou 2 tools a mais
- Você está usando multi-agent só por elegância
- Custo/latência são restrições duras

## Padrões principais

### 1. Orchestrator-Workers

Um **orquestrador** decompõe a tarefa e delega a **workers especializados**. Resultados consolidam de volta.

```
              Orchestrator
              /     |     \
         Worker A  Worker B  Worker C
        (specialty 1) (sp 2)  (sp 3)
```

Exemplo: investigação de incidente
- Orchestrator: lê descrição do incidente, planeja
- Worker `log-analyzer`: analisa logs
- Worker `metrics-investigator`: olha dashboards
- Worker `code-reviewer`: olha PRs recentes
- Orchestrator: consolida findings em diagnóstico

Cada worker é um agente real (com seu loop, tools, prompt focado). Orchestrator chama workers como tools:

```go
tools := []ToolDef{
    {
        Name: "investigate_logs",
        Description: "Analisa logs do sistema X em janela de tempo",
        Execute: func(ctx, input) {
            return logAnalyzerAgent.Run(ctx, parseInput(input))
        },
    },
    {
        Name: "analyze_metrics",
        Execute: func(ctx, input) {
            return metricsAgent.Run(ctx, parseInput(input))
        },
    },
    // ...
}
orchestrator := NewAgent(WithTools(tools))
```

Vantagens:
- Cada subagent tem prompt e tools específicos (qualidade alta)
- Decomposição natural
- Trabalho pode ser paralelizado

Desvantagens:
- Mais latência (cada subagent é um agente real)
- Mais custo (múltiplas conversas)
- Coordenação pode falhar (orquestrador escolhe worker errado)

### 2. Hierarchical / Recursive

Workers podem ter **seus próprios sub-workers**. Árvore de agentes.

```
Orchestrator
  ↓
Worker (que é orchestrator de sub-workers)
  ↓
Sub-workers...
```

Útil em tarefas com múltiplos níveis de decomposição (ex: "refatorar este monorepo": worker por serviço, sub-worker por arquivo).

Risco: profundidade explodir. Limite a 2-3 níveis em geral.

### 3. Parallel Agents

Múltiplos agentes investigam o **mesmo problema** em paralelo, com perspectivas diferentes. Resultados consolidam.

```
       Question
      /   |   \
   A1   A2   A3   (cada um com prompt/abordagem diferente)
      \   |   /
       Aggregator
```

Útil para:
- Reduzir variância (múltiplas tentativas, escolhe a melhor)
- Cobrir ângulos diferentes
- Aumentar robustez

Custo: N vezes o de um agente.

### 4. Specialist + Generalist

Um agente generalista lida com pedido inicial; quando precisa, delega a um especialista. Especialista pode ter:
- Modelo maior (mais capaz)
- Tools restritas mas profundas
- Prompt altamente especializado

```
User → Generalist → "preciso de análise SQL profunda" → SQLSpecialist → resposta
```

### 5. Critic / Evaluator

Dois agentes:
- **Actor**: gera saída
- **Critic**: avalia, dá feedback
- Loop até critic aprovar ou esgotar tentativas

```go
for iter < limit:
    output = actor.Run(query)
    critique = critic.Evaluate(query, output)
    if critique.approved: break
    query = enhanceWith(query, critique)
return output
```

Versão simplificada de Reflexion. Útil em geração de código, escrita criativa.

### 6. Roleplay / Debate

Múltiplos agentes com **personas opostas** debatem; agente moderador decide.

```
Pro-A: argumenta favor da opção A
Pro-B: argumenta favor da opção B
Moderator: pondera, decide
```

Pesquisas mostram melhoria em raciocínio difícil. Custo alto.

## Implementação prática

### Subagent como tool

A forma mais limpa em Anthropic: cada subagent é exposto como tool ao orchestrator.

```go
type SubagentTool struct {
    SubAgent *Agent
    name     string
    description string
}

func (s *SubagentTool) Execute(ctx context.Context, input json.RawMessage) (string, error) {
    var query string
    if err := json.Unmarshal(input, &struct{ Query *string }{&query}); err != nil {
        return "", err
    }
    return s.SubAgent.Run(ctx, query)
}
```

### Comunicação entre agentes

Algumas formas:
1. **Estrita texto** (input/output): simples, perde estrutura.
2. **JSON estruturado**: subagent retorna `{result, confidence, evidence}`.
3. **Memória compartilhada**: agentes leem/escrevem em store comum (KV, vector DB).
4. **Eventos**: agentes publicam em bus, outros consomem.

Para começar: **JSON estruturado como retorno** funciona muito bem.

### Estado compartilhado vs isolado

- **Isolado**: cada subagent tem histórico próprio. Mais limpo, menos contexto cruzado.
- **Compartilhado**: agentes leem o mesmo histórico. Útil em cenários colaborativos, mas confunde modelos.

Padrão: **isolado por padrão**, compartilhe via tool/memory específico.

### Paralelização

Workers independentes podem rodar em goroutines:

```go
type WorkerResult struct { name, output string; err error }

func runParallel(ctx context.Context, workers map[string]*Agent, tasks map[string]string) []WorkerResult {
    var wg sync.WaitGroup
    results := make([]WorkerResult, 0, len(tasks))
    var mu sync.Mutex
    
    for name, task := range tasks {
        wg.Add(1)
        go func(name, task string) {
            defer wg.Done()
            out, err := workers[name].Run(ctx, task)
            mu.Lock()
            results = append(results, WorkerResult{name, out, err})
            mu.Unlock()
        }(name, task)
    }
    wg.Wait()
    return results
}
```

## Quando subagent vs apenas mais tools

Pergunta-chave: **o subagent precisa de seu próprio loop?**

Sim → subagent. Ele toma decisões, itera, etc.
Não → só uma tool/função normal.

Exemplo:
- "Buscar arquivo" — não precisa de subagent. Tool simples.
- "Investigar logs e formar hipóteses" — agente real (loop, múltiplos passos).

## Padrões de prompt para multi-agent

### Para o orchestrator

```
Você é o orquestrador. Você não faz o trabalho diretamente; você coordena especialistas.

Especialistas disponíveis:
- log_analyzer: investiga logs do sistema
- metrics_investigator: analisa métricas e dashboards

Para cada problema:
1. Decida quais especialistas são relevantes
2. Para cada um, formule uma sub-tarefa precisa
3. Aguarde resultados
4. Consolide em resposta final

Não faça você mesmo o que um especialista faria melhor.
```

### Para o worker

```
Você é o especialista em análise de logs. Sua tarefa é responder perguntas sobre logs.

Você tem acesso a: search_logs, filter_by_level, time_range.

Quando receber uma sub-tarefa do orquestrador:
1. Foque exclusivamente nela
2. Use suas ferramentas para investigar
3. Retorne em JSON: {finding, evidence, confidence}

Não tente resolver o problema todo. Apenas sua parte.
```

## Custo e latência

Multi-agent multiplica:
- **Custo**: N agentes = ~N x tokens
- **Latência**: serialização adiciona overhead; paralelização ajuda mas não elimina

Estimativa:
```
Single agent: 5 iters * 10k tokens médios = 50k tokens
Multi-agent (1 orch + 3 workers, cada um com 5 iters): 4 * 50k = 200k tokens
```

4x custo. Se a qualidade não justifica, prefira single.

## Avaliando multi-agent

Adicione métricas:
- **Decomposition quality**: orchestrator escolhe subagents corretos?
- **Subagent error rate**: workers falham mais do que single agent equivalente?
- **Coordination overhead**: tempo gasto coordenando vs executando
- **End-to-end task success**: fim a fim, melhora ou piora?

Compare com baseline single-agent. **Multi-agent só vale se mensuravelmente melhor**.

## Sinais de over-engineering

1. Cada agente tem 1 tool e nada mais
2. Orchestrator decompõe sempre da mesma forma (era para ser workflow)
3. Subagents nunca falham nem precisam decidir nada
4. Custo aumentou 4x e qualidade subiu marginal
5. Você não consegue explicar por que single-agent não bastaria

## Frameworks (estudo, não dependência)

- **CrewAI** (Python): popular, opinativo
- **AutoGen** (Microsoft): pesquisa em multi-agent
- **LangGraph** (LangChain): grafos de agentes
- **OpenAI Swarm**: experimental, didático
- **`langchaingo`**: tem alguns padrões portados

Você não precisa usar. Implemente em Go puro para dominar conceitos. Veja frameworks para inspiração de patterns.

## Multi-agent vs Workflows complexos

Linha tênue. Diferença:
- **Workflow complexo com múltiplos LLMs**: dev codifica decomposição.
- **Multi-agent**: orchestrator (LLM) decide decomposição.

Workflows complexos são mais previsíveis. Multi-agent é mais flexível. Escolha pela natureza do problema.

## Armadilhas comuns

1. **Multi-agent por padrão**: quase sempre exagero.
2. **Orchestrator sem instruções claras**: chama workers errados ou não chama ninguém.
3. **Workers sem foco**: viram mini-orquestradores e o sistema vira sopa.
4. **Sem timeout por subagent**: um agente travado trava o sistema.
5. **Compartilhar contexto demais**: um agente "vê" o que outro fez e fica confuso.
6. **Avaliar só o output final**: você não sabe qual subagent está com problema.

## Conexões

- Pré-requisitos: `15-agentes-fundamentos.md`, `16-loop-de-agente.md`
- Próximo: `18-mcp-protocol.md`
- Avaliação: `21-observabilidade-eval.md`
