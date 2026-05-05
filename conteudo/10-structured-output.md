# 10 — Structured Output

> **Fase**: Fase 2 — LLM básico &nbsp;·&nbsp; **Leitura**: 25min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 08
>
> **Você aprende**: JSON mode, schemas, validação e quando vale a pena

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Structured output** é a capacidade de garantir que a saída de um LLM siga um **formato estrutural específico** (JSON, com schema definido), em vez de texto livre.

## Por que importa

Em produtos reais, você raramente quer que o LLM "escreva texto bonito". Você quer **dados** que seu código processa: campos extraídos, classificações, listas tipadas. Texto livre quebra parsers; output estruturado não.

## Abordagens

### 1. JSON mode (OpenAI, Anthropic em alguns endpoints)

Você ativa um flag e o modelo é forçado a gerar JSON sintaticamente válido (mas não necessariamente seguindo um schema específico).

OpenAI:
```json
{
  "model": "gpt-4o",
  "response_format": { "type": "json_object" },
  "messages": [...]
}
```

Garante: JSON válido sintaticamente.
Não garante: schema específico, nomes de campos, tipos.

### 2. Structured Outputs com schema (OpenAI)

OpenAI introduziu (2024) suporte nativo a JSON Schema:

```json
{
  "model": "gpt-4o",
  "response_format": {
    "type": "json_schema",
    "json_schema": {
      "name": "user",
      "schema": {
        "type": "object",
        "properties": {
          "name": {"type": "string"},
          "age":  {"type": "integer"}
        },
        "required": ["name", "age"],
        "additionalProperties": false
      },
      "strict": true
    }
  }
}
```

Garante: JSON segue o schema **exatamente**.

### 3. Tool use como structured output (Anthropic / OpenAI)

Truque: defina uma tool com o schema desejado e force o modelo a chamá-la.

```go
tool := anthropic.ToolParam{
    Name:        "extract_user",
    Description: "Extrai informações de usuário",
    InputSchema: anthropic.ToolInputSchemaParam{
        Type: anthropic.ToolInputSchemaTypeObject,
        Properties: map[string]any{
            "name": map[string]any{"type": "string"},
            "age":  map[string]any{"type": "integer"},
        },
        Required: []string{"name", "age"},
    },
}

// Força o modelo a chamar essa tool
toolChoice := anthropic.ToolChoiceTool{Name: "extract_user"}
```

O `input` da chamada será o JSON estruturado. Você nem precisa "executar" a tool — o output dela **é** o resultado.

Anthropic recomenda este padrão para structured output. Funciona muito bem.

### 4. Prompt + parsing (legado)

Pedir JSON via prompt e tentar fazer parse:

```
"Responda em JSON: {\"name\": \"...\", \"age\": ...}"
```

Funciona, mas **frágil**: modelo pode adicionar texto antes/depois, escapar errado, etc. Use só se outras abordagens não estiverem disponíveis.

## Padrão de uso em Go

```go
type User struct {
    Name string `json:"name"`
    Age  int    `json:"age"`
}

func extractUser(ctx context.Context, text string) (*User, error) {
    tools := []anthropic.ToolParam{{
        Name:        anthropic.F("extract_user"),
        Description: anthropic.F("Extrai info de usuário do texto"),
        InputSchema: anthropic.F(anthropic.ToolInputSchemaParam{
            Type: anthropic.F(anthropic.ToolInputSchemaTypeObject),
            Properties: anthropic.F(map[string]any{
                "name": map[string]any{"type": "string"},
                "age":  map[string]any{"type": "integer"},
            }),
            Required: anthropic.F([]string{"name", "age"}),
        }),
    }}
    
    resp, err := client.Messages.New(ctx, anthropic.MessageNewParams{
        Model:       anthropic.F("claude-3-5-sonnet-20241022"),
        MaxTokens:   anthropic.F(int64(1024)),
        Temperature: anthropic.F(0.0),
        Tools:       anthropic.F(tools),
        ToolChoice:  anthropic.F[anthropic.ToolChoiceUnionParam](anthropic.ToolChoiceToolParam{
            Type: anthropic.F(anthropic.ToolChoiceToolTypeTool),
            Name: anthropic.F("extract_user"),
        }),
        Messages: anthropic.F([]anthropic.MessageParam{
            anthropic.NewUserMessage(anthropic.NewTextBlock(text)),
        }),
    })
    if err != nil { return nil, err }
    
    for _, block := range resp.Content {
        if tu, ok := block.AsToolUseBlock(); ok {
            var u User
            if err := json.Unmarshal(tu.Input, &u); err != nil {
                return nil, fmt.Errorf("parse tool input: %w", err)
            }
            return &u, nil
        }
    }
    return nil, fmt.Errorf("modelo não chamou a tool")
}
```

## Schemas avançados

JSON Schema suporta:

- **enum**: valores fixos
  ```json
  "severity": {"type": "string", "enum": ["low", "medium", "high"]}
  ```
- **arrays tipados**:
  ```json
  "tags": {"type": "array", "items": {"type": "string"}}
  ```
- **objetos aninhados**:
  ```json
  "address": {
    "type": "object",
    "properties": {"city": {"type": "string"}}
  }
  ```
- **constraints**:
  ```json
  "age": {"type": "integer", "minimum": 0, "maximum": 150}
  ```

> Cuidado: nem todos provedores respeitam todas as constraints (`minimum`, `pattern`). Os modelos seguem por convenção, não por validação rígida — exceto OpenAI Structured Outputs em modo `strict`.

## Validação pós-parsing

Mesmo com structured output rigoroso, **valide**:

```go
import "github.com/go-playground/validator/v10"

type User struct {
    Name string `json:"name" validate:"required,min=1"`
    Age  int    `json:"age"  validate:"gte=0,lte=150"`
    Email string `json:"email" validate:"omitempty,email"`
}

v := validator.New()
if err := v.Struct(user); err != nil {
    return nil, fmt.Errorf("validacao: %w", err)
}
```

Considere LLM como "fonte não-confiável" e valide como faria com input externo qualquer.

## Trade-offs

| Abordagem | Garantia | Flexibilidade | Esforço |
|-----------|----------|---------------|---------|
| Prompt + parse | Baixa | Alta | Baixo |
| JSON mode | Sintaxe | Média | Baixo |
| Schema strict (OpenAI) | Total | Baixa | Médio |
| Tool use forçado | Total na prática | Boa | Médio |

Para a maioria dos casos no plano:
- **Anthropic**: tool use forçado
- **OpenAI**: structured outputs com schema strict

## Quando texto livre é melhor

Não force JSON quando:
- Você quer prosa (resumo, explicação)
- Formato é heterogêneo de fato
- Pequena variação na estrutura é aceitável

JSON serve a **dados estruturados**, não a comunicação natural.

## Snippet completo: extração de PR title

```go
type PRMetadata struct {
    Type      string   `json:"type"      validate:"oneof=feat fix chore docs refactor test"`
    Scope     string   `json:"scope"`
    Summary   string   `json:"summary"   validate:"required,max=72"`
    Breaking  bool     `json:"breaking"`
    Labels    []string `json:"labels"`
}

func extractPRMeta(ctx context.Context, diff string) (*PRMetadata, error) {
    schema := map[string]any{
        "type": "object",
        "properties": map[string]any{
            "type":     map[string]any{"type": "string", "enum": []string{"feat","fix","chore","docs","refactor","test"}},
            "scope":    map[string]any{"type": "string"},
            "summary":  map[string]any{"type": "string", "maxLength": 72},
            "breaking": map[string]any{"type": "boolean"},
            "labels":   map[string]any{"type": "array", "items": map[string]any{"type": "string"}},
        },
        "required": []string{"type", "summary"},
    }
    // ... define tool com schema, força tool_choice, parse, validate
}
```

## Armadilhas comuns

1. **Confiar em JSON mode sem schema**: gera JSON válido, mas com chaves erradas. Use schema sempre que possível.
2. **Schema gigante**: degrada qualidade. Prefira schemas focados; quebre em múltiplas chamadas.
3. **Não setar `temperature=0`**: variabilidade no output estruturado é raramente desejada.
4. **Não validar pós-parse**: modelo pode passar string vazia, valor fora do enum, etc. Valide.
5. **Esquecer `additionalProperties: false`**: alguns modos permitem campos extras. Bloqueie se quiser estrito.

## Conexões

- Pré-requisito: `08-tool-use-function-calling.md` (a técnica de tool-as-output)
- Aprofundamento: `21-observabilidade-eval.md` (validar com golden files)
- Avaliação: prompts + golden outputs estruturados são a base de eval automatizado
