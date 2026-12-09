# claude-code-headless-ci

[![CI](https://github.com/edbarrosjr/claude-code-headless-ci/actions/workflows/ci.yml/badge.svg)](https://github.com/edbarrosjr/claude-code-headless-ci/actions/workflows/ci.yml)
[![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue.svg)](LICENSE)

Fluxos de **automação headless com Claude Code em CI/CD**: o agente roda no GitHub Actions sem interação humana (`claude -p`), com tools restritas, teto de gasto e saída estruturada validada por schema.

> Parte de um portfólio executável sobre construção de agentes com Claude. Este repositório mostra como colocar um agente em um pipeline de forma previsível e segura.

## Fluxos

| Fluxo | Gatilho | Tools do agente | O que faz |
| --- | --- | --- | --- |
| [Revisão de PR](.github/workflows/claude-review.yml) | `pull_request` | `Read`, `Grep`, `Glob` | Comenta a revisão no PR e reprova o check se houver problema bloqueante |
| [Triagem de issues](.github/workflows/issue-triage.yml) | `issues: opened` | nenhuma | Classifica tipo e prioridade, aplica labels e pergunta o que falta |

## Como funciona

```
evento (PR ou issue)
   │
   ▼
workflow ── conteúdo de terceiros ──► stdin
   │
   ▼
scripts/lib.sh
   claude -p "$(cat prompts/<tarefa>.md)"
     --output-format json
     --json-schema "$(cat schemas/<tarefa>.json)"
     --tools "Read,Grep,Glob"        # "" na triagem
     --permission-mode dontAsk
     --max-budget-usd 1.00
     --strict-mcp-config
   │
   ▼
.structured_output ──► jq ──► comentário, labels, código de saída
```

O modelo devolve dados em um formato fechado. Quem decide a ação (qual label aplicar, se o check falha) é o script.

### Exemplo de revisão

```markdown
## Revisão automática

**Veredito:** bloquear

Adiciona leitura de configuração.

| | Local | Problema | Sugestão |
| --- | --- | --- | --- |
| 🔴 bloqueante | `app.sh:12` | A chave da API fica no código. | Ler de variável de ambiente. |
| 🔵 menor | `app.sh:30` | Variável sem aspas. | Usar "$arquivo". |
```

## Como usar

1. Em *Settings → Secrets and variables → Actions*, crie o secret `ANTHROPIC_API_KEY`.
2. Abra um PR ou uma issue.

Sem o secret, os dois fluxos são pulados e o CI continua verde.

### Rodar localmente

```bash
npm install -g @anthropic-ai/claude-code
export ANTHROPIC_API_KEY=...

scripts/review.sh origin/main && cat out/review.md

printf 'Título: Erro ao rodar\n\nO script falha com diff vazio.\n' | scripts/triage.sh
cat out/labels.txt out/comment.md
```

| Variável | Padrão | Efeito |
| --- | --- | --- |
| `MAX_BUDGET_USD` | `1.00` | Teto de gasto da execução |
| `OUT_DIR` | `out` | Pasta de saída |
| `FALHAR_SE_BLOQUEAR` | `0` | Com `1`, `review.sh` sai com código 2 quando há problema bloqueante |
| `CLAUDE_BIN` | `claude` | Binário usado (os testes apontam para `tests/fake-claude`) |

## Segurança

O diff de um PR e o texto de uma issue são escritos por terceiros. O desenho assume que o modelo pode ser enganado e limita o que acontece nesse caso: sem tools de escrita ou shell, conteúdo isolado no stdin, saída com schema e ações decididas pelo script a partir de listas fixas. A tabela de controles e os limites do desenho estão em [docs/seguranca.md](docs/seguranca.md).

## Estrutura

```
scripts/
├── lib.sh          # única chamada ao Claude Code, com todos os limites
├── review.sh       # revisão de PR
└── triage.sh       # triagem de issue
prompts/            # instruções versionadas, uma por tarefa
schemas/            # JSON Schema da resposta de cada tarefa
tests/
├── run.sh          # 12 testes dos scripts, sem rede
├── fake-claude     # substituto do binário, registra argumentos e stdin
└── cenarios/       # respostas simuladas (sucesso, bloqueio, erro, valores inválidos)
.claude/settings.json
CLAUDE.md           # contexto do projeto para o agente
docs/seguranca.md
```

## Desenvolvimento

```bash
shellcheck -x scripts/*.sh tests/run.sh tests/fake-claude
tests/run.sh
```

Os testes trocam o binário por `tests/fake-claude`, que grava os argumentos e o stdin recebidos. Assim o CI confere, sem chave e sem custo, que cada execução declara schema, teto de gasto e só as tools previstas, e que falhas do agente não viram comentário nem label.

### Adicionar um fluxo

1. Escreva `prompts/<tarefa>.md` e `schemas/<tarefa>.json` (com `additionalProperties: false`).
2. Crie `scripts/<tarefa>.sh` chamando `executar_claude` com o mínimo de tools.
3. Acrescente cenários em `tests/cenarios/` e os testes em `tests/run.sh`, incluindo um caso de falha.
4. Crie o workflow com `permissions` mínimas e o guard do secret.

## Licença

[MIT](LICENSE)
