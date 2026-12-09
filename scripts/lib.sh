#!/usr/bin/env bash
# Funções comuns das execuções headless. Use com `source`.

CLAUDE_BIN="${CLAUDE_BIN:-claude}"
MAX_BUDGET_USD="${MAX_BUDGET_USD:-1.00}"

erro() { echo "erro: $*" >&2; }

# executar_claude PROMPT SCHEMA SAIDA TOOLS
#
# Roda o Claude Code sem interação. O dado não confiável (diff, texto da issue) entra
# pelo stdin; o prompt e o schema vêm de arquivos versionados.
#   PROMPT  arquivo com as instruções
#   SCHEMA  arquivo com o JSON Schema da resposta
#   SAIDA   onde gravar o objeto estruturado validado
#   TOOLS   tools liberadas, separadas por vírgula ("" para nenhuma)
#
# Devolve 0 e grava SAIDA quando a resposta segue o schema; 1 em qualquer outro caso.
executar_claude() {
  local prompt="$1" schema="$2" saida="$3" tools="$4"
  local bruto="${saida%.json}.bruto.json"
  local -a args=(
    --output-format json
    --json-schema "$(cat "$schema")"
    --tools "$tools"
    --permission-mode dontAsk
    --max-budget-usd "$MAX_BUDGET_USD"
    --strict-mcp-config
    --no-session-persistence
  )
  if [ -n "$tools" ]; then
    # Libera sem prompt só o que foi declarado; todo o resto é negado por dontAsk.
    local -a permitidas
    IFS=',' read -r -a permitidas <<< "$tools"
    args+=(--allowedTools "${permitidas[@]}")
  fi

  if ! "$CLAUDE_BIN" -p "$(cat "$prompt")" "${args[@]}" > "$bruto"; then
    erro "o Claude Code saiu com erro."
    return 1
  fi

  if ! jq -e . "$bruto" > /dev/null 2>&1; then
    erro "a saída não é JSON."
    return 1
  fi
  if [ "$(jq -r '.is_error // false' "$bruto")" = "true" ]; then
    erro "a execução terminou com erro: $(jq -r '.result // .subtype // "sem detalhes"' "$bruto")"
    return 1
  fi
  if ! jq -e '.structured_output | type == "object"' "$bruto" > /dev/null; then
    erro "a resposta não trouxe a saída estruturada esperada."
    return 1
  fi

  jq '.structured_output' "$bruto" > "$saida"
  echo "custo: US\$ $(jq -r '.total_cost_usd // "n/d"' "$bruto"), turnos: $(jq -r '.num_turns // "n/d"' "$bruto")" >&2
}
