# 07 — Prompt Engineering

> **Fase**: Fase 2 — LLM básico &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 04, 05
>
> **Você aprende**: Técnicas, padrões e anti-padrões de prompts

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Prompt engineering** é a prática de **estruturar a entrada para um LLM** de modo a obter saídas mais precisas, consistentes e úteis. Inclui escolha de formato, instruções, exemplos, restrições e convenções específicas do modelo.

Não é "magia" nem "truque" — é design de interface, do mesmo nível de design de API.

## Por que importa

O mesmo modelo, com prompts diferentes, pode parecer brilhante ou completamente inútil. Antes de mudar de modelo, melhore o prompt.

## Estrutura típica de um prompt

### System prompt
Define **papel, regras, formato e contexto persistente**. Aparece uma única vez por sessão.

```
Você é um assistente de revisão de código Go. Sempre responda em português.
Avalie cada PR contra os critérios:
1. Idiomatismos Go
2. Tratamento de erros
3. Concorrência segura
4. Testes adequados

Use formato Markdown. Seja direto e técnico.
```

### User messages
Input do usuário. Em chat, podem ser várias.

### Assistant messages
Respostas anteriores do modelo (no histórico).

## Princípios fundamentais

### 1. Seja específico
Vago: "Escreva sobre Go"
Bom: "Escreva 3 parágrafos comparando goroutines e threads do POSIX, focando em custo de criação e uso de memória, em português técnico."

### 2. Mostre o formato esperado
Em vez de descrever o formato com palavras, **exemplifique-o**:

```
Liste 3 livros no formato:
- Título (Autor, Ano): breve descrição

Exemplo:
- The Pragmatic Programmer (Hunt & Thomas, 1999): clássico sobre boas práticas.
```

### 3. Use delimitadores claros
Separe seções com cabeçalhos ou tags. Claude responde particularmente bem a **XML tags**:

```xml
<contexto>
Documentação técnica do projeto X.
</contexto>

<pergunta>
Como configurar autenticação?
</pergunta>

<instrucoes>
Responda apenas com base no contexto. Se não souber, diga "não sei".
</instrucoes>
```

OpenAI também respeita XML, mas **delimitadores Markdown** (`###`, ` ``` `) e seções nomeadas funcionam bem.

### 4. Dê o contexto antes da pergunta
Ordem importa. Coloque informações relevantes **antes** da pergunta. Modelos atendem melhor a instruções no início e no fim do prompt (ver "lost in the middle" em `04-tokens-embeddings-contexto.md`).

### 5. Restrinja explicitamente
Modelos preenchem lacunas com palpites. Restrinja:
- "Use apenas o contexto fornecido"
- "Se não souber, responda 'não sei'"
- "Não invente fontes"
- "Limite a 200 palavras"

## Técnicas

### Zero-shot
Sem exemplos. Confia no conhecimento prévio do modelo.

```
Classifique este texto como positivo, negativo ou neutro:
"O serviço foi excelente, mas a comida estava fria."
```

### Few-shot
Inclui exemplos no prompt. Mostra padrão.

```
Classifique como positivo, negativo ou neutro.

Texto: "Adorei!"  
Classificação: positivo

Texto: "Foi terrível"  
Classificação: negativo

Texto: "Estava ok"  
Classificação: neutro

Texto: "O serviço foi excelente, mas a comida estava fria."
Classificação:
```

Few-shot é essencial para:
- Formatos não-padrão
- Tarefas de domínio específico
- Edge cases que você quer cobrir

**Cuidado**: poucos exemplos com viés podem enviesar saída. Use exemplos diversos.

### Chain-of-Thought (CoT)
Pede o raciocínio antes da resposta. Melhora reasoning.

```
Pergunta: "Tenho 12 maçãs. Dou 3 para Maria e 2 para João. Quantas restam?"

Raciocine passo a passo, depois dê a resposta final.
```

Modelos modernos fazem CoT implicitamente. Para forçar CoT:
- "Pense passo a passo antes de responder"
- "Mostre seu raciocínio"
- Use tags: `<thinking>...</thinking>`

### Role prompting
Atribua um papel.

```
Você é um auditor de segurança experiente. Revise este código procurando vulnerabilidades.
```

Funciona, mas tem retornos decrescentes. Não exagere ("Você é o melhor engenheiro do mundo!").

### Output formatting
Force formato:

```
Responda em JSON com campos: {nome, idade, profissao}.
Não inclua texto fora do JSON.
```

Para garantia rígida, use **structured output** (`10-structured-output.md`).

### XML tagging (Claude)
Anthropic recomenda XML para estruturar prompts complexos:

```xml
<documento>
{conteudo do documento}
</documento>

<historico_conversa>
{turnos anteriores}
</historico_conversa>

<instrucao>
Resuma o documento em 3 bullets, focando em decisões tomadas.
</instrucao>
```

Claude usa as tags como delimitadores semânticos com alta precisão.

### Prefilling (Claude)
Você pode **começar** a resposta do assistente. Claude continua a partir dali.

```json
{
  "messages": [
    {"role": "user", "content": "Liste 3 cores em JSON"},
    {"role": "assistant", "content": "{\n  \"cores\": ["}
  ]
}
```

Útil para forçar formato sem usar JSON mode.

### Self-consistency
Faz N chamadas com `temperature` > 0, agrega (voto majoritário ou outro).

Mais caro, mas reduz alucinações em tarefas com resposta única correta.

### Decomposição
Em vez de um prompt monstro, **decomponha em múltiplas chamadas**:

```
1. Extrair entidades
2. Validar entidades
3. Gerar resposta a partir das entidades validadas
```

Útil quando uma única chamada falha consistentemente.

## Prompts para Claude (especificidades)

A documentação da Anthropic enfatiza:

1. **XML tags** para estrutura
2. **Few-shot examples**: usar `<example>` tags
3. **Long context**: colocar documentos no início, perguntas no fim
4. **Pre-filling**: começar resposta para forçar formato
5. **System prompt** robusto: regras detalhadas no system, não no user

Exemplo robusto para Claude:

```xml
<role>
Você é um assistente que ajuda a revisar código Go.
</role>

<instrucoes>
- Sempre responda em português
- Foque em idiomatismos Go
- Cite trechos específicos do código
- Sugira refactor quando aplicável
</instrucoes>

<formato_resposta>
## Resumo
(1-2 frases)

## Pontos críticos
- ...

## Sugestões
- ...
</formato_resposta>

<codigo>
{codigo a revisar}
</codigo>
```

## Prompts para OpenAI / GPT

GPT-4/4o respondem bem a:
- Markdown estruturado
- Listas numeradas
- Few-shot com `### Example` separadores
- Function calling para output estruturado

## Anti-padrões

1. **Prompt gigante e desorganizado**: divida em seções claras.
2. **Instruções contraditórias**: "Seja conciso. Inclua todos os detalhes." → resultado imprevisível.
3. **"Não faça X" sem alternativa**: modelos lidam mal com negações puras. Diga o que fazer.
   - Ruim: "Não use markdown."
   - Bom: "Responda em texto plano, sem formatação."
4. **Confiar em "linguagem boa"**: "Por favor, gentilmente..." — não muda significativamente o output.
5. **Pedir reasoning depois da resposta**: o reasoning influencia o token gerado. Peça **antes**.
6. **Exemplos enviesados em few-shot**: 3 exemplos positivos → modelo tende a classificar tudo positivo.

## Iteração e teste

Trate prompts como código:
- **Versione** (git)
- **Teste** (golden files)
- **Meça** (eval automatizado)
- **Documente** trade-offs

Estrutura sugerida:
```
prompts/
  review_pr/
    v1.txt
    v2.txt
    examples/
      input1.txt
      expected1.txt
```

## Snippet ilustrativo (Go)

```go
// Carregando prompt versionado
//go:embed prompts/review_pr/v2.txt
var reviewPRPrompt string

func reviewPR(ctx context.Context, code string) (string, error) {
    sys := reviewPRPrompt
    user := fmt.Sprintf("<codigo>\n%s\n</codigo>", code)
    
    resp, err := client.Messages.New(ctx, anthropic.MessageNewParams{
        Model:       anthropic.F("claude-3-5-sonnet-20241022"),
        MaxTokens:   anthropic.F(int64(2048)),
        System:      anthropic.F([]anthropic.TextBlockParam{{Text: anthropic.F(sys)}}),
        Messages:    anthropic.F([]anthropic.MessageParam{anthropic.NewUserMessage(anthropic.NewTextBlock(user))}),
        Temperature: anthropic.F(0.2),
    })
    if err != nil { return "", err }
    return resp.Content[0].Text, nil
}
```

## Como avaliar um prompt

Crie um **golden set**: 10-30 pares (input, output esperado).

```
Para cada (input, expected):
  output = run_prompt(input)
  score = compare(output, expected)  // exato, regex, LLM-judge, etc.

Reporte: precisão, recall, casos de falha
```

Use isso para **comparar versões de prompts** objetivamente.

## Conexões

- Pré-requisito: `05-parametros-de-geracao.md` (temperature, etc.)
- Próximo: `08-tool-use-function-calling.md`
- Aprofundamento: `21-observabilidade-eval.md`
- Segurança: `22-seguranca-guardrails.md` (prompt injection)
