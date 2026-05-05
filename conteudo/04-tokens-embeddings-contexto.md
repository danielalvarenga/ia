# 04 — Tokens, Embeddings e Janela de Contexto

> **Fase**: Fase 1 — Fundamentos &nbsp;·&nbsp; **Leitura**: 25min &nbsp;·&nbsp; **Nível**: aplicado &nbsp;·&nbsp; **Pré-requisitos**: 03
>
> **Você aprende**: O que são tokens, embeddings e janela de contexto na prática

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

- **Token**: unidade mínima processada por um LLM. Pode ser uma palavra, sub-palavra, caractere ou símbolo. Um texto vira uma sequência de tokens via **tokenizer**.
- **Embedding**: representação vetorial densa (vetor de números reais) de um token, palavra ou trecho de texto. Captura significado em um espaço numérico.
- **Janela de contexto** (context window): tamanho máximo, em tokens, que cabe na entrada de uma chamada ao modelo.

## Por que importa

Estes três conceitos governam:
- **Custo** das chamadas (preço por token)
- **Latência** (mais tokens = mais lento)
- **Qualidade** (informação que não cabe é "esquecida")
- **Design de RAG** e prompt engineering

## Tokens em detalhe

### Como o texto vira tokens

Tokenizers modernos usam **Byte-Pair Encoding (BPE)** ou variantes (WordPiece, SentencePiece). A ideia: dividir texto em pedaços frequentes do treinamento.

Exemplos com tokenizer da OpenAI (cl100k):

```
"Olá, mundo!" → ["Ol", "á", ",", " mundo", "!"] = 5 tokens
"Hello, world!" → ["Hello", ",", " world", "!"] = 4 tokens
"unbelievable" → ["un", "believ", "able"] = 3 tokens
"function calling" → ["function", " calling"] = 2 tokens
```

Observações:
- **Espaços contam** (geralmente prefixados ao próximo token)
- **Inglês é mais "denso"** que outras línguas (~1 token por palavra). Português usa mais tokens por palavra.
- **Caracteres especiais e emojis** podem virar múltiplos tokens.

### Regra de bolso
- **Inglês**: 1 token ≈ 0.75 palavras ≈ 4 caracteres
- **Português**: 1 token ≈ 0.5-0.6 palavras (mais tokens para a mesma frase)
- **Código**: muito variável, geralmente mais tokens que prosa

### Por que importa contar tokens
- Custo é cobrado **por token** (input e output, geralmente com preços diferentes)
- Limites de contexto são em tokens, não caracteres
- Truncar pelo meio de um token = erro

### Snippet ilustrativo (contagem em Go)

```go
// Usando github.com/pkoukk/tiktoken-go
import "github.com/pkoukk/tiktoken-go"

func contarTokens(texto, modelo string) (int, error) {
    enc, err := tiktoken.EncodingForModel(modelo)
    if err != nil {
        return 0, err
    }
    return len(enc.Encode(texto, nil, nil)), nil
}
```

Para Claude, há `tiktoken` aproximado ou contar via API (Anthropic expõe contagem de tokens).

## Embeddings

### Dois sentidos do termo

1. **Embeddings internos do modelo**: cada token vira um vetor (e.g., 12288 dim em GPT-3). Esses são os vetores que entram nas camadas de atenção. Você não acessa diretamente.

2. **Embeddings de texto** (o que você usará): vetores que representam **trechos de texto** (frases, parágrafos, documentos), gerados por modelos especializados (e.g., `text-embedding-3-small`). São esses que você usa para **busca semântica** e **RAG**.

Este documento foca em (2) — uso prático.

### Propriedades

- **Densidade**: vetor de N números reais (e.g., 1536 dim).
- **Distância semântica**: textos com significado similar têm embeddings próximos.
- **Determinístico**: mesma entrada → mesmo embedding (com mesmo modelo e versão).

### Espaço vetorial

```
"cachorro"   → vetor próximo de "cão", "filhote"
"banco"      → ambíguo: próximo de "instituição financeira" OU "assento"
"banco do Brasil" → próximo de "instituição financeira" claramente
```

Embeddings capturam semântica contextual quando o trecho é grande o suficiente.

### Similaridade

Dois embeddings podem ser comparados via:

- **Cosseno** (mais comum): mede o ângulo. Range [-1, 1], maior = mais similar.
  ```
  cos(A, B) = (A · B) / (||A|| * ||B||)
  ```
- **Distância euclidiana**: distância no espaço.
- **Dot product**: produto escalar (equivale a cosseno se vetores normalizados).

Snippet em Go:
```go
func cosineSimilarity(a, b []float32) float32 {
    var dot, normA, normB float32
    for i := range a {
        dot += a[i] * b[i]
        normA += a[i] * a[i]
        normB += b[i] * b[i]
    }
    return dot / (sqrt(normA) * sqrt(normB))
}
```

### Tamanhos comuns

| Modelo | Dim | Custo aprox. (USD por 1M tokens) |
|--------|-----|----------------------------------|
| OpenAI text-embedding-3-small | 1536 | ~0.02 |
| OpenAI text-embedding-3-large | 3072 | ~0.13 |
| Voyage voyage-3 | 1024 | ~0.06 |
| Cohere embed-multilingual-v3 | 1024 | ~0.10 |

### Quando usar embeddings
- **Busca semântica** (RAG)
- **Clustering** de documentos
- **Detecção de duplicatas** semânticas
- **Classificação** simples (kNN sobre embeddings)
- **Recomendação**

## Janela de contexto

### O que é
Limite máximo, em tokens, que o modelo aceita por chamada (input + output em alguns; só input em outros).

### Tamanhos atuais (2025)

| Modelo | Janela |
|--------|--------|
| GPT-4 Turbo | 128k |
| GPT-4o | 128k |
| Claude 3.5 Sonnet | 200k |
| Claude 3 Opus | 200k |
| Gemini 1.5 Pro | 1M (2M em beta) |
| Llama 3.1 | 128k |

### Custos crescem com contexto

Lembre da complexidade O(n²) da atenção: dobrar o contexto **mais que dobra** custo computacional. Provedores cobram por token de input e de output, com preços diferentes.

### "Lost in the middle"

Modelos com contexto longo apresentam **degradação de qualidade no meio**. Eles lembram bem do início e do fim, mas pioram no meio. Ver papers como Liu et al. (2023).

Implicação prática:
- Coloque instruções importantes **no início ou no fim**
- Em RAG, ordene resultados de forma que os mais relevantes estejam nas pontas
- Não confie cegamente em contexto enorme; teste

### Quando não usar contexto longo

Para a maioria dos casos, **RAG é melhor que jogar tudo no contexto**:
- Mais barato (só envia trechos relevantes)
- Mais rápido
- Frequentemente mais preciso (modelo foca no relevante)

## Tokens de saída e parada

LLMs geram até:
- Atingir limite de tokens (`max_tokens`)
- Gerar token especial de parada (EOS, end of sequence)
- Atingir uma sequência de parada definida pelo usuário (`stop_sequences`)

```go
// Exemplo: parar quando gerar "FIM"
params := AnthropicParams{
    MaxTokens: 1024,
    StopSequences: []string{"FIM"},
}
```

## Mensagens vs tokens

APIs como Anthropic e OpenAI estruturam input em **mensagens** (system, user, assistant). Cada mensagem é tokenizada e contribui para o limite total.

Exemplo:
```json
{
  "system": "Você é um assistente útil.",
  "messages": [
    {"role": "user", "content": "Olá"},
    {"role": "assistant", "content": "Oi! Como posso ajudar?"},
    {"role": "user", "content": "Me explique embeddings."}
  ]
}
```

Tudo isso é serializado em tokens, geralmente com tokens especiais separando turnos.

## Armadilhas comuns

1. **Truncar texto sem contar tokens**: `len(s) / 4` é só estimativa. Use tokenizer real para limites apertados.
2. **Misturar embeddings de modelos diferentes**: vetores de modelos diferentes vivem em espaços incompatíveis. Sempre indexe e consulte com o **mesmo modelo**.
3. **Esquecer de versionar embeddings**: se o provedor atualizar o modelo, embeddings antigos podem ficar incompatíveis.
4. **Indexar texto bruto longo demais**: chunkificar é necessário. Ver `12-rag-arquitetura.md`.
5. **Confiar em contexto longo como solução universal**: degrada e custa caro. RAG geralmente é melhor.

## Conexões

- Anterior: `03-transformers-e-atencao.md`
- Próximo: `05-parametros-de-geracao.md`
- Aplicação prática: `11-embeddings-em-profundidade.md`, `12-rag-arquitetura.md`
