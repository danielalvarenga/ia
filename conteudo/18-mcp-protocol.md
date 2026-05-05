# 18 — MCP (Model Context Protocol)

> **Fase**: Fase 4 — Agentes &nbsp;·&nbsp; **Leitura**: 35min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 15
>
> **Você aprende**: Model Context Protocol em detalhe, com cliente/servidor em Go

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**MCP (Model Context Protocol)** é um padrão aberto, criado pela Anthropic em 2024, para **expor tools, resources e prompts** entre LLM hosts (clientes) e servidores. Resolve o problema "cada IDE/app tem sua própria forma de plugar tools".

Analogia: **MCP está para LLMs assim como LSP (Language Server Protocol) está para editores de código**. Você escreve um servidor uma vez; qualquer cliente compatível usa.

## Por que importa

Antes do MCP, integrar tools customizadas em um produto LLM exigia escrever código específico para cada host (Claude Desktop, Cursor, OpenCode, etc). Com MCP:

- Você expõe seu sistema (DB, API, FS) **uma única vez** como servidor MCP
- Qualquer cliente compatível pode usar
- Comunidade compartilha servidores MCP genéricos (filesystem, git, slack, etc.)

## Arquitetura

```
[Host (Claude Desktop)]
    |
    | MCP (JSON-RPC sobre stdio ou HTTP/SSE)
    |
[Servidor MCP customizado]
    |
    +-- Tools     (funções executáveis)
    +-- Resources (conteúdo legível)
    +-- Prompts   (templates pré-definidos)
```

### Componentes

- **Host**: aplicação que usa LLMs (Claude Desktop, Cursor, OpenCode, etc.).
- **Cliente**: parte do host que fala MCP.
- **Servidor**: programa que expõe capacidades via MCP.

Um host pode falar com **vários servidores** simultaneamente.

## Transportes

MCP suporta:
- **stdio**: servidor é executado como subprocesso; comunicação via stdin/stdout. Mais comum para servidores locais.
- **HTTP + SSE (Server-Sent Events)**: servidor remoto.
- **Streamable HTTP** (mais novo): substitui SSE.

## Conceitos centrais

### Tools

Funções executáveis. Equivalente a tool use de LLM, mas exposto via MCP em vez de hardcoded:

```json
{
  "name": "search_jira",
  "description": "Busca tickets do Jira",
  "inputSchema": {
    "type": "object",
    "properties": {
      "query": { "type": "string" }
    },
    "required": ["query"]
  }
}
```

Cliente pega lista de tools do servidor, repassa ao LLM, e quando LLM decide usar, cliente envia chamada ao servidor MCP, que executa e retorna.

### Resources

Conteúdo somente-leitura que o cliente pode incluir no contexto. Exemplos:
- Arquivos no FS
- Rows de DB
- Documentos
- Logs recentes

```json
{
  "uri": "file:///docs/readme.md",
  "name": "README",
  "description": "Documentação principal",
  "mimeType": "text/markdown"
}
```

Cliente lista resources, e/ou usuário/LLM seleciona quais incluir no contexto.

### Prompts

Templates de prompt pré-definidos que o servidor expõe. Usuário pode invocar via menu/comando.

```json
{
  "name": "code_review",
  "description": "Template para revisão de código",
  "arguments": [
    { "name": "file_path", "required": true }
  ]
}
```

Quando usuário invoca, servidor retorna prompt pré-formatado (com argumentos preenchidos) que o cliente envia ao LLM.

## Mensagens (JSON-RPC 2.0)

MCP usa JSON-RPC 2.0. Mensagens-chave:

### Initialize
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "initialize",
  "params": {
    "protocolVersion": "2024-11-05",
    "capabilities": {...},
    "clientInfo": {"name": "claude-desktop", "version": "1.0"}
  }
}
```

### List tools
```json
{ "jsonrpc": "2.0", "id": 2, "method": "tools/list" }
```

### Call tool
```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "method": "tools/call",
  "params": {
    "name": "search_jira",
    "arguments": { "query": "bug auth" }
  }
}
```

### Resposta de tool
```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "result": {
    "content": [
      { "type": "text", "text": "Encontrei 3 tickets: ..." }
    ]
  }
}
```

Equivalentes existem para `resources/list`, `resources/read`, `prompts/list`, `prompts/get`.

## Servidor MCP em Go

SDK oficial: `github.com/modelcontextprotocol/go-sdk`.

Estrutura típica:

```go
import "github.com/modelcontextprotocol/go-sdk/mcp"

func main() {
    server := mcp.NewServer(&mcp.Implementation{
        Name:    "devassist",
        Version: "0.1.0",
    }, nil)
    
    // Registrar tool
    mcp.AddTool(server, &mcp.Tool{
        Name:        "search_docs",
        Description: "Busca em docs internos",
        InputSchema: jsonSchema,
    }, func(ctx context.Context, req *mcp.CallToolRequest, args SearchArgs) (*mcp.CallToolResult, any, error) {
        // executar busca, retornar resultado
        return &mcp.CallToolResult{
            Content: []mcp.Content{&mcp.TextContent{Text: "..."}},
        }, nil, nil
    })
    
    // Iniciar servidor via stdio
    if err := server.Run(context.Background(), &mcp.StdioTransport{}); err != nil {
        log.Fatal(err)
    }
}
```

Cliente como Claude Desktop apontaria para esse executável em `claude_desktop_config.json`.

## Configurando cliente

### Claude Desktop
```json
// ~/Library/Application Support/Claude/claude_desktop_config.json
{
  "mcpServers": {
    "devassist": {
      "command": "/usr/local/bin/devassist-mcp",
      "args": ["--mode", "mcp"]
    }
  }
}
```

Reinicia Claude Desktop e tools/resources aparecem.

### OpenCode (parecido)
Configuração em `opencode.json` ou similar.

## Capacidades opcionais

Servidor declara capacidades em `initialize`:
```json
{
  "capabilities": {
    "tools": {},
    "resources": { "subscribe": true, "listChanged": true },
    "prompts": { "listChanged": true },
    "logging": {},
    "sampling": {}
  }
}
```

- **tools**: oferece tools.
- **resources**: oferece resources. `subscribe`: cliente pode receber updates. `listChanged`: notifica quando lista mudar.
- **prompts**: oferece prompts.
- **logging**: servidor envia logs ao cliente.
- **sampling** (avançado): servidor pode pedir ao cliente que faça uma chamada LLM em seu nome.

## Sampling (capability avançada)

Servidor pode **pedir ao host que execute uma chamada LLM**:
```
Servidor → host: "execute esta query LLM e me devolva"
Host: faz chamada (com modelo configurado pelo usuário) e retorna
```

Útil quando servidor precisa de raciocínio LLM mas não quer (ou não pode) ter sua própria chave de API.

## Roots (escopo de filesystem)

Servidores podem operar dentro de "roots" definidos pelo cliente — diretórios permitidos. Permite limitar escopo de servidores que acessam FS.

## Notificações

MCP suporta notificações (sem resposta esperada):
- `notifications/resources/updated`: resource X mudou
- `notifications/cancelled`: cliente cancelou request

Útil em casos com estado dinâmico (logs ao vivo, FS watch, etc.).

## Padrão de uso

### Ecossistema

Servidores MCP populares (verificar disponibilidade atual):
- **filesystem**: leitura/escrita de FS
- **git**: operações git
- **github**: API do GitHub
- **slack**: integração Slack
- **postgres**: queries SQL
- **memory**: memória persistente para LLMs
- **brave-search**: busca web
- ... muitos outros

Você pode usar ecossistema existente sem escrever nada.

### Quando criar seu servidor

- Integração com sistema interno
- API customizada
- Tools específicas da sua organização
- Ferramentas que querem ser plug-and-play em vários hosts

## DevAssist como servidor MCP

No plano (Sem 10), você expõe DevAssist como servidor MCP. Capacidades possíveis:

- **Tools**:
  - `search_codebase(query)`: busca semântica no repo
  - `find_definition(symbol)`: localiza onde algo é definido
  - `analyze_function(file, line)`: análise de uma função
- **Resources**:
  - `code://{path}`: arquivos do repo
  - `notes://daily/{date}`: notas pessoais
- **Prompts**:
  - `review_pr(diff)`: revisão de PR
  - `explain_function(symbol)`: explicação de função

Cliente pode ser Claude Desktop, OpenCode, ou qualquer outro compatível.

## Debugging

### MCP Inspector
Ferramenta da Anthropic (`@modelcontextprotocol/inspector`) que conecta a um servidor MCP e permite testar tools, resources, prompts manualmente.

### Logs
Servidor pode enviar logs ao cliente via capability `logging`. Cliente os exibe (em algum painel).

### Tracing
Adicione tracing/logging local em seu servidor para diagnosticar.

## Padrões de design

### Tools focadas
Mesma regra de tool use direto: nome claro, descrição rica, schema estrito.

### Resources hierárquicos
Use URIs estruturadas:
```
docs://api/auth
docs://api/billing
notes://meeting/2025-01-15
```

### Prompts parametrizados
Use `arguments` para customizar:
```json
{
  "name": "review_pr",
  "arguments": [
    { "name": "diff", "required": true },
    { "name": "focus", "description": "ex: 'security' ou 'performance'" }
  ]
}
```

## Segurança

MCP não impõe segurança por si. Você é responsável por:
- **Validar inputs** das tool calls (SQL injection, path traversal, etc.)
- **Limitar escopo de FS** (use roots)
- **Autenticar** acesso a APIs externas
- **Sandboxing** se executar código

## Limitações atuais

- **Spec ainda evolui** (transports mudaram em 2024-2025)
- **Falta de descoberta automática**: usuário ainda configura manualmente quais servidores rodar
- **Performance variável** com muitos servidores: lista de tools cresce, contexto incha

## Snippet completo: tool em servidor MCP Go

```go
package main

import (
    "context"
    "encoding/json"
    "log"
    
    "github.com/modelcontextprotocol/go-sdk/mcp"
)

type SearchArgs struct {
    Query string `json:"query"`
}

func main() {
    server := mcp.NewServer(&mcp.Implementation{
        Name: "search-server", Version: "0.1.0",
    }, nil)
    
    schema, _ := json.Marshal(map[string]any{
        "type": "object",
        "properties": map[string]any{
            "query": map[string]any{"type": "string", "description": "termo de busca"},
        },
        "required": []string{"query"},
    })
    
    mcp.AddTool(server, &mcp.Tool{
        Name:        "search",
        Description: "busca semântica em docs",
        InputSchema: schema,
    }, func(ctx context.Context, req *mcp.CallToolRequest, args SearchArgs) (*mcp.CallToolResult, any, error) {
        results := doSearch(args.Query)
        return &mcp.CallToolResult{
            Content: []mcp.Content{&mcp.TextContent{Text: results}},
        }, nil, nil
    })
    
    if err := server.Run(context.Background(), &mcp.StdioTransport{}); err != nil {
        log.Fatal(err)
    }
}

func doSearch(query string) string {
    // implementação real
    return "resultado da busca"
}
```

## Armadilhas comuns

1. **Esquecer de declarar capability**: cliente não vê suas tools/resources.
2. **Schema mal escrito**: cliente filtra ou LLM passa dados errados.
3. **Não validar input no servidor**: vulnerabilidade.
4. **Servidor que trava**: stdio precisa de reads/writes constantes; deadlocks são reais.
5. **Logs em stdout**: corrompe o canal MCP. Use stderr ou logging capability.
6. **Esquecer de pinar versão do protocol**: incompatibilidades silenciosas.

## Conexões

- Pré-requisitos: `08-tool-use-function-calling.md`, `15-agentes-fundamentos.md`
- Próximo: `19-skills-anthropic.md`
- Spec oficial: https://modelcontextprotocol.io
