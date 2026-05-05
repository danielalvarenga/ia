# 08 — Tool Use / Function Calling

> **Fase**: Fase 2 — LLM básico &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 07
>
> **Você aprende**: Como o LLM chama funções e como você responde de volta

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Tool use** (ou **function calling**) é o mecanismo pelo qual um LLM, em vez de responder texto livre, **emite uma chamada estruturada** para uma função externa. O sistema executa a função e devolve o resultado ao modelo, que pode então usar o resultado para gerar a resposta final ou chamar mais tools.

O LLM **não executa nada**. Ele apenas indica intenção. Seu código executa.

## Por que importa

Tool use é o **mecanismo fundamental dos agentes**. Sem tools, LLMs só geram texto. Com tools, eles podem:
- Buscar informação atualizada
- Acessar APIs e bancos de dados
- Executar código
- Modificar arquivos
- Encadear ações em loop

## Anatomia

### 1. Definir o schema da tool

Você descreve a tool em JSON Schema (ou equivalente):

```json
{
  "name": "get_weather",
  "description": "Obtém o clima atual de uma cidade.",
  "input_schema": {
    "type": "object",
    "properties": {
      "city": {
        "type": "string",
        "description": "Nome da cidade, e.g., 'São Paulo'"
      },
      "units": {
        "type": "string",
        "enum": ["celsius", "fahrenheit"],
        "default": "celsius"
      }
    },
    "required": ["city"]
  }
}
```

### 2. Enviar a tool no request

Inclui as definições na chamada à API.

### 3. Modelo decide

O modelo retorna **ou** texto **ou** uma chamada de tool:
```json
{
  "type": "tool_use",
  "id": "toolu_01abc",
  "name": "get_weather",
  "input": { "city": "São Paulo", "units": "celsius" }
}
```

### 4. Você executa
```go
result := getWeather("São Paulo", "celsius")
// result = "22°C, ensolarado"
```

### 5. Devolve o resultado
Em uma nova mensagem com role `tool` (ou bloco `tool_result` em Anthropic):
```json
{
  "type": "tool_result",
  "tool_use_id": "toolu_01abc",
  "content": "22°C, ensolarado"
}
```

### 6. Modelo gera resposta final
Com o resultado em contexto, modelo gera:
> "Em São Paulo está 22°C e ensolarado."

## Loop completo (pseudocódigo)

```
historico = [user_message]

while True:
    resp = llm.chat(historico, tools=tools_definidas)
    historico.append(resp)
    
    if resp.tem_tool_calls:
        for tc in resp.tool_calls:
            resultado = executar(tc.name, tc.input)
            historico.append({"tool_result": resultado, "id": tc.id})
    else:
        return resp.text  # resposta final
```

Modelos modernos (Claude 3.5+, GPT-4) podem chamar **múltiplas tools em paralelo** em uma única resposta.

## Boas práticas no design de tools

### Nomes claros
- `get_user_email_by_id` ✅
- `fetch` ❌

### Descrições ricas
A `description` da tool é parte do prompt. Detalhe:
- O que a tool faz
- Quando usá-la
- Limitações
- Exemplos

```json
"description": "Busca documentação técnica interna por palavra-chave. Use para perguntas sobre APIs, configurações ou processos. Retorna até 5 trechos relevantes. NÃO use para perguntas gerais."
```

### Parâmetros bem-tipados
Use `enum` para valores fixos. Use `description` em cada parâmetro:

```json
"properties": {
  "severity": {
    "type": "string",
    "enum": ["low", "medium", "high", "critical"],
    "description": "Nível de severidade do incidente"
  }
}
```

### Idempotência
Tools devem ser **seguras de chamar várias vezes**. Modelos podem repetir chamadas em retries.

### Retornos estruturados
Devolva texto **legível pelo modelo**, não JSON cru gigante. Exemplo:

Ruim:
```json
{"data":{"weather":{"current":{"temp_c":22,"condition":{"text":"Sunny"}}}}}
```

Bom:
```
Clima em São Paulo: 22°C, ensolarado.
Vento: 10 km/h leste.
Umidade: 60%.
```

### Erros claros
Quando a tool falha, devolva mensagem que o modelo possa interpretar:

```
ERRO: cidade 'Xyz' não encontrada. Verifique a grafia ou use código IATA.
```

O modelo pode então tentar outra coisa, em vez de propagar erro silencioso.

## Snippet ilustrativo (Anthropic Go SDK)

```go
import "github.com/anthropics/anthropic-sdk-go"

tools := []anthropic.ToolParam{
    {
        Name:        anthropic.F("get_weather"),
        Description: anthropic.F("Obtém clima atual de uma cidade"),
        InputSchema: anthropic.F(anthropic.ToolInputSchemaParam{
            Type: anthropic.F(anthropic.ToolInputSchemaTypeObject),
            Properties: anthropic.F(map[string]any{
                "city": map[string]any{
                    "type":        "string",
                    "description": "Nome da cidade",
                },
            }),
            Required: anthropic.F([]string{"city"}),
        }),
    },
}

resp, _ := client.Messages.New(ctx, anthropic.MessageNewParams{
    Model:     anthropic.F("claude-3-5-sonnet-20241022"),
    MaxTokens: anthropic.F(int64(1024)),
    Tools:     anthropic.F(tools),
    Messages: anthropic.F([]anthropic.MessageParam{
        anthropic.NewUserMessage(anthropic.NewTextBlock("Como está o clima em São Paulo?")),
    }),
})

// Verifica se modelo chamou tool
for _, block := range resp.Content {
    if tu, ok := block.AsToolUseBlock(); ok {
        // tu.ID, tu.Name, tu.Input
        result := executarTool(tu.Name, tu.Input)
        // continuar conversa com tool_result...
    }
}
```

## Tool choice

Você pode forçar comportamento:

- **auto**: modelo decide (padrão)
- **any**: modelo deve chamar alguma tool
- **specific**: modelo deve chamar tool X
- **none**: modelo não chama tools (só texto)

Útil em casos como: "tenho certeza que o próximo passo é chamar `search_db`, força isso".

## Padrões de uso

### Recuperação de informação
Tools que **leem** estado: `get_user`, `read_file`, `search_docs`.

### Ação no mundo
Tools que **modificam** estado: `send_email`, `create_ticket`, `delete_file`.

> Cuidado redobrado com ações destrutivas. Adicione confirmação humana quando apropriado.

### Computação
Quando LLMs erram em conta, dê uma tool: `calculate(expression)`.

### Busca semântica (RAG via tool)
Em vez de injetar contexto, expor `search` como tool. O agente decide quando buscar:

```json
{
  "name": "search_docs",
  "description": "Busca trechos relevantes em nossa documentação"
}
```

## Múltiplas tools

Modelos lidam bem com 5-15 tools. Acima disso, qualidade degrada (escolhe tool errada). Soluções:
- Agrupar tools por contexto e ativar só o subconjunto relevante
- Usar **routing tool** que decide qual subconjunto de tools usar
- Usar agentes especializados (subagents) com seu próprio toolset

## Parallel tool use

Modelos modernos chamam várias tools de uma vez quando elas são independentes:

```json
"content": [
  {"type": "tool_use", "name": "get_weather", "input": {"city": "SP"}},
  {"type": "tool_use", "name": "get_weather", "input": {"city": "RJ"}}
]
```

Execute em goroutines:

```go
var wg sync.WaitGroup
results := make(map[string]string)
mu := sync.Mutex{}

for _, tc := range toolCalls {
    wg.Add(1)
    go func(tc ToolCall) {
        defer wg.Done()
        r := executar(tc)
        mu.Lock()
        results[tc.ID] = r
        mu.Unlock()
    }(tc)
}
wg.Wait()
```

## Validação e segurança

### Validar input
LLM pode passar valores fora do schema (mais raro com modelos top, mas acontece). Valide:

```go
type GetWeatherInput struct {
    City  string `json:"city" validate:"required"`
    Units string `json:"units" validate:"omitempty,oneof=celsius fahrenheit"`
}
```

### Sandbox para tools perigosas
Tool `execute_command`? Limite escopo, use container/jail, whitelist comandos.

### Logging
Logue cada chamada (tool, input, output, latência). Crítico para debug e eval.

## Function calling em provedores

| Provedor | Suporte | Notas |
|----------|---------|-------|
| Anthropic Claude | Sim | Tool use nativo, parallel tool use |
| OpenAI | Sim | Function calling histórico, agora "tools" |
| Google Gemini | Sim | Function calling |
| Llama 3.1+ | Sim (parcial) | Via templates Hermes/Llama, qualidade variável |
| Modelos pequenos open-source | Limitado | Resultados imprevisíveis |

## Armadilhas comuns

1. **Schema vago**: modelo passa parâmetros estranhos. Refine `description` e `enum`.
2. **Tool retorna JSON gigante**: explode contexto. Resuma antes de devolver.
3. **Loop infinito**: modelo chama mesma tool repetidamente. Adicione limite de iterações e detecção.
4. **Não tratar erro de tool**: agente trava ou alucina. Sempre devolva mensagem de erro estruturada.
5. **Tool não-idempotente sem proteção**: retry duplica ação. Use idempotency keys quando aplicável.
6. **Forçar tool quando não precisa**: `tool_choice=any` em todo turno mata a fluidez. Use `auto`.

## Conexões

- Pré-requisito conceitual: `06-vocabulario-agentic.md`
- Próximo: `09-streaming-e-erros.md`
- Aprofundamento agentic: `15-agentes-fundamentos.md`, `16-loop-de-agente.md`
- Padronização: `18-mcp-protocol.md`
