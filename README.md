# claude-code-headless-ci

[![CI](https://github.com/edbarrosjr/claude-code-headless-ci/actions/workflows/ci.yml/badge.svg)](https://github.com/edbarrosjr/claude-code-headless-ci/actions/workflows/ci.yml)
[![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue.svg)](LICENSE)

Fluxos de **automação headless com Claude Code em CI/CD**: o agente roda no GitHub Actions sem interação humana (`claude -p`), com ferramentas restritas, teto de gasto e saída estruturada.

> Parte de um portfólio executável sobre construção de agentes com Claude. Este repositório mostra como colocar um agente em um pipeline de forma previsível e segura.

## Status

🚧 **Em construção.** O primeiro fluxo (revisão automática de PR) está montado ponta a ponta e testado com um agente simulado.

## Fluxos

| Fluxo | Gatilho | Status |
| --- | --- | --- |
| Revisão de PR com comentário | `pull_request` | ✅ base pronta |
| Triagem e etiquetas de issues | `issues` | ⏳ |
| Correção automática de CI quebrado | `workflow_run` | ⏳ |
| Notas de release | `release` | ⏳ |

## Como funciona

```
PR aberto ──► GitHub Actions ──► scripts/review.sh
                                     │  git diff | claude -p prompts/review.md
                                     │  --output-format json --allowedTools Read Grep Glob
                                     ▼
                               out/review.md ──► comentário no PR
```

## Como usar

1. Em *Settings → Secrets and variables → Actions*, crie o secret `ANTHROPIC_API_KEY`.
2. Abra um PR. O workflow `Revisão headless` comenta o resultado.

Sem o secret, o job é pulado e o CI continua verde.

### Rodar localmente

```bash
npm install -g @anthropic-ai/claude-code
export ANTHROPIC_API_KEY=...
scripts/review.sh origin/main
cat out/review.md
```

## Estrutura

```
scripts/review.sh        # execução headless (claude -p) com limites
prompts/review.md        # prompt versionado
tests/                   # testes do script com um agente simulado
.claude/settings.json    # permissões do projeto
CLAUDE.md                # contexto do projeto para o agente
docs/seguranca.md        # controles aplicados
.github/workflows/
├── ci.yml               # shellcheck, actionlint e testes
└── claude-review.yml    # revisão headless em PRs
```

## Desenvolvimento

```bash
shellcheck scripts/*.sh tests/*.sh tests/fake-claude
tests/test_review.sh
```

## Roadmap

- [ ] Saída estruturada com `--json-schema` e comentários por linha
- [ ] Fluxo de triagem de issues
- [ ] Fluxo de correção automática de CI
- [ ] Uso de servidor MCP no pipeline (ex.: `mcp-server-brasilapi`)
- [ ] Métricas de custo e duração por execução

## Licença

[MIT](LICENSE)
