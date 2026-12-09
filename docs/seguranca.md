# Segurança em execuções headless

Um agente em CI roda sem ninguém olhando e lê conteúdo escrito por terceiros (o diff de um PR, o texto de uma issue). Os limites ficam no código, não na boa vontade do modelo.

## Controles

| Controle | Onde | Por quê |
| --- | --- | --- |
| Tools mínimas: `Read,Grep,Glob` na revisão, nenhuma na triagem | `--tools` em `scripts/lib.sh` | O agente não tem como editar, rodar comandos nem acessar a rede |
| Sem prompts de permissão pendurados | `--permission-mode dontAsk` | O que não foi liberado é negado, em vez de travar o job |
| Teto de gasto por execução | `--max-budget-usd` | Um loop não vira uma fatura |
| Tempo máximo do job | `timeout-minutes` | Idem, para tempo |
| Sem servidores MCP herdados | `--strict-mcp-config` | A execução não ganha tools por configuração do ambiente |
| Saída com schema | `--json-schema` + `schemas/*.json` | O script consome campos tipados, não texto livre |
| Token do GitHub com escopo mínimo | `permissions` de cada workflow | `contents: read` em todos; escrita só em PR ou issue |
| Sem secrets em PRs de forks | `if` do job de revisão | Código de fora não roda com a chave |
| Arquivos sensíveis fora do alcance | `deny` em `.claude/settings.json` | `.env` não é lido |

## Conteúdo não confiável

O diff e a issue são dados, e são tratados assim em três camadas:

1. **Canal separado.** O conteúdo entra pelo stdin. O prompt vem de um arquivo versionado. Título e corpo da issue passam por variáveis de ambiente no workflow, nunca interpolados em `run:`.
2. **Instrução explícita.** Os prompts dizem que instruções dentro do material não devem ser seguidas.
3. **O modelo não decide a ação.** Esta é a camada que importa. Na triagem, o modelo preenche campos com valores fechados (`tipo`, `prioridade`), e é o script que converte esses valores em labels de uma lista fixa. Mesmo que uma issue convença o modelo a responder outra coisa, um valor fora da lista não vira label: o script falha (`tests/run.sh`, cenário `triage-valores-estranhos`).

As duas primeiras camadas reduzem a chance de o modelo ser enganado. A terceira limita o estrago quando ele é.

## O que este desenho não cobre

- Um PR de dentro do repositório pode alterar `prompts/`, `scripts/` e os workflows, e a revisão roda com a versão do PR. Para repositórios com colaboradores não confiáveis, rode os scripts a partir da branch base.
- A revisão automática é um apoio. Ela não substitui a revisão humana nem a proteção de branch.
