#!/usr/bin/env bash
# Triagem headless de issue: classifica tipo e prioridade e grava as labels a aplicar.
#
# Uso: scripts/triage.sh < issue.txt
#   A entrada padrão traz o título e o corpo da issue.
# Saídas em OUT_DIR (padrão: out):
#   triage.json   classificação estruturada
#   labels.txt    uma label por linha, sempre dentro da lista permitida
#   comment.md    comentário para a issue
#
# O modelo não recebe nenhuma tool e não escolhe nomes de labels: ele preenche campos com
# valores fechados, e este script converte esses valores em labels de uma lista fixa.
set -euo pipefail

OUT_DIR="${OUT_DIR:-out}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT/scripts/lib.sh"

mkdir -p "$OUT_DIR"

issue="$(cat)"
if [ -z "${issue//[[:space:]]/}" ]; then
  erro "issue vazia."
  exit 1
fi

printf '%s\n' "$issue" |
  executar_claude "$ROOT/prompts/triage.md" "$ROOT/schemas/triage.json" \
    "$OUT_DIR/triage.json" ""

# Segunda barreira: mesmo com schema, só valores conhecidos viram label.
jq -r '
  ({"bug": "bug", "melhoria": "melhoria", "duvida": "dúvida",
    "documentacao": "documentação", "invalida": "inválida"}[.tipo] // empty),
  ({"alta": "prioridade: alta", "media": "prioridade: média",
    "baixa": "prioridade: baixa"}[.prioridade] // empty),
  (if .falta_informacao == true then "aguardando informação" else empty end)
' "$OUT_DIR/triage.json" > "$OUT_DIR/labels.txt"

if [ ! -s "$OUT_DIR/labels.txt" ]; then
  erro "a classificação não gerou nenhuma label válida."
  exit 1
fi

jq -r '
  "**Triagem automática**\n",
  "- Tipo: \(.tipo)",
  "- Prioridade: \(.prioridade)",
  "- Resumo: \(.resumo)",
  if .falta_informacao and (.pergunta | length) > 0
  then "\nPara avançar, precisamos de mais um detalhe: \(.pergunta)"
  else empty end
' "$OUT_DIR/triage.json" > "$OUT_DIR/comment.md"

echo "Labels: $(paste -sd ',' "$OUT_DIR/labels.txt")"
