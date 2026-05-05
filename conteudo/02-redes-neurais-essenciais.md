# 02 — Redes Neurais Essenciais

> **Fase**: Fase 1 — Fundamentos &nbsp;·&nbsp; **Leitura**: 25min &nbsp;·&nbsp; **Nível**: introdutório &nbsp;·&nbsp; **Pré-requisitos**: 01
>
> **Você aprende**: O suficiente sobre redes neurais sem cair em matemática

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

Uma **rede neural** é uma função matemática composta por **camadas de operações lineares** (multiplicações de matrizes) intercaladas com **funções não-lineares** (ativações). Os parâmetros (pesos) são ajustados via **gradiente descendente** para minimizar uma função de **perda** (loss).

Em uma frase: **"funções flexíveis que aprendem a mapear entrada → saída a partir de exemplos"**.

## Por que importa

Você não vai treinar redes neurais no plano, mas precisa entender:
- Por que LLMs precisam de GPUs
- Por que "fine-tuning" é caro
- Por que modelos têm tamanho fixo (parâmetros)
- Por que respostas variam entre execuções

## Anatomia básica

### Neurônio (perceptron)
A unidade mínima:
```
saida = ativacao(w1*x1 + w2*x2 + ... + wn*xn + b)
```
- `xi`: entradas
- `wi`: pesos (parâmetros aprendidos)
- `b`: bias
- `ativacao`: função não-linear (ReLU, sigmoid, tanh, GELU)

### Camada
Conjunto de neurônios processando as mesmas entradas em paralelo. Matemática:
```
saida = ativacao(W * x + b)
```
onde `W` é uma matriz de pesos e `x` é o vetor de entrada.

### Rede profunda
Várias camadas em sequência:
```
x → camada1 → camada2 → ... → camadaN → saída
```

"Profunda" = muitas camadas. LLMs modernos têm **dezenas a centenas de camadas**.

## Treinamento (intuição)

1. **Forward pass**: passa entrada pela rede, calcula saída.
2. **Loss**: compara saída prevista com saída esperada (gabarito).
3. **Backward pass (backpropagation)**: calcula como cada peso contribuiu para o erro.
4. **Update**: ajusta cada peso na direção que reduz o erro (gradiente descendente).
5. Repete bilhões de vezes com bilhões de exemplos.

```
exemplo: ("2+2", "4")
  forward:  rede gera "5"
  loss:     |5 - 4| → ajusta pesos para próxima vez gerar mais perto de "4"
```

## Por que GPUs?

Operações de redes neurais são **multiplicações de matrizes massivas**, perfeitamente paralelizáveis. GPUs (e TPUs) têm milhares de cores que executam essas operações em paralelo.

Treinar GPT-4 demanda **milhares de GPUs por meses**. Inferência (uso) é mais barato, mas ainda exige hardware especializado para modelos grandes.

## Funções de ativação (visão rápida)

| Função | Fórmula | Uso |
|--------|---------|-----|
| ReLU | max(0, x) | Padrão em camadas internas |
| GELU | aprox. de x*Φ(x) | Padrão em transformers |
| Sigmoid | 1/(1+e^-x) | Saídas binárias |
| Softmax | normaliza vetor para somar 1 | Probabilidades sobre classes |

**Softmax** é importante para LLMs: a última camada produz scores para cada token possível; softmax os transforma em distribuição de probabilidades sobre o vocabulário.

## Tipos de rede (cultura geral)

- **Feedforward (MLP)**: dados fluem em uma direção. Base de tudo.
- **CNN (Convolutional)**: especializada em grids (imagens).
- **RNN (Recurrent)**: para sequências, com estado interno. Substituída por transformers em texto.
- **LSTM/GRU**: variantes de RNN com gates para lidar com longo prazo.
- **Transformer**: arquitetura dominante para texto e cada vez mais para outras modalidades. Ver `03-transformers-e-atencao.md`.

## Parâmetros

Cada peso é um número (geralmente float16 ou bfloat16). A contagem total de pesos é o **tamanho do modelo**.

| Modelo | Parâmetros |
|--------|------------|
| GPT-2 | 1.5B |
| Llama 3 8B | 8B |
| Llama 3 70B | 70B |
| GPT-4 (estimado) | ~1.7T (rumor) |
| Claude 3.5 Sonnet | não divulgado |

Em float16, 1B parâmetros ≈ 2GB de memória. Llama 70B em float16 = 140GB. Por isso quantização (`20-llms-locais.md`) importa.

## Como isso vira "linguagem"?

Detalhado no próximo doc, mas a intuição:
1. Texto é convertido em **tokens** (números).
2. Cada token vira um **vetor** (embedding).
3. A rede transforma esses vetores camada por camada.
4. A saída é uma distribuição de probabilidade sobre o próximo token.
5. Amostra-se um token, anexa-se ao input, repete.

Esse loop autorregressivo gera texto.

## Exemplo conceitual em pseudo-Go

Apenas para fixar a estrutura — não rode isso:

```go
type Camada struct {
    Pesos [][]float64 // matriz W
    Bias  []float64   // vetor b
}

func (c Camada) Forward(x []float64) []float64 {
    saida := make([]float64, len(c.Bias))
    for i := range saida {
        soma := c.Bias[i]
        for j, xj := range x {
            soma += c.Pesos[i][j] * xj
        }
        saida[i] = relu(soma)
    }
    return saida
}

func relu(x float64) float64 {
    if x > 0 { return x }
    return 0
}
```

LLMs reais fazem isso com matrizes muito maiores, em GPUs, com a arquitetura Transformer.

## Armadilhas comuns

1. **"A rede pensa"**: não. É uma função matemática que aprendeu correlações.
2. **"Mais parâmetros = sempre melhor"**: não linear. Há retornos decrescentes e modelos pequenos bem treinados batem grandes mal treinados.
3. **"Treinar é como programar"**: é mais como cultivar. Você define dados e arquitetura, mas o resultado emerge.

## Conexões

- Próximo: `03-transformers-e-atencao.md` para a arquitetura específica dos LLMs
- Para entender o que entra na rede: `04-tokens-embeddings-contexto.md`
