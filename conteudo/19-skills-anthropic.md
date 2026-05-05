# 19 — Skills (Anthropic)

> **Fase**: Fase 4 — Agentes &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 18
>
> **Você aprende**: Skills: o que são, como funcionam, quando usar vs tools

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Skill** (no contexto Anthropic, 2025) é um pacote auto-contido, **carregável sob demanda** por um agente, que expande suas capacidades. Uma skill contém:

- **Instruções** (markdown) explicando como executar uma tarefa
- **Scripts opcionais** (executáveis auxiliares)
- **Recursos** (templates, exemplos, dados)

Diferente de tool: tool é uma **chamada de função**; skill é **conhecimento contextual + recursos** que o agente carrega quando relevante.

## Por que importa

Skills resolvem problemas de design onde:
- **Tool não cabe** (não é uma única função, é um workflow)
- **Prompt no system message está enorme**
- **Você quer modularidade**: capacidade ligada/desligada por contexto

Skills servem como "expansão do conhecimento operacional" do agente. Um agente sem a skill não sabe X; com a skill carregada, sabe.

## Anatomia de uma skill

Layout típico:
```
my-skill/
├── SKILL.md          # instruções principais (obrigatório)
├── examples/         # exemplos de uso
│   ├── good.md
│   └── bad.md
├── templates/        # templates reutilizáveis
│   └── pr-template.md
└── scripts/          # auxiliares executáveis
    └── extract.sh
```

### SKILL.md (mínimo)

```markdown
# Code Review Skill

## Quando usar
Use esta skill quando o usuário pedir para revisar um PR, MR, ou diff de código.

## Procedimento
1. Identifique a linguagem do código
2. Carregue o checklist em `templates/checklist.md`
3. Para cada item do checklist:
   - Avalie o código
   - Anote findings com referência (file:line)
4. Use `templates/output.md` como formato final

## Critérios
- Idiomatismos da linguagem
- Tratamento de erros
- Concorrência segura
- Testes adequados

## Limites
- Não modifique código, apenas comente
- Foque em problemas concretos, não estilo subjetivo
```

## Como funciona

### Carregamento
Em vez do agente ter todas as skills no system prompt:
1. Skills ficam disponíveis no FS ou registry
2. Agente tem uma tool `load_skill(name)` ou similar
3. Quando relevante, agente carrega a skill (lê `SKILL.md` + recursos)
4. Continua com conhecimento expandido no contexto

### Carregamento progressivo
Skill bem desenhada não joga tudo no contexto de uma vez:
- `SKILL.md` é um índice/menu
- Agente lê só o que precisa (templates específicos, exemplos relevantes)
- Reduz desperdício de contexto

## Skill vs Tool vs Prompt vs Resource (MCP)

| Conceito | Natureza | Quando usar |
|----------|----------|-------------|
| **Tool** | Função executável | Ação atômica (ler arquivo, query DB) |
| **Skill** | Conhecimento + recursos | Workflow ou domínio especializado |
| **Prompt (MCP)** | Template parametrizado | Tarefa repetível com variáveis |
| **Resource (MCP)** | Conteúdo legível | Dado consultado |

Pode haver sobreposição. Em muitos casos, uma skill **usa** tools internamente (definidas pelo agente ou via MCP).

## Skills no plano DevAssist

Skills sugeridas para o DevAssist (Sem 11):

### `code-review`
```
code-review/
├── SKILL.md
├── checklists/
│   ├── go.md
│   ├── typescript.md
│   └── general.md
├── examples/
│   ├── good-review.md
│   └── bad-review.md
└── templates/
    └── output-format.md
```

### `commit-message`
```
commit-message/
├── SKILL.md             # quando e como gerar
├── conventions.md       # convenção (ex: Conventional Commits)
└── examples/
    ├── feat.md
    ├── fix.md
    └── breaking.md
```

### `bug-investigation`
```
bug-investigation/
├── SKILL.md
├── procedures/
│   ├── reproduce.md
│   ├── isolate.md
│   └── document.md
└── scripts/
    └── extract-stack.sh
```

### `release-notes`
```
release-notes/
├── SKILL.md
├── template.md
└── scripts/
    ├── extract-commits.sh
    └── group-by-type.sh
```

## Padrões de design para skills

### 1. SKILL.md como menu
O arquivo principal é índice. Conteúdo profundo está em outros arquivos. Agente lê `SKILL.md`, decide o que mais carregar.

### 2. Auto-descrição
SKILL.md deve responder claramente:
- **Quando** usar
- **Como** usar (passo a passo)
- **O que** retornar (formato)
- **Limites**

### 3. Composição
Skills podem se referenciar:
```
Para gerar release notes:
1. Use a skill commit-message para entender categorias
2. Aplique template.md
```

### 4. Scripts auxiliares
Quando uma operação é determinística (regex, parsing), extraia para script. Agente chama o script via tool de execução.

```bash
#!/bin/bash
# scripts/extract-commits.sh
git log $1..$2 --oneline | awk '{print $1, substr($0, index($0, $2))}'
```

Agente pega o resultado e processa.

### 5. Versionamento
Skills evoluem. Versione em git. Tags semânticas se relevante.

## Exemplo concreto: SKILL.md de code-review

```markdown
# Skill: Code Review

## Propósito
Revisar diffs de código, identificando problemas e sugerindo melhorias.

## Quando usar
- Usuário pede revisão de PR/MR
- Diff é fornecido (texto ou via tool `get_diff`)
- Linguagem é Go, TypeScript ou Python

Não use para:
- Refatorar código (use refactor skill)
- Escrever testes (use test-writing skill)

## Procedimento

### Passo 1: Carregar checklist
Identifique a linguagem do diff. Carregue:
- Go → `checklists/go.md`
- TypeScript → `checklists/typescript.md`
- Outros → `checklists/general.md`

### Passo 2: Análise
Para cada item do checklist:
1. Avalie o diff
2. Se há problema, anote:
   - `file.ext:line`: descrição
   - severidade: crítico / médio / baixo
   - sugestão (se aplicável)

### Passo 3: Saída
Use o template em `templates/review.md`:

\`\`\`markdown
## Resumo
{1-2 frases}

## Críticos
- ...

## Médios
- ...

## Sugestões
- ...
\`\`\`

## Limites
- Não modifique o código
- Não invente arquivos não presentes no diff
- Se diff for muito grande (>2000 linhas), peça para focar em uma parte

## Exemplos
- Bom: `examples/good.md`
- Ruim (com motivo): `examples/bad.md`
```

## Como o agente "decide" usar uma skill

Algumas estratégias:

### A. Discovery via system prompt
System prompt lista skills disponíveis (resumo):
```
Skills disponíveis:
- code-review: revisão de PRs e diffs
- commit-message: geração de commits convencionais
- bug-investigation: investigação de bugs
```

Agente decide quando carregar via tool `load_skill(name)`.

### B. Skill packs sempre ativas
Em contextos específicos, certas skills carregam por padrão.

### C. Roteamento prévio
Antes do agente começar, classificador (LLM ou regra) escolhe skills e injeta.

### D. Skills como sub-agentes
Cada skill vira um sub-agente especializado, com seu próprio prompt e tools. Orchestrator delega.

## Implementação no DevAssist (linhas gerais)

```go
type Skill struct {
    Name        string
    Description string
    Path        string
}

type SkillRegistry struct {
    skills map[string]Skill
    fs     fs.FS
}

func (r *SkillRegistry) Load(name string) (string, error) {
    skill, ok := r.skills[name]
    if !ok { return "", fmt.Errorf("skill %s não existe", name) }
    
    data, err := fs.ReadFile(r.fs, filepath.Join(skill.Path, "SKILL.md"))
    if err != nil { return "", err }
    return string(data), nil
}

// Tool exposta ao agente
func loadSkillTool(reg *SkillRegistry) ToolDef {
    return ToolDef{
        Name: "load_skill",
        Description: "Carrega uma skill com instruções e recursos. Use quando a tarefa se enquadrar em uma skill conhecida.",
        InputSchema: schemaWith("name", "string"),
        Execute: func(ctx context.Context, input json.RawMessage) (string, error) {
            var args struct{ Name string }
            json.Unmarshal(input, &args)
            return reg.Load(args.Name)
        },
    }
}
```

Skills podem também ter tools próprias (específicas da skill), que ficam disponíveis após carregamento.

## Skills vs prompt engineering inflado

Sem skills, todo conhecimento operacional vai para system prompt:
```
System prompt:
"Você sabe revisar código, escrever commits, investigar bugs, gerar release notes...
[5000 tokens de instruções]"
```

Problemas:
- Contexto inicial enorme (custo)
- Modelo distrai-se em casos onde só uma skill é relevante
- Difícil de manter

Com skills:
- System prompt menor (lista de skills disponíveis)
- Skill é carregada só quando precisa
- Cada skill é um arquivo testável/versionável

## Quando NÃO usar skills

- Tarefa única e simples (use tool ou prompt direto)
- Tarefa requer contexto profundo do agente (skill seria excesso)
- Agente é especializado em só uma coisa (system prompt já cobre)

## Limitações

- **Spec ainda jovem**: convenções podem mudar
- **Performance**: carregar skill adiciona iteração e tokens
- **Discovery**: agente pode não descobrir skill relevante (depende de descrição clara)
- **Composição complexa**: skills que dependem de skills podem ficar confusas

## Padrões avançados

### Skill chains
Skill A invoca skill B no seu fluxo:
```
release-notes →
  carrega commit-message (para categorizar)
  carrega changelog-format (para estrutura)
```

Documente dependências explicitamente.

### Skill versioning
```
skills/
  code-review-v1/
  code-review-v2/
```

Agente usa versão atual; usuário pode pinar versão antiga se quiser estabilidade.

### Skill with state
Skills podem manter estado entre invocações (em memória externa). Cuidado: complexidade aumenta.

## Diferença com Anthropic Computer Use

**Computer Use** é uma capacidade onde o modelo controla o computador (mouse, teclado, screenshots). É uma feature específica de modelos certos (Claude 3.5 Sonnet+ com Computer Use).

Skills são padrão geral de design; Computer Use é uma capacidade. Você pode ter uma skill que usa Computer Use, mas o conceito é independente.

## Armadilhas comuns

1. **Confundir skill com tool**: skill é conhecimento + recursos; tool é função.
2. **SKILL.md vago**: agente não sabe quando usar.
3. **Skill que faz tudo**: vira impossível manter.
4. **Sem exemplos**: agente erra formato.
5. **Hardcode em vez de skills**: tudo no system prompt fica monstruoso.
6. **Sem teste**: skill funciona "no olho", quebra em produção.

## Conexões

- Pré-requisitos: `08-tool-use-function-calling.md`, `15-agentes-fundamentos.md`, `18-mcp-protocol.md`
- Próximo: `20-llms-locais.md`
- Doc oficial: https://www.anthropic.com (busque "skills")
