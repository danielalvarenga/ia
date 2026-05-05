# 16 — Loop de Agente

> **Fase**: Fase 4 — Agentes &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 15
>
> **Você aprende**: Anatomia do loop: estado, iterações, parada, erros

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

O **loop de agente** é a estrutura recorrente que: chama o LLM com o estado atual, executa quaisquer tools que o LLM solicitou, anexa resultados ao histórico, e repete até atingir condição de parada.

## Por que importa

Implementar o loop **do zero** é o exercício mais formativo da Fase 4. Frameworks (langchaingo) escondem detalhes que você precisa entender para diagnosticar e otimizar agentes em produção.

## Anatomia mínima (pseudocódigo)

```
function agent_loop(query, tools, system_prompt, max_iters):
    history = [
        system: system_prompt,
        user: query,
    ]
    
    for iter in 1..max_iters:
        response = llm(history, tools)
        history.append(response)
        
        if response has tool_calls:
            for tc in response.tool_calls:
                result = execute(tc)
                history.append(tool_result(tc.id, result))
            continue  // novo turno
        else:
            return response.text  // resposta final
    
    return "Limite de iterações atingido"
```

## Estrutura em Go

```go
type Agent struct {
    Client       *anthropic.Client
    Model        string
    SystemPrompt string
    Tools        []ToolDef
    MaxIters     int
    Logger       *slog.Logger
}

type ToolDef struct {
    Name        string
    Description string
    InputSchema map[string]any
    Execute     func(ctx context.Context, input json.RawMessage) (string, error)
}

func (a *Agent) Run(ctx context.Context, userInput string) (string, error) {
    history := []anthropic.MessageParam{
        anthropic.NewUserMessage(anthropic.NewTextBlock(userInput)),
    }
    
    for iter := 0; iter < a.MaxIters; iter++ {
        a.Logger.Info("iteration", "n", iter)
        
        resp, err := a.callLLM(ctx, history)
        if err != nil { return "", fmt.Errorf("llm: %w", err) }
        
        // anexa resposta do assistente
        history = append(history, respToParam(resp))
        
        toolUses := extractToolUses(resp)
        if len(toolUses) == 0 {
            return extractText(resp), nil
        }
        
        // executa tools (em paralelo se múltiplas)
        results := a.executeTools(ctx, toolUses)
        history = append(history, anthropic.NewUserMessage(results...))
    }
    
    return "", fmt.Errorf("max iterations atingido")
}
```

## Componentes detalhados

### 1. Histórico (state)

A lista de mensagens trocadas. Inclui:
- System prompt (1x, fora do array em Anthropic)
- User messages
- Assistant messages (com texto e/ou tool_use blocks)
- Tool results (em user messages, com tool_result blocks)

Ordem importa. Mantenha tudo em sequência.

#### Compactação
Histórico cresce a cada iteração. Quando aproximar do limite de contexto:
- Truncar mensagens mais antigas (perde contexto)
- Sumarizar histórico antigo via LLM (preserva contexto, custa)
- Cache de prompt da Anthropic (reduz custo, não reduz tokens)

### 2. Chamada ao LLM

```go
func (a *Agent) callLLM(ctx context.Context, history []anthropic.MessageParam) (*anthropic.Message, error) {
    return a.Client.Messages.New(ctx, anthropic.MessageNewParams{
        Model:       anthropic.F(a.Model),
        MaxTokens:   anthropic.F(int64(4096)),
        System:      anthropic.F([]anthropic.TextBlockParam{{Text: anthropic.F(a.SystemPrompt)}}),
        Tools:       anthropic.F(buildToolsParam(a.Tools)),
        Messages:    anthropic.F(history),
        Temperature: anthropic.F(0.0),
    })
}
```

Use retry/backoff (`09-streaming-e-erros.md`).

### 3. Detecção de tool calls

Anthropic devolve `Content` como array de blocos:
```go
for _, block := range resp.Content {
    switch b := block.AsAny().(type) {
    case anthropic.TextBlock:
        // texto livre
    case anthropic.ToolUseBlock:
        // chamada de tool
    }
}
```

Se há blocos de tool use, agente continua. Se só texto, agente terminou.

### 4. Execução de tools

#### Sequencial
```go
for _, tu := range toolUses {
    result, err := a.runTool(ctx, tu)
    // ...
}
```

#### Paralela (modelos modernos chamam várias tools por vez)
```go
type result struct { id, output string; err error }
ch := make(chan result, len(toolUses))

for _, tu := range toolUses {
    go func(tu ToolUse) {
        out, err := a.runTool(ctx, tu)
        ch <- result{id: tu.ID, output: out, err: err}
    }(tu)
}

for i := 0; i < len(toolUses); i++ {
    r := <-ch
    // anexa ao histórico
}
```

Cuidado com tools não-thread-safe (escritas em mesmo arquivo, etc.) — proteja com mutex ou execute sequencialmente nesses casos.

### 5. Tool result em mensagem
Em Anthropic, os resultados vão em uma user message com blocks `tool_result`:

```go
results := []anthropic.ContentBlockParamUnion{}
for _, r := range execucao {
    results = append(results, anthropic.NewToolResultBlock(r.ID, r.Output, r.IsError))
}
history = append(history, anthropic.NewUserMessage(results...))
```

### 6. Condições de parada

Múltiplas:
1. **Modelo respondeu sem tool calls**: terminou naturalmente.
2. **Max iterations atingido**: limite duro.
3. **Stop reason específica**: alguns modelos retornam `end_turn`, `tool_use`, `max_tokens`, `stop_sequence`.
4. **Erro de tool não-recuperável**: aborta.
5. **Loop detectado**: mesma chamada de tool com mesmos args N vezes seguidas.

```go
if isLooping(history, 3) {
    return "", fmt.Errorf("loop detectado")
}

func isLooping(history []msg, n int) bool {
    // checa se últimas N tool calls são idênticas
}
```

## Tratamento de erros de tool

Quando tool falha, **devolva erro estruturado** em vez de propagar:

```go
result := executeTool(tu)
if result.err != nil {
    history = append(history, toolResult(tu.ID, "ERRO: " + result.err.Error(), true))
    continue // modelo pode tentar outra coisa
}
```

O modelo geralmente reage bem a mensagens de erro claras: tenta input diferente, chama outra tool, ou desiste.

## Logging e observabilidade

Cada iteração deve gerar logs estruturados:

```go
a.Logger.Info("iteration_start", "iter", iter, "history_size", len(history))
a.Logger.Info("llm_call", "model", a.Model, "input_tokens", resp.Usage.InputTokens)
a.Logger.Info("tool_call", "name", tu.Name, "input", tu.Input)
a.Logger.Info("tool_result", "name", tu.Name, "duration", elapsed, "error", err)
```

Considere também tracing (OpenTelemetry) com cada iteração como span:
```go
ctx, span := tracer.Start(ctx, "agent.iteration")
defer span.End()
```

Aprofundamento: `21-observabilidade-eval.md`.

## Padrões de implementação

### Configuração via builder
```go
agent := NewAgent().
    WithModel("claude-3-5-sonnet-20241022").
    WithSystemPrompt(systemPrompt).
    WithTools(tools).
    WithMaxIters(15).
    WithLogger(logger).
    Build()
```

### Tools como interface
```go
type Tool interface {
    Name() string
    Description() string
    Schema() json.RawMessage
    Execute(ctx context.Context, input json.RawMessage) (string, error)
}
```

Cada tool é struct implementando a interface; agente registra um `[]Tool`.

### Streaming de pensamento
Em vez de esperar cada iteração completa, emita eventos:
```go
events := agent.Run(ctx, query)
for ev := range events {
    switch ev.Type {
    case EventThought:
        fmt.Println("Agent thinking:", ev.Text)
    case EventToolCall:
        fmt.Println("Calling tool:", ev.ToolName)
    case EventToolResult:
        fmt.Println("Got result:", ev.Result)
    case EventFinal:
        return ev.Text
    }
}
```

UX-friendly. Mais código.

### Cancelamento
Sempre respeite `context.Context`. Em loops longos:
```go
for iter := 0; iter < a.MaxIters; iter++ {
    select {
    case <-ctx.Done():
        return "", ctx.Err()
    default:
    }
    // ...
}
```

## Prompt do sistema robusto

Prompt típico de agente:

```xml
<role>
Você é um agente assistente de [propósito].
</role>

<ferramentas_disponiveis>
Você pode usar as seguintes ferramentas:
- search: busca em documentação interna
- read_file: lê arquivos do repositório
- run_command: executa comandos no sandbox
</ferramentas_disponiveis>

<diretrizes>
1. Pense antes de agir. Diga o que vai fazer e por quê.
2. Use uma ferramenta de cada vez quando o resultado afetar a próxima escolha.
3. Use ferramentas em paralelo quando elas forem independentes.
4. Pare quando o objetivo for atingido.
5. Se não conseguir progredir após 3 tentativas com erro, pare e explique.
6. Não tome ações destrutivas (delete, rm, drop) sem confirmar.
</diretrizes>

<formato_resposta_final>
Quando completar a tarefa, escreva:
## Resposta
[Sua resposta concisa]

## Justificativa
[Por que essa é a resposta]
</formato_resposta_final>
```

## Cache de prompt (Anthropic)

Sistemas com prompt longo (sistema + tools + histórico) podem usar **prompt caching** para reduzir custo:
```go
SystemPrompt: anthropic.F([]anthropic.TextBlockParam{{
    Text: anthropic.F(systemText),
    CacheControl: anthropic.F(anthropic.CacheControlEphemeralParam{
        Type: anthropic.F(anthropic.CacheControlEphemeralTypeEphemeral),
    }),
}})
```

90% de desconto no prompt cacheado em chamadas subsequentes (TTL de minutos). Ideal para agentes que reusam o mesmo system prompt e tools.

## Versão didática mínima (sem features)

```go
func MinimalAgent(ctx context.Context, client *anthropic.Client, query string, tools []ToolDef) (string, error) {
    history := []anthropic.MessageParam{
        anthropic.NewUserMessage(anthropic.NewTextBlock(query)),
    }
    
    for i := 0; i < 10; i++ {
        resp, _ := client.Messages.New(ctx, ...) // simplificado
        history = append(history, respToParam(resp))
        
        toolCalls := extractToolUses(resp)
        if len(toolCalls) == 0 {
            return extractText(resp), nil
        }
        
        results := []anthropic.ContentBlockParamUnion{}
        for _, tc := range toolCalls {
            out, _ := executeTool(tc, tools)
            results = append(results, anthropic.NewToolResultBlock(tc.ID, out, false))
        }
        history = append(history, anthropic.NewUserMessage(results...))
    }
    return "", fmt.Errorf("max iters")
}
```

## Armadilhas comuns

1. **Esquecer de anexar a resposta do assistente ao histórico**: modelo perde memória do que fez.
2. **Anexar tool result no role errado**: resultados vão em user messages, não assistant.
3. **Sem max iterations**: loop infinito e fatura cara.
4. **Tools que retornam stdout cru gigante**: explode contexto. Resuma antes.
5. **Não tratar erro de tool**: agente trava ou alucina ações.
6. **Frameworks por padrão**: você pula o aprendizado fundamental. Implemente do zero primeiro.
7. **Logging insuficiente**: agente "não funciona" e você não sabe por quê.

## Conexões

- Pré-requisitos: `08-tool-use-function-calling.md`, `15-agentes-fundamentos.md`
- Próximo: `17-multi-agent-subagents.md`
- Padronização: `18-mcp-protocol.md`
- Observabilidade: `21-observabilidade-eval.md`
