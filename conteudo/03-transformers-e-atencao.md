# 03 — Transformers e Atenção

> **Fase**: Fase 1 — Fundamentos &nbsp;·&nbsp; **Leitura**: 30min &nbsp;·&nbsp; **Nível**: introdutório &nbsp;·&nbsp; **Pré-requisitos**: 02
>
> **Você aprende**: Como Transformers e atenção fazem GPT/Claude funcionar

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

**Transformer** é uma arquitetura de rede neural introduzida em 2017 ("Attention Is All You Need") que processa sequências usando o mecanismo de **atenção** em vez de recorrência. É a base de todos os LLMs modernos: GPT, Claude, Llama, Gemini.

**Atenção** é um mecanismo que, para cada posição da sequência, computa uma **soma ponderada** das outras posições, com pesos aprendidos dinamicamente.

## Por que importa

Entender transformers (mesmo que superficialmente) ajuda a entender:
- Por que **janela de contexto** importa e tem limite
- Por que prompts longos são caros (custo cresce com o quadrado do tamanho)
- Por que **prompt engineering** funciona
- Como técnicas como RAG e fine-tuning afetam o modelo

## A intuição da atenção

Imagine a frase: **"O gato sentou no tapete porque ele estava cansado"**.

Para entender "ele", o modelo precisa decidir a qual palavra anterior se refere. Atenção faz exatamente isso: para cada token, ela calcula **quanto cada outro token contribui** para sua representação.

Pesos aprendidos durante treinamento determinam:
- "ele" → dá peso alto para "gato"
- "tapete" → dá peso alto para "sentou"

Não há programação explícita disso. Emergiu do treinamento.

## Arquitetura em camadas

Um transformer é uma pilha de **blocos** idênticos. Cada bloco contém:

1. **Multi-Head Self-Attention**: o coração.
2. **Feedforward Network (MLP)**: processamento ponto-a-ponto.
3. **Layer Normalization**: estabiliza treinamento.
4. **Residual connections**: facilita o fluxo de gradiente.

```
entrada
  ↓
[ Self-Attention ]  ← cada token "olha" para os outros
  ↓
[ Feedforward    ]  ← processa cada token isoladamente
  ↓
... repete N vezes ...
  ↓
saída
```

## Self-Attention em detalhe

Cada token gera **3 vetores**:
- **Query (Q)**: "o que estou procurando?"
- **Key (K)**: "o que eu ofereço?"
- **Value (V)**: "qual é o meu conteúdo real?"

Para cada par (i, j), calcula-se:
```
score(i, j) = Qi · Kj
```
Esses scores passam por softmax (viram probabilidades) e ponderam os valores:
```
saida(i) = Σ_j softmax(score(i, j)) * Vj
```

**Em palavras**: cada token "pergunta" a todos os outros via Q, "responde" via K, e o conteúdo final vem do V de cada token, ponderado pela compatibilidade pergunta-resposta.

### Multi-Head
Em vez de uma única atenção, faz-se várias em paralelo (heads), cada uma podendo capturar relações diferentes (sintática, semântica, posicional). Os resultados são concatenados.

## Por que é caro

Self-attention computa a relação de cada token com cada outro: **complexidade O(n²)** onde n é o tamanho da sequência.

- Contexto de 1k tokens: 1M operações de atenção.
- Contexto de 100k tokens: 10B operações.

Por isso:
- Modelos têm **janela de contexto limitada**
- Prompts longos custam exponencialmente mais
- Técnicas como **Flash Attention**, **sliding window attention**, **sparse attention** existem para mitigar

## Posições (positional encoding)

Atenção pura não tem noção de ordem ("o gato comeu peixe" = "peixe comeu gato"). Por isso adiciona-se **codificação posicional** aos embeddings de entrada.

Variantes:
- **Sinusoidal** (paper original)
- **Learned** (GPT-2, GPT-3)
- **RoPE** (Rotary Position Embedding) — usado em Llama, GPT-4
- **ALiBi** — alternativa para extrapolação de contexto

## Decoder vs Encoder

A arquitetura original tinha encoder + decoder. LLMs modernos (GPT, Claude, Llama) são **decoder-only**:
- Processam a sequência de forma **autorregressiva**: token por token, da esquerda para a direita.
- Usam **causal mask**: cada token só pode atender a tokens **anteriores** (não pode "ver o futuro").

Modelos encoder-only (BERT) eram populares para classificação. Decoder-only ganhou pela flexibilidade generativa.

## O loop de geração

Como um LLM gera "Olá, como você está?":

```
Prompt: "Olá,"
  → forward pass → distribuição sobre vocabulário → amostra "como"

Prompt: "Olá, como"
  → forward pass → amostra "você"

Prompt: "Olá, como você"
  → forward pass → amostra "está"

... até gerar token de fim (EOS) ou atingir limite.
```

Isso é a **inferência autorregressiva**. Cada token gerado vira input para o próximo.

### KV cache

Recomputar atenção do zero a cada token seria desperdício. O **KV cache** guarda Keys e Values dos tokens já processados, e só computa o novo token contra eles. Reduz custo de geração de O(n²) para O(n) por token.

## Visualização ASCII

```
"O gato sentou"

Tokens:        [O]  [gato]  [sentou]
Embeddings:    v1   v2      v3

                Self-Attention layer:
                   ↓
                v1' = α11·v1                  (causal: só vê a si)
                v2' = α21·v1 + α22·v2         (vê "O" e "gato")
                v3' = α31·v1 + α32·v2 + α33·v3 (vê todos anteriores)

                ↓ feedforward
                ↓ próximo bloco
                ...
                ↓ camada final
                ↓ softmax
                distribuição sobre próximos tokens
```

## Anatomia em números

GPT-3 (175B parâmetros):
- 96 camadas
- 12288 dimensões de embedding
- 96 attention heads
- Janela de contexto: 2048 tokens (original)

Modelos modernos têm janelas muito maiores (Claude: 200k, Gemini: 1M+).

## Snippet ilustrativo (Python-pseudo)

Apenas para visualizar a operação de atenção:

```python
def attention(Q, K, V, mask):
    # Q, K, V: matrizes (n_tokens, dim)
    scores = Q @ K.T                # (n, n)
    scores /= sqrt(dim)             # estabilizacao
    scores = apply_mask(scores, mask)  # causal: zera futuro
    weights = softmax(scores, axis=-1) # normaliza
    return weights @ V              # (n, dim)
```

Em Go, você raramente implementa isso à mão — usa runtimes (ONNX, llama.cpp) ou APIs.

## Fine-tuning vs Prompting vs RAG

Três formas de "ensinar" um transformer:

| Técnica | O que faz | Quando usar |
|---------|-----------|-------------|
| **Prompting** | Dá instruções/exemplos no input | Tarefa cabe no contexto |
| **RAG** | Recupera dados externos, injeta no prompt | Conhecimento factual atualizado |
| **Fine-tuning** | Ajusta pesos do modelo com seus dados | Estilo, formato, domínio especializado |

Detalhado em docs posteriores.

## Armadilhas comuns

1. **Achar que LLM "lembra" entre chamadas**: cada chamada é independente. "Memória" = histórico no prompt.
2. **Confundir embedding de modelo com embedding de retrieval**: ver `04-tokens-embeddings-contexto.md`.
3. **Esperar que contexto enorme seja gratuito**: contexto longo é caro e degrada qualidade ("perdido no meio").
4. **Achar que atenção = explicabilidade**: pesos de atenção sugerem padrões, mas não explicam decisões de forma confiável.

## Conexões

- Anterior: `02-redes-neurais-essenciais.md`
- Próximo: `04-tokens-embeddings-contexto.md`
- Para parametrização na geração: `05-parametros-de-geracao.md`
