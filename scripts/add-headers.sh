#!/bin/bash
# Script para inserir cabeçalhos didáticos nos docs de conteudo/
# Uso: bash scripts/add-headers.sh

set -e
cd "$(dirname "$0")/../conteudo"

# Formato: arquivo|fase|tempo|nivel|pre-req|aprende
declare -a docs=(
"01-fundamentos-ia-ml-dl-llm.md|Fase 1 — Fundamentos|20min|introdutório|—|Diferenças entre IA, ML, DL e LLM e como se relacionam"
"02-redes-neurais-essenciais.md|Fase 1 — Fundamentos|25min|introdutório|01|O suficiente sobre redes neurais sem cair em matemática"
"03-transformers-e-atencao.md|Fase 1 — Fundamentos|30min|introdutório|02|Como Transformers e atenção fazem GPT/Claude funcionar"
"04-tokens-embeddings-contexto.md|Fase 1 — Fundamentos|25min|aplicado|03|O que são tokens, embeddings e janela de contexto na prática"
"05-parametros-de-geracao.md|Fase 1 — Fundamentos|20min|aplicado|04|Temperature, top_p, top_k, penalties — quando ajustar cada um"
"06-vocabulario-agentic.md|Fase 1 — Fundamentos|25min|introdutório|04|Vocabulário agentic ativo: agente, tool, skill, MCP, subagent"
"07-prompt-engineering.md|Fase 2 — LLM básico|35min|aplicado|04, 05|Técnicas, padrões e anti-padrões de prompts"
"08-tool-use-function-calling.md|Fase 2 — LLM básico|35min|aplicado|07|Como o LLM chama funções e como você responde de volta"
"09-streaming-e-erros.md|Fase 2 — LLM básico|25min|aplicado|08|Streaming, retries, rate limits, observability básica"
"10-structured-output.md|Fase 2 — LLM básico|25min|aplicado|08|JSON mode, schemas, validação e quando vale a pena"
"11-embeddings-em-profundidade.md|Fase 3 — RAG|30min|aplicado|04|Como embeddings funcionam, similaridade, custo e provedores"
"12-rag-arquitetura.md|Fase 3 — RAG|35min|aplicado|11|Arquitetura completa de RAG: chunking, indexação, recuperação"
"13-vector-db-pgvector.md|Fase 3 — RAG|30min|aplicado|12|pgvector na prática, índices HNSW/IVFFlat, alternativas"
"14-rag-avancado.md|Fase 3 — RAG|35min|avançado|13|Hybrid search, re-ranking, query rewriting, self-RAG, avaliação"
"15-agentes-fundamentos.md|Fase 4 — Agentes|35min|aplicado|06, 08|O que é um agente e padrões (ReAct, Plan-Execute, Reflexion)"
"16-loop-de-agente.md|Fase 4 — Agentes|35min|aplicado|15|Anatomia do loop: estado, iterações, parada, erros"
"17-multi-agent-subagents.md|Fase 4 — Agentes|30min|avançado|16|Orchestrator-workers, subagents, quando vale e quando não"
"18-mcp-protocol.md|Fase 4 — Agentes|35min|aplicado|15|Model Context Protocol em detalhe, com cliente/servidor em Go"
"19-skills-anthropic.md|Fase 4 — Agentes|30min|aplicado|18|Skills: o que são, como funcionam, quando usar vs tools"
"20-llms-locais.md|Fase 5 — Produção|30min|aplicado|04|Ollama, quantização, trade-offs, integração via Go"
"21-observabilidade-eval.md|Fase 5 — Produção|35min|avançado|16|Tracing, métricas, eval datasets e regression"
"22-seguranca-guardrails.md|Fase 5 — Produção|30min|avançado|08, 15|Prompt injection, defesas em camadas, guardrails"
"23-custos-e-latencia.md|Fase 5 — Produção|30min|aplicado|04, 05, 09|Engenharia de custo e latência em LLMs e agentes"
"A1-glossario.md|Apêndice|consulta|referência|—|Lookup completo de termos com links para os docs"
"A2-cheatsheet-go.md|Apêndice|consulta|referência|—|Bibliotecas Go para IA: SDKs, snippets, padrões"
)

for entry in "${docs[@]}"; do
    IFS='|' read -r file fase tempo nivel prereq aprende <<< "$entry"
    if [ ! -f "$file" ]; then
        echo "skip: $file (não existe)"
        continue
    fi

    # Pega título (linha 1) e resto (linha 2+)
    title=$(head -n1 "$file")
    rest=$(tail -n +2 "$file")

    # Marcador para evitar dupla aplicação
    if echo "$rest" | head -n5 | grep -q "^> \*\*Fase\*\*"; then
        echo "skip: $file (já tem cabeçalho)"
        continue
    fi

    # Monta cabeçalho
    {
        echo "$title"
        echo
        echo "> **Fase**: $fase &nbsp;·&nbsp; **Leitura**: $tempo &nbsp;·&nbsp; **Nível**: $nivel &nbsp;·&nbsp; **Pré-requisitos**: $prereq"
        echo ">"
        echo "> **Você aprende**: $aprende"
        echo
        echo "[← Índice](./README.md) &nbsp;·&nbsp; [↑ README do repo](../README.md)"
        echo
        echo "$rest"
    } > "$file.tmp" && mv "$file.tmp" "$file"

    echo "ok: $file"
done

echo "Concluído."
