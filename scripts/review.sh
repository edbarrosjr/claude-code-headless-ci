#!/usr/bin/env bash
# Revisão de código headless: roda o Claude Code sobre o diff de um PR e grava a revisão
# como JSON estruturado (out/review.json) e como Markdown (out/review.md).
#
# Uso: scripts/review.sh [base_ref]
# Variáveis:
#   CLAUDE_BIN          binário do Claude Code (padrão: claude)
#   OUT_DIR             pasta de saída (padrão: out)
#   MAX_BUDGET_USD      teto de gasto da execução (padrão: 1.00)
#   FALHAR_SE_BLOQUEAR  se 1, sai com código 2 quando há problema bloqueante (padrão: 0)
#
# Códigos de saída: 0 revisão feita, 1 erro na execução, 2 revisão com bloqueio.
set -euo pipefail

BASE_REF="${1:-origin/main}"
OUT_DIR="${OUT_DIR:-out}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT/scripts/lib.sh"

mkdir -p "$OUT_DIR"

diff="$(git diff --no-color "$BASE_REF"...HEAD)"
if [ -z "$diff" ]; then
  echo "Sem mudanças em relação a $BASE_REF." | tee "$OUT_DIR/review.md"
  exit 0
fi

# O agente só lê: sem edição, sem shell, sem rede.
printf '%s\n' "$diff" |
  executar_claude "$ROOT/prompts/review.md" "$ROOT/schemas/review.json" \
    "$OUT_DIR/review.json" "Read,Grep,Glob"

jq -r '
  def icone: {"bloqueante": "🔴", "importante": "🟡", "menor": "🔵"}[.];
  "## Revisão automática\n",
  "**Veredito:** \(.veredito)\n",
  .resumo,
  "",
  if (.problemas | length) == 0 then "Nenhum problema encontrado."
  else
    "| | Local | Problema | Sugestão |",
    "| --- | --- | --- | --- |",
    (.problemas[] |
      "| \(.gravidade | icone) \(.gravidade) | `\(.arquivo):\(.linha)` | " +
      "\(.descricao | gsub("\\|"; "\\|") | gsub("\n"; " ")) | " +
      "\(.sugestao | gsub("\\|"; "\\|") | gsub("\n"; " ")) |")
  end
' "$OUT_DIR/review.json" > "$OUT_DIR/review.md"

bloqueantes="$(jq '[.problemas[] | select(.gravidade == "bloqueante")] | length' "$OUT_DIR/review.json")"
echo "Revisão gravada em $OUT_DIR/review.md ($bloqueantes problema(s) bloqueante(s))."

if [ "${FALHAR_SE_BLOQUEAR:-0}" = "1" ] && [ "$bloqueantes" -gt 0 ]; then
  exit 2
fi
