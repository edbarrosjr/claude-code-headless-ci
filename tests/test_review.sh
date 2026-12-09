#!/usr/bin/env bash
# Testa scripts/review.sh com o fake-claude em um repositório git temporário.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export CLAUDE_BIN="$ROOT/tests/fake-claude"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fail() { echo "FALHOU: $1" >&2; exit 1; }

cd "$tmp"
git init -q -b main .
git config user.email "ci@example.com"
git config user.name "ci"
echo "a" > arquivo.txt
git add . && git commit -q -m "base"

# 1. Sem diff: sai com 0 e avisa.
OUT_DIR="$tmp/out1" "$ROOT/scripts/review.sh" main > /dev/null
grep -q "Sem mudanças" "$tmp/out1/review.md" || fail "deveria avisar que não há mudanças"

# 2. Com diff: grava a revisão em Markdown.
git checkout -q -b feature
echo "b" >> arquivo.txt
git commit -q -am "mudança"
OUT_DIR="$tmp/out2" "$ROOT/scripts/review.sh" main > /dev/null
grep -q "Revisão simulada" "$tmp/out2/review.md" || fail "deveria gravar a revisão"

# 3. Erro do agente: sai com código diferente de zero.
if FAKE_CLAUDE_FAIL=1 OUT_DIR="$tmp/out3" "$ROOT/scripts/review.sh" main > /dev/null 2>&1; then
  fail "deveria falhar quando o agente retorna erro"
fi

echo "ok: 3 testes passaram"
