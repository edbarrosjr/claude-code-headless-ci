# Segurança em execuções headless

Um agente em CI roda sem ninguém olhando, então os limites ficam no código:

| Controle | Onde |
| --- | --- |
| Ferramentas mínimas (`Read`, `Grep`, `Glob`) | `--allowedTools` em `scripts/review.sh` |
| Sem prompts de permissão pendurados | `--permission-mode dontAsk` |
| Teto de gasto por execução | `--max-budget-usd` |
| Tempo máximo do job | `timeout-minutes` no workflow |
| Token do GitHub com escopo mínimo | bloco `permissions` do workflow |
| Sem secrets em PRs de forks | condição `if` do job |
| Arquivos sensíveis fora do alcance | `deny` em `.claude/settings.json` |

O conteúdo do PR é dado não confiável: o prompt pede só leitura e o agente não tem ferramenta de escrita nem shell.
