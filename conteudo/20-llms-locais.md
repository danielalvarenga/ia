# 20 — LLMs Locais: Ollama, Quantização e Trade-offs

> **Fase**: Fase 5 — Produção &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 04
>
> **Você aprende**: Ollama, quantização, trade-offs, integração via Go

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Local LLM** = rodar um modelo (foundation ou fine-tuned) na sua máquina ou infra própria, sem chamar APIs externas. Tipicamente via runtimes como **Ollama**, **llama.cpp** (CPU/GPU/Metal), ou **vLLM** (servidores GPU).

## Por que importa

Razões para considerar local:
- **Privacidade**: dados não saem da máquina
- **Custo zero por inferência** (depois do hardware)
- **Sem rate limits**
- **Offline**
- **Customização profunda** (fine-tuning, quantização, acesso a logits)
- **Aprendizado**: tocar nas pontas para entender

Razões contra:
- **Qualidade abaixo de modelos top** (Claude, GPT-4)
- **Latência alta sem GPU adequada**
- **Operação**: você gerencia hardware, atualizações
- **Janelas de contexto menores** em modelos pequenos
- **Tool use mais frágil** em modelos open

## Modelos open source notáveis (2025)

| Modelo | Tamanho | Notas |
|--------|---------|-------|
| Llama 3.1 / 3.3 | 8B, 70B, 405B | Padrão atual, multilíngue |
| Llama 3.2 | 1B, 3B, 11B (vision), 90B (vision) | Pequenos e multimodais |
| Qwen 2.5 / 3 | 0.5B–72B | Excelente multilíngue, code |
| Mistral / Mixtral | 7B, 8x7B (MoE), 8x22B | Inferência eficiente em MoE |
| Gemma 2 | 2B, 9B, 27B | Google, tamanho pequeno |
| Phi-3 / Phi-4 | 3.8B–14B | Microsoft, foco eficiência |
| DeepSeek-R1 | reasoning | Reasoning aberto |
| DeepSeek-Coder | code | Especializado em código |

Atualize-se: o pace é altíssimo. Verifique HuggingFace e r/LocalLLaMA.

## Ollama

**Ollama** é um runtime que **abstrai** a complexidade de rodar LLMs localmente. CLI + servidor HTTP local com API parecida com OpenAI.

### Instalação
```bash
curl -fsSL https://ollama.com/install.sh | sh
# ou via brew, .pkg, etc.
```

### Uso básico
```bash
# Baixa e roda
ollama run llama3.1

# Lista modelos
ollama list

# Remove
ollama rm llama3.1

# Servidor (já roda automaticamente em background)
# Endpoint: http://localhost:11434
```

### API HTTP

```bash
curl http://localhost:11434/api/chat -d '{
  "model": "llama3.1",
  "messages": [
    {"role": "user", "content": "Olá!"}
  ]
}'
```

Streaming por padrão (linhas JSON).

### Cliente Go

```go
import "github.com/ollama/ollama/api"

func main() {
    client, _ := api.ClientFromEnvironment()
    ctx := context.Background()
    
    req := &api.ChatRequest{
        Model: "llama3.1",
        Messages: []api.Message{
            {Role: "user", Content: "Olá"},
        },
    }
    
    err := client.Chat(ctx, req, func(resp api.ChatResponse) error {
        fmt.Print(resp.Message.Content)
        return nil
    })
    if err != nil { log.Fatal(err) }
}
```

### Modelfile (customização)
```
# Modelfile
FROM llama3.1
PARAMETER temperature 0.2
SYSTEM """
Você é um assistente em português.
"""
```

```bash
ollama create devassist -f Modelfile
ollama run devassist
```

### Compatibilidade OpenAI
Ollama expõe um endpoint compatível com OpenAI:
```
POST http://localhost:11434/v1/chat/completions
```

Permite reusar SDKs OpenAI apontando para Ollama.

## Quantização

Modelos são treinados em precisões altas (FP32, FP16, BF16). **Quantização** reduz precisão dos pesos para diminuir memória e acelerar inferência, com perda mínima de qualidade.

### Formatos comuns

| Formato | Bits/peso | Memória relativa | Qualidade | Notas |
|---------|-----------|------------------|-----------|-------|
| FP32 | 32 | 100% | máxima | raramente usado em inferência |
| FP16/BF16 | 16 | 50% | ~máxima | padrão em GPU |
| INT8 | 8 | 25% | quase máxima | quase grátis em qualidade |
| Q5/Q4 | 5/4 | ~15-20% | boa | ponto ideal para muitos casos |
| Q3/Q2 | 3/2 | ~10% | degrada | só se memória apertar |

### GGUF
Formato dominante em CPU/Metal. llama.cpp e Ollama usam GGUF. Suporta múltiplos níveis de quantização (Q4_K_M, Q5_K_M, Q8_0, etc.).

```
llama-3.1-8b-instruct.Q4_K_M.gguf  ~5GB
llama-3.1-8b-instruct.Q8_0.gguf    ~8GB
llama-3.1-8b-instruct.f16.gguf     ~16GB
```

### Quanto cabe na sua máquina

Aproximação:
- **8B Q4**: ~5 GB → roda em laptop com 16GB RAM
- **8B Q8**: ~8 GB → laptop bom
- **70B Q4**: ~40 GB → workstation com 64GB RAM ou GPU 48GB
- **70B Q8**: ~70 GB → servidor

Rode com folga (sistema operacional + cache + buffer de KV).

## Hardware

### CPU
Funciona, lento. Bom para experimentos. Tokens/s baixos em modelos grandes.

### Apple Silicon (M1/M2/M3/M4)
Surpreendentemente bom: memória unificada permite que GPU acesse RAM do sistema. Macs Pro com 64-128GB rodam 70B Q4 razoavelmente.

### NVIDIA GPU
Top: VRAM determina o que cabe. RTX 4090 (24GB) roda 8B FP16 ou 13-30B Q4. Servidores com A100/H100 rodam modelos grandes.

### AMD ROCm
Funciona via llama.cpp; ecossistema mais imaturo que CUDA.

## Inferência: parâmetros

Mesmos conceitos de `05-parametros-de-geracao.md` aplicam-se: temperature, top_p, max_tokens. Adicionalmente em local:

- **num_ctx**: tamanho do contexto. Cada modelo tem máximo. Aumentar consome mais RAM/VRAM.
- **num_gpu**: camadas a colocar em GPU (offloading parcial).
- **num_thread**: threads de CPU.
- **num_keep**: tokens preservados em truncamento.

```go
req := api.ChatRequest{
    Model: "llama3.1",
    Options: map[string]any{
        "temperature": 0.2,
        "num_ctx": 8192,
        "num_gpu": 99, // todas as camadas em GPU se couberem
    },
    Messages: ...,
}
```

## Tool use em modelos locais

Status (2025):
- **Llama 3.1+ (8B/70B)**: tool use razoável via templates específicos. Pode falhar em casos complexos.
- **Mistral / Mixtral**: tool use suportado.
- **Qwen 2.5**: bom suporte.
- **Modelos pequenos (<3B)**: tool use frágil.

Ollama suporta tool use em modelos compatíveis:
```go
req.Tools = []api.Tool{
    { Type: "function", Function: api.ToolFunction{...} },
}
```

Espere mais erros de schema e necessidade de retry comparado a Claude/GPT-4.

## Embeddings locais

Ollama também serve embeddings:
```bash
ollama pull nomic-embed-text
```

```go
req := &api.EmbeddingRequest{Model: "nomic-embed-text", Prompt: "texto"}
resp, _ := client.Embeddings(ctx, req)
// resp.Embedding
```

Modelos comuns: nomic-embed-text, mxbai-embed-large, bge-m3.

Vantagem: embeddings ilimitados gratuitos (depois do hardware).
Desvantagem: qualidade abaixo de OpenAI/Voyage em alguns benchmarks.

## RAG totalmente local

Stack possível:
- **Embedding**: Ollama (nomic-embed-text)
- **Vector DB**: pgvector self-hosted ou Qdrant local
- **LLM**: Ollama (Llama 3.1)
- **Tudo offline**

Ideal para dados sensíveis ou ambientes air-gapped.

## Outras runtimes

### llama.cpp
Implementação C++ original, base de muitos. CLI e biblioteca. Mais controle, mais complexidade.

### vLLM
Servidor de inferência de alto throughput em GPU. Para produção em escala. Suporta batching, paginated attention.

### TGI (Text Generation Inference) — HuggingFace
Servidor para modelos HF. Bem maduro.

### LM Studio
GUI para Mac/Win. Útil para experimentar interativamente.

### Llamafile
Modelo + runtime em um único executável. Portabilidade extrema.

## DevAssist com fallback local

Padrão em produção real:

```go
type LLMClient interface {
    Generate(ctx context.Context, msgs []Msg) (string, error)
}

type AnthropicClient struct{}
type OllamaClient struct{}

func (c *FallbackClient) Generate(ctx, msgs) (string, error) {
    if !c.OfflineMode {
        out, err := c.Anthropic.Generate(ctx, msgs)
        if err == nil { return out, nil }
        // log e cai para local
    }
    return c.Ollama.Generate(ctx, msgs)
}
```

Útil para:
- Privacidade opcional ("modo local")
- Resiliência (provedor caiu)
- Custo (queries triviais em local)

## Fine-tuning local

Tópico fora do escopo do plano (Python necessário). Pontos:

- **LoRA / QLoRA**: ajusta camadas pequenas adicionadas, treina em GPU comum
- **Frameworks**: Axolotl, Unsloth, TRL (HuggingFace)
- **Quando**: estilo/formato consistente, domínio especializado, dados proprietários
- **Quando NÃO**: para ensinar fatos novos (RAG é melhor) ou em datasets pequenos (<1000 exemplos)

## Avaliação e benchmarks

Não confie cegamente em benchmarks (MMLU, HumanEval, etc.). Avalie no **seu caso de uso**.

Crie golden set específico:
```
prompts/queries     → respostas esperadas
roda em N modelos
compara
```

Use métricas relevantes para você (faithfulness em RAG, accuracy em classificação, etc.).

## Custos comparativos

Cenário: 10M tokens/dia.

- **Claude 3.5 Sonnet** (~$3/1M input, $15/1M output): ~$50-100/dia
- **GPT-4o** (~$2.5/1M input): similar
- **Local (Llama 3.1 70B em GPU dedicada)**: $0/inferência, mas hardware (~$10k upfront ou cloud GPU $1-5/h)

Break-even depende do volume e do hardware. Para volumes baixos, cloud APIs ganham.

## Privacidade real

"Local" não é mágico. Cuidados:
- Quem tem acesso à máquina?
- Logs sensíveis em disco?
- Telemetria do runtime (Ollama tem opt-out)?
- Modelo não vaza dados em texto gerado (cuidado com fine-tuning em dados sensíveis)?

Para LGPD/compliance estrito, local pode simplificar — mas teste e documente.

## Snippet completo: cliente Ollama em Go

```go
package main

import (
    "context"
    "fmt"
    "github.com/ollama/ollama/api"
)

func main() {
    client, err := api.ClientFromEnvironment()
    if err != nil { panic(err) }
    ctx := context.Background()
    
    stream := false
    req := &api.ChatRequest{
        Model: "llama3.1",
        Stream: &stream,
        Messages: []api.Message{
            {Role: "system", Content: "Você é um assistente em português."},
            {Role: "user", Content: "Resuma a Revolução Francesa em 3 frases."},
        },
        Options: map[string]any{
            "temperature": 0.3,
            "num_ctx":     4096,
        },
    }
    
    err = client.Chat(ctx, req, func(resp api.ChatResponse) error {
        fmt.Print(resp.Message.Content)
        return nil
    })
    if err != nil { panic(err) }
}
```

## Armadilhas comuns

1. **Esperar qualidade de Claude em modelo 7B**: não vai acontecer.
2. **Quantização agressiva (Q2)**: degrada muito qualidade.
3. **Ignorar contexto pequeno**: muitos modelos open têm 8k-32k, não 200k.
4. **Tool use frágil**: lide com erros e fallback.
5. **Não monitorar uso de RAM/VRAM**: modelo + KV cache + sistema = OOM facilmente.
6. **Achar que "local" = grátis**: hardware, energia, manutenção.

## Conexões

- Pré-requisitos: `01-fundamentos-ia-ml-dl-llm.md`, `05-parametros-de-geracao.md`, `08-tool-use-function-calling.md`
- Próximo: `21-observabilidade-eval.md`
- Custos: `23-custos-e-latencia.md`
