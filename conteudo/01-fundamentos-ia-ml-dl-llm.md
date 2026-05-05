# 01 — Fundamentos: IA, ML, DL, LLM

> **Fase**: Fase 1 — Fundamentos &nbsp;·&nbsp; **Leitura**: 20min &nbsp;·&nbsp; **Nível**: introdutório &nbsp;·&nbsp; **Pré-requisitos**: —
>
> **Você aprende**: Diferenças entre IA, ML, DL e LLM e como se relacionam

[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)


## Definição precisa

- **IA (Inteligência Artificial)**: campo amplo que estuda como fazer máquinas executarem tarefas que tipicamente requerem inteligência humana. Inclui sistemas baseados em regras, busca, planejamento e aprendizado.
- **ML (Machine Learning)**: subcampo da IA onde o sistema **aprende padrões a partir de dados** em vez de seguir regras explícitas.
- **DL (Deep Learning)**: subcampo do ML que usa **redes neurais profundas** (muitas camadas).
- **LLM (Large Language Model)**: modelo de DL especializado em linguagem natural, treinado em grandes quantidades de texto.

```
IA ⊃ ML ⊃ DL ⊃ LLMs
```

## Por que importa

Como dev sênior, você frequentemente vai precisar **comunicar com não-técnicos** ou tomar decisões arquiteturais. Confundir os termos leva a:
- Escolher solução errada (ex: usar LLM onde regex resolveria)
- Custo desnecessário (ex: chamar GPT-4 para classificação binária)
- Expectativas mal calibradas com stakeholders

## Como cada um funciona

### IA clássica (sistemas baseados em regras)
Você escreve as regras. Exemplo:
```go
func classificarEmail(texto string) string {
    if strings.Contains(texto, "promocao") || strings.Contains(texto, "ganhe") {
        return "spam"
    }
    return "normal"
}
```
Funciona bem para domínios estreitos com regras conhecidas. Falha quando o problema é difuso (linguagem natural, visão).

### Machine Learning clássico
Você fornece **exemplos rotulados**, o sistema **aprende uma função** que mapeia entrada → saída.

Exemplos de algoritmos:
- **Regressão linear/logística**: relações lineares simples
- **Árvores de decisão / Random Forest**: regras hierárquicas aprendidas
- **SVM**: separação por hiperplanos
- **Naive Bayes**: probabilidades condicionais

Pipeline típico:
```
Dados → Feature engineering → Treino → Modelo → Inferência
```

A "feature engineering" (criar variáveis úteis a partir dos dados brutos) era 80% do trabalho.

### Deep Learning
Redes neurais aprendem **as features automaticamente** a partir de dados brutos. Mais dados, mais camadas, mais parâmetros, melhor desempenho — até um limite.

Casos onde DL domina:
- **Visão computacional**: CNNs (Convolutional Neural Networks)
- **Áudio/voz**: redes recorrentes, transformers
- **Linguagem natural**: transformers (a base dos LLMs)

### LLMs
São redes neurais profundas (transformers) com **bilhões de parâmetros**, treinadas para prever a próxima "palavra" (token) dado um contexto.

Esse objetivo simples — **prever o próximo token** — quando aplicado em escala massiva, faz emergir capacidades como:
- Conversação coerente
- Tradução
- Sumarização
- Reasoning (limitado, mas real)
- Code generation

## Quando usar o quê (decisão prática)

| Problema | Ferramenta apropriada |
|----------|------------------------|
| "Preciso classificar logs como erro/aviso/info" | Regex ou ML clássico |
| "Quero detectar fraudes em transações" | ML clássico (Random Forest, XGBoost) |
| "Quero classificar imagens" | DL (CNN) ou LLM multimodal |
| "Quero responder perguntas sobre meus docs" | LLM + RAG |
| "Quero um chatbot que executa ações" | LLM + tools (agente) |
| "Quero gerar texto criativo" | LLM |

**Regra de ouro**: comece com a ferramenta mais simples que resolve o problema. LLM é caro, lento e não-determinístico — não use onde não precisa.

## Capacidades emergentes

LLMs grandes exibem comportamentos que **não foram explicitamente treinados**, como:
- Aritmética simples
- Tradução zero-shot
- In-context learning (aprender padrões só com exemplos no prompt)
- Chain-of-thought reasoning

Isso ocorre por escala. Modelos pequenos não fazem; modelos grandes fazem. A fronteira muda com cada geração.

## Limitações fundamentais dos LLMs

1. **Alucinações**: geram texto plausível mas factualmente errado. Não há "verdade" no modelo, só padrões estatísticos.
2. **Cutoff de treinamento**: conhecem só dados até a data de corte do treino.
3. **Sem estado persistente**: cada chamada é independente, exceto pelo que está no prompt.
4. **Janela de contexto limitada**: há um teto para quanto texto cabe (ver `04-tokens-embeddings-contexto.md`).
5. **Não-determinismo**: mesma entrada pode produzir saídas diferentes (ver `05-parametros-de-geracao.md`).
6. **Custo e latência**: chamadas são caras e lentas comparadas a APIs tradicionais.

## Modelos vs Provedores

- **Modelos**: GPT-4, Claude 3.5 Sonnet, Llama 3.1, Gemini 1.5 Pro, etc.
- **Provedores**: OpenAI, Anthropic, Google, Meta (open source), etc.

Você consome via API REST (Anthropic, OpenAI) ou roda localmente (Ollama, llama.cpp para modelos open source).

## Armadilhas comuns

1. **"LLM é IA"**: LLM é um tipo específico de DL. IA é muito maior.
2. **Tratar LLM como banco de dados**: ele não "sabe" coisas, ele prevê tokens. Para fatos, use RAG.
3. **Esperar reasoning matemático perfeito**: LLMs erram em conta básica regularmente. Use tools/calculadoras.
4. **Confundir "treinamento" com "uso"**: você quase nunca treinará um LLM. Você o consome via API.

## Conexões

- Próximo: `02-redes-neurais-essenciais.md` para entender o motor por trás
- Para parâmetros do modelo na hora de chamar: `05-parametros-de-geracao.md`
- Para como LLMs lidam com contexto: `04-tokens-embeddings-contexto.md`
