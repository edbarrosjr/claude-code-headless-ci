#!/usr/bin/env bash
# Revisão de código headless: roda o Claude Code sem interação sobre o diff de um PR
# e grava o resultado em Markdown.
#
# Uso: scripts/review.sh [base_ref]
# Variáveis:
#   CLAUDE_BIN      binário do Claude Code (padrão: claude)
#   OUT_DIR         pasta de saída (padrão: out)
#   MAX_BUDGET_USD  teto de gasto por execução (padrão: 1.00)
set -euo pipefail

BASE_REF="${1:-origin/main}"
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
OUT_DIR="${OUT_DIR:-out}"
MAX_BUDGET_USD="${MAX_BUDGET_USD:-1.00}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$OUT_DIR"

diff="$(git diff --no-color "$BASE_REF"...HEAD)"
if [ -z "$diff" ]; then
  echo "Sem mudanças em relação a $BASE_REF." | tee "$OUT_DIR/review.md"
  exit 0
fi

# O diff entra por stdin; o agente só pode ler o repositório (sem editar, sem shell).
printf '%s\n' "$diff" | "$CLAUDE_BIN" -p "$(cat "$ROOT/prompts/review.md")" \
  --output-format json \
  --permission-mode dontAsk \
  --allowedTools "Read" "Grep" "Glob" \
  --max-budget-usd "$MAX_BUDGET_USD" \
  > "$OUT_DIR/review.json"

if [ "$(jq -r '.is_error // false' "$OUT_DIR/review.json")" = "true" ]; then
  echo "A execução headless terminou com erro:" >&2
  jq -r '.result // "sem detalhes"' "$OUT_DIR/review.json" >&2
  exit 1
fi

jq -r '.result' "$OUT_DIR/review.json" > "$OUT_DIR/review.md"
echo "Revisão gravada em $OUT_DIR/review.md (custo: US\$ $(jq -r '.total_cost_usd // "n/d"' "$OUT_DIR/review.json"))"
