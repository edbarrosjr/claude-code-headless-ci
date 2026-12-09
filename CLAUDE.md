# Contexto do projeto

Este repositório demonstra automação headless com Claude Code em CI/CD.

- `scripts/` contém os scripts chamados pelos workflows. Bash com `set -euo pipefail`.
- `prompts/` contém os prompts versionados. Um arquivo por tarefa.
- `tests/` testa os scripts com `tests/fake-claude`, sem chamar a API.
- Toda execução headless declara as ferramentas permitidas e um teto de gasto.
- Documentação e mensagens em português.
