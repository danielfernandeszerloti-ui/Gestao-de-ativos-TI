# Banco de dados

## Visão geral

O sistema usa **Supabase** (PostgreSQL gerenciado). O projeto se chama `gestao-ativos-ti` e fica na região São Paulo (`sa-east-1`).

O app (web, PWA e Android) conecta direto ao Supabase:
- com a **chave pública** (`publishable`) que está em `www/config.js`;
- com a sessão do usuário logado.

A chave pública não dá acesso a nada sozinha. Todas as tabelas têm **RLS (Row Level Security)**, e só leem ou gravam os e-mails cadastrados em `membros`.

```
┌──────────────┐  HTTPS + login   ┌─────────────────────────────┐
│ Web / PWA    │ ───────────────▶ │ Supabase                    │
│ App Android  │ ◀── tempo real ─ │  Auth (e-mail e senha)      │
└──────────────┘                  │  Postgres + RLS             │
                                  │  Storage: bucket "fotos"    │
                                  └─────────────────────────────┘
```

## Tabelas

### `membros`: quem acessa o sistema

| Coluna | Tipo | Observação |
|---|---|---|
| `email` | text (PK) | E-mail de login |
| `papel` | text | `admin` · `editor` (TI) · `rh` · `aprovador` · `leitor` |

### `ativos`

| Coluna | Tipo | Observação |
|---|---|---|
| `id` | text (PK) | UUID. Os notebooks migrados usam `nb-lap066` |
| `tipo` | text | `notebook` · `desktop` · `celular` · `tablet` · `impressora` · `coletor` · `monitor` · `periferico` |
| `dispositivo` | text | Código (`LAP066`). Único por tipo, sem diferenciar maiúsculas |
| `status` | text | `Em uso` · `Disponível` · `Reservado` · `Manutenção` · `Descartado` |
| `usuario` | text | Login do colaborador (liga com `usuarios.login`) |
| `setor`, `unidade`, `fabricante`, `modelo`, `serie`, `obs` | text | |
| `foto` | text | `sb:<arquivo>.jpg`, no bucket `fotos` |
| `specs` | jsonb | Campos da categoria: `{"ram":"16GB","processador":"I7",…}` |
| `criado_em`, `atualizado_em` | timestamptz | `atualizado_em` é mantido por trigger |

### `ativos_historico`: preenchida automaticamente

Um trigger registra uma linha em três situações:
- no cadastro do ativo;
- quando muda o `usuario`, o `status`, o `setor` ou a `unidade`;
- na entrega de um onboarding (`campo = entrega`) e a cada termo (`campo = termo`).

| Coluna | Observação |
|---|---|
| `ativo_id`, `dispositivo` | Qual equipamento |
| `campo` | `cadastro` · `usuario` · `status` · `setor` |
| `de`, `para` | Valor anterior e novo |
| `por` | E-mail de quem alterou |
| `em` | Data e hora |

A ficha do equipamento mostra esse histórico.

### `usuarios`

| Coluna | Tipo |
|---|---|
| `id` | text (PK) |
| `login` | text, único sem diferenciar maiúsculas |
| `nome`, `setor`, `email` | text |

### `inventario`

Uma linha (`id = 'atual'`) guarda a conferência em andamento.

| Coluna | Tipo | Observação |
|---|---|---|
| `inicio` | timestamptz | Quando a conferência começou |
| `encontrados` | jsonb | `{ <id do ativo>: <data ISO> }` |
| `extras` | jsonb | `[{ code, em }]`: códigos lidos que não existem no cadastro |

O botão **Novo inventário** sobrescreve essa linha. Exporte o resultado antes.

### `termos`: termos de responsabilidade

| Coluna | Observação |
|---|---|
| `token` | 64 caracteres aleatórios. Identifica o link de assinatura |
| `ativo_id`, `tipo`, `dispositivo`, `marca`, `modelo`, `serie` | Cópia dos dados do equipamento no momento da entrega |
| `condicao` | `novo` · `usado_bom` · `usado_ressalvas` |
| `usuario_login`, `colaborador_nome`, `colaborador_email`, `cargo`, `telefone` | Colaborador (confirmados por ele na assinatura) |
| `entregue_por_nome`, `entregue_por_email` | Usuário da TI que gerou o termo. O e-mail vem do login e não pode ser forjado |
| `status` | `pendente` · `assinado` · `devolvido` · `cancelado` |
| `expira_em` | Validade do link (30 dias, renovável) |
| `assinado_em`, `assinatura` (PNG), `ip`, `user_agent`, `hash` | Evidências da assinatura |
| `devolvido_em`, `devolvido_por`, `devolucao_obs` | Devolução |
| `origem` | `digital` (assinado pelo link) ou `papel` (termo físico digitalizado, já nasce `assinado`) |
| `arquivo`, `arquivo_nome`, `arquivo_hash` | Termo em papel: caminho no bucket privado `termos`, nome original e SHA-256 do arquivo |

**Proteções (trigger `termos_proteger`)**
- Todo termo nasce `pendente`.
- A equipe não consegue marcar um termo como assinado. Só a função `assinar_termo` faz isso.
- Depois de assinado, o conteúdo fica congelado: a única mudança possível é registrar a devolução.

**Funções públicas** (executáveis sem login, mas só com o token):
- `termo_publico(token)`: devolve os dados do termo.
- `assinar_termo(...)`: grava a assinatura, o IP (cabeçalho `x-forwarded-for`) e o hash.

**Código de verificação**
- É o SHA-256 dos campos do termo, dos dados informados, do instante da assinatura e do SHA-256 da imagem.
- O app recalcula esse código ao exportar o PDF e indica se ele confere.

### Onboarding

| Tabela | O que guarda |
|---|---|
| `onboardings` | A solicitação: dados do colaborador, pedidos (`equipamentos`, `softwares`, `rede` + campos "outros"), `status`, solicitante, responsável da TI, datas de entrega, conclusão e cancelamento. `origem_ref` evita importar a mesma resposta do formulário duas vezes |
| `onboarding_privado` | CPF (LGPD). Só RH e administradores leem ou gravam |
| `onboarding_checklist` | Itens do checklist da solicitação, com quem marcou e quando. Itens com `chave` são marcados pelo sistema |
| `onboarding_ativos` | Ativos vinculados. `removido = true` desfaz o vínculo sem apagar o registro |
| `onboarding_eventos` | Histórico imutável: só as funções do banco inserem |
| `onboarding_compras` | Compras de equipamento. `origem = onboarding` (ligada a uma solicitação), `reposicao` (estoque, sem `onboarding_id`; o RH não vê), `avulsa` (material ou item pedido pela TI, categoria opcional; enviada pelo app com `origem = 'avulsa'`) ou `infra` (infraestrutura; `finalidade` = `novo`, `substituicao`, `renovacao` ou `manutencao`, `ativo_ref` = equipamento substituído/renovado/em manutenção, `campo_renovacao` = `garantia_ate`, `licenca_ate` ou `suporte`). Compras de infra com `ativo_ref` também entram no histórico desse equipamento. Campos: item, quantidade, link, fornecedor, valor, `status` (`solicitada` → `enviada` → `aprovada` → `comprada` → `recebida`, ou `reprovada`/`cancelada`), pedido, previsão e os ativos cadastrados no recebimento |
| `estoque_minimos` | Mínimo e ideal por categoria (`chave` = `notebook`, `periferico:Mouse`…). Leitura: membros com acesso ao inventário e aprovadores; gravação: TI e admin |
| `ga_config` | Configurações gerais (`compras_email`). Leitura para membros, gravação só `admin` |
| `onboarding_opcoes` | Opções do formulário. Para equipamentos, há também a categoria do inventário e o subtipo |
| `onboarding_checklist_modelo` | Modelo do checklist. `condicao` lista trechos separados por `\|` que precisam aparecer no pedido |

Status: `solicitado` → `em_analise` → `aguardando_equipamentos` → `em_preparacao` → `aguardando_entrega` → `entregue` → `concluido`. A solicitação pode ir para `cancelado` a partir de qualquer etapa.

**Regras garantidas pelo banco (gatilhos):**
- Toda solicitação nasce `solicitado`.
- O RH não muda o status; ele só pode cancelar enquanto a solicitação está `solicitado`.
- O RH não edita depois da entrega.
- `entregue` só via `onboarding_entregar()`. Só administradores reabrem uma solicitação entregue ou concluída.
- Vincular um ativo exige status `Disponível` e o deixa `Reservado`. Desvincular ou cancelar a solicitação o devolve para `Disponível`.
- `onboarding_entregar(p_id, p_login)`: numa única transação, ela:
  - passa os ativos para `Em uso` com o login, o setor e a unidade;
  - grava o histórico de cada ativo;
  - cria ou atualiza o usuário;
  - muda o status da solicitação.
- Ao assinar um termo ligado ao onboarding (`termos.onboarding_id`), o sistema marca o checklist. Se a solicitação estiver `entregue` e sem pendências, ela é concluída.
- Compras: só `aprovador` e `admin` aprovam ou reprovam; reprovar exige motivo (`decisao_obs`); `comprada` só a partir de `aprovada`; mudar item, quantidade, valor, link ou fornecedor de uma compra aprovada volta para `solicitada`. O aprovador não altera os dados do pedido.
- `onboarding_compra_receber(p_id, p_tipo, p_ativos)` (exige compra aprovada) cadastra os ativos que chegaram como `Disponível`, reserva-os para o onboarding (se ainda aberto) e marca a compra como `recebida`, numa única transação. A compra só vira `recebida` por essa função ou pela seguinte. Não aceita renovação nem manutenção. Com `p_tipo = 'nenhum'` (compras de chamado ou avulsas) só marca como recebida, sem cadastrar ativos.
- `onboarding_compra_concluir(p_id, p_data, p_obs)` (TI, compra de infra aprovada de renovação ou manutenção): renovação de garantia/licença grava a nova validade na ficha (`specs`); as duas registram uma manutenção com o custo da compra e marcam a compra como concluída (`recebida`).
- Nada é excluído: não há política de DELETE nas tabelas do módulo. `onboarding_excluir(p_id, p_motivo)` e `onboarding_compra_excluir(p_id, p_motivo)` (só `admin`) só preenchem `excluido_em`/`excluido_por`; o RLS esconde esses registros de todas as telas.

`termos.itens` (jsonb) guarda a lista de equipamentos de um termo com vários itens. A lista entra no código de verificação SHA-256.

### Infraestrutura

Os equipamentos de infraestrutura ficam em `ativos` (`tipo` = `switch`, `servidor`, `roteador`, `firewall`, `access_point`, `nobreak`). A ficha técnica fica em `specs`, por exemplo `hostname`, `ip`, `rack`, `u_inicio`, `u_altura`, `garantia_ate`, `data_aquisicao`, `vida_util` e `substituicao`.

| Tabela | O que guarda |
|---|---|
| `infra_racks` | Racks: nome, local e altura em U |
| `infra_conexoes` | Conexões entre `origem_id` e `destino_id` (ou `destino_desc` livre), com portas, tipo, VLAN e velocidade |
| `infra_vms` | Máquinas virtuais de um servidor (`host_id`) |
| `infra_sistemas` / `infra_sistema_itens` | Sistemas (criticidade, responsável) e do que dependem (ativo ou VM) |
| `ativos_manutencoes` | Manutenções de qualquer ativo: tipo, descrição, responsável, custo, chamado e próxima data. Cada registro também vai para `ativos_historico` (`campo = manutencao`) |

Nessas tabelas nada é apagado: `removido = true`. Leitura para quem acessa o inventário; gravação para TI e admin.

### Inventário do domínio

- `ativos_dominio`: um registro por computador do AD (`computador`, em maiúsculas), com a última leitura completa em `dados` (as colunas do inventário em lote), `status` (Online, Offline, Parcial, Erro), `serie`, `usuario_logado`, `ativo_id` e `vinculo` (`serie`, `nome`, `patrimonio` ou `manual`), `ignorado`, `primeiro_visto`, `coletado_em` e `online_em`. Leitura para quem acessa o inventário; escrita só pelas funções abaixo.
- `dominio_coletas`: resumo de cada envio do coletor (origem, total, online, offline, ligados, atualizados, novos).
- `dominio_receber(p_chave, p_maquinas, p_origem)`: chamada pelo coletor (papel `anon`). Confere o SHA-256 da chave com `ga_config.dominio_chave_hash`, grava cada computador, procura o ativo (`dom_procurar`) e aplica a leitura no cadastro (`dom_aplicar`): fabricante, modelo, série, processador, geração, RAM, armazenamento, Windows e hostname. Cada mudança entra em `ativos_historico` com `campo = 'inventario'`.
- `dominio_gerar_chave()` (admin): gera uma chave nova, guarda só o hash e devolve a chave uma vez.
- `dominio_vincular(p_computador, p_ativo)` (TI): liga ou desliga (`p_ativo = null`) um computador de um ativo e aplica a leitura na hora. `dominio_ignorar(p_computador, p_ignorar)` (TI).
- Normalização: `dom_fabricante` (LENOVO → Lenovo, Dell Inc. → Dell…), `dom_cpu` (sem "(R)", "(TM)", "CPU @ …"), `dom_geracao` (i5-1135G7 → 11ª geração), `dom_serie_valida` (descarta "To be filled by O.E.M." e afins).

### Inventário de IAs

| Tabela | O que guarda |
|---|---|
| `ia_ferramentas` | Ferramentas de IA: status na empresa, dados permitidos, treino com os dados, plano, licenças, custo e renovação |
| `ia_usos` | Quem usa cada ferramenta (setor e/ou login), finalidade, dados usados, conta e frequência. Excluir a ferramenta exclui os usos |
| `ia_levantamentos` | Setores marcados como levantados (inclusive os que não usam IA) |

Leitura para `admin`, `editor` e `leitor`; alteração para `admin` e `editor`. `atualizado_por` e `atualizado_em` são gravados pelo banco.

| Tabela | O que guarda |
|---|---|
| `ia_termo_versoes` | Versões do Termo de Ciência de IA (texto, código, versão da política, link da política). Uma vigente por vez; o texto fica congelado depois do primeiro aceite. Só `admin` altera |
| `ia_aceites` | Um link por colaborador e versão: token, situação (pendente, aceito, cancelado), nome, data, IP, aparelho e código de verificação do aceite |

O aceite só é gravado pela função `ia_aceitar_termo` (chamada pela página pública `ciencia-ia.html` com o token); a leitura pública é pela `ia_termo_publico`. O código de verificação é o SHA-256 de id, login, nome cadastrado, setor, nome no aceite, código, versão, hash do texto, código e versão da política e o momento do aceite (UTC, microssegundos), separados por `|`.

## Regras de acesso (RLS)

| Tabela | Ler | Gravar |
|---|---|---|
| `ativos`, `usuarios`, `inventario` | membros, exceto `rh` | `admin` e `editor` |
| `ativos_historico` | qualquer membro | só o trigger |
| `membros` | qualquer membro | só `admin` |
| `termos` | qualquer membro (anônimo: só via token) | `admin` e `editor` geram, cancelam e registram devolução. Só `admin` exclui (fica no histórico). A assinatura só pelo link |
| `onboardings` e checklist, ativos e histórico do onboarding | membros, inclusive `rh` | solicitação: `rh`, `editor` e `admin` (com as regras acima); checklist e ativos: `editor` e `admin`; histórico: só funções do banco |
| `onboarding_privado` (CPF) | `rh` e `admin` | `rh` e `admin` |
| Storage `fotos` | público (link da imagem) | `admin` e `editor` |

As funções `papel_atual()`, `pode_ler()` e `pode_editar()` leem o e-mail do token de login (`auth.jwt()`).

## Tempo real

As tabelas `ativos`, `usuarios`, `inventario`, `termos`, `onboardings`, `onboarding_checklist`, `onboarding_ativos` e `onboarding_eventos` estão na publicação `supabase_realtime`. Quando alguém salva, as outras telas abertas recarregam os dados em cerca de 0,3 s.

## Backup

- **Supabase:** o plano gratuito não tem backup automático recuperável pelo painel. Faça exportações periódicas.
- **Pelo app:** use **Exportar Excel** em cada categoria.
- **Pelo Supabase:** use *Table Editor → Export to CSV* ou `supabase db dump` (CLI).

## Migrações

A estrutura completa está em `supabase/migrations/`. Para recriar o banco em outro projeto, rode o SQL no *SQL Editor* e cadastre um administrador em `membros`.
