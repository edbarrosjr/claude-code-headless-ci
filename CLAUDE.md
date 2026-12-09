# Contexto do projeto

Este repositório demonstra automação headless com Claude Code em CI/CD.

- `scripts/` contém os scripts chamados pelos workflows. Bash com `set -euo pipefail`. A chamada ao Claude Code fica só em `scripts/lib.sh`.
- `prompts/` contém os prompts versionados e `schemas/` os JSON Schemas das respostas. Um par por tarefa.
- `tests/run.sh` testa os scripts com `tests/fake-claude` e os cenários em `tests/cenarios/`, sem chamar a API.
- Toda execução headless declara as tools permitidas, um teto de gasto e um schema de saída.
- Conteúdo de terceiros (diff, issue) entra pelo stdin, nunca por argumento.
- Documentação e mensagens em português.

Antes de concluir uma mudança: `shellcheck -x scripts/*.sh tests/run.sh tests/fake-claude && tests/run.sh`.
