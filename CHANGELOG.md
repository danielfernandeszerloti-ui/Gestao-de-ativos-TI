# Changelog

## [2.16.0] — 2026-12-16
### Adicionado
- **Termo de Ciência e Responsabilidade pelo Uso de IA** (TER-TI-IA-001, vinculado à política POL-TI-IA-001), na aba **Termo de ciência** da tela IAs.
  - Aceite eletrônico pelo colaborador por link pessoal (válido por 30 dias), como os termos de empréstimo: nova página `ciencia-ia.html`, com o texto completo, a identificação e o aceite com nome completo.
  - Registro de nome, data e hora, IP, aparelho, versão do termo e da política, e código de verificação (SHA-256) calculado pelo banco.
  - Situação de cada colaborador (aceito, aguardando, não enviado, link expirado, aceitou versão anterior), com filtros, busca e progresso.
  - Links individuais (copiar, QR Code, WhatsApp, e-mail) e em lote; exportação para Excel com os links.
  - Comprovante em PDF com o termo completo e o registro do aceite, com verificação de integridade.
  - Versões: o texto aceito fica congelado; uma versão nova cancela os links pendentes e pede novo aceite. Link da política configurável.

## [2.15.0] — 2026-12-15
### Adicionado
- **Inventário de IAs** (Ferramentas → IAs): cadastro das ferramentas de IA usadas na empresa e de quem usa cada uma.
  - **Ferramentas**: fornecedor, categoria, status na empresa (aprovada, em avaliação, uso restrito, proibida), até que tipo de dado pode ser usado, se o fornecedor usa os dados para treinar, plano, licenças, custo mensal e renovação. Botão para começar com as ferramentas mais comuns (ChatGPT, Gemini, Copilot, Claude…), todas “em avaliação”.
  - **Usos**: por setor ou colaborador, com finalidade, dados colocados na IA, conta (corporativa ou pessoal) e frequência.
  - **Risco** calculado para cada uso (alto, médio, baixo), com o motivo: ferramenta proibida, dados acima do permitido, dados sensíveis em conta pessoal, ferramenta em avaliação, entre outros. O menu mostra quantos usos têm risco alto.
  - **Por setor**: progresso do levantamento; setor sem IA pode ser marcado como levantado.
  - Exportação para Excel (usos, ferramentas e setores).

## [2.14.0] — 2026-11-30
### Adicionado
- **Regime de contratação no termo de responsabilidade** (CLT, PJ ou Estágio), obrigatório ao gerar o termo pela ficha do equipamento e pelo onboarding. A cláusula 3 muda conforme o regime:
  - **CLT**: desconto em folha ou nas verbas rescisórias (art. 462, § 1º, da CLT), como antes;
  - **PJ**: ressarcimento pelo Código Civil (arts. 186 e 927), com compensação nos pagamentos do contrato de prestação de serviços; pede razão social e CNPJ da empresa prestadora, e quem assina é o representante legal;
  - **Estágio**: ressarcimento na forma acordada, sem desconto na bolsa.
- Introdução e cláusula 4 com texto neutro para os três regimes.
- Regime, razão social e CNPJ no PDF, na página de assinatura, no registro de evidências, no código de verificação e na exportação para Excel.

### Observação
- Termos gerados antes desta versão continuam com o texto original e o mesmo código de verificação.

## [2.13.0] — 2026-11-17
### Adicionado
- **Importar CSV da Central** na tela Domínio: carrega o CSV do "Inventário em lote" da Central de Diagnóstico (um ou vários arquivos) e aplica igual ao coletor agendado.
- Campos **BitLocker** e **MAC** no cadastro de notebooks e desktops, atualizados a cada coleta. MAC de adaptador virtual (VPN, loopback) é ignorado.

### Alterado
- Geração gravada no padrão do cadastro ("12° geração").
- Computador offline já fica ligado ao ativo pelo nome, sem alterar o cadastro.

## [2.12.0] — 2026-11-16
### Adicionado
- **Inventário do domínio**: coletor agendado (`coletor/Enviar-InventarioGestao.ps1`) que lê os computadores do Active Directory, roda o inventário em lote da Central de Diagnóstico e envia para o sistema.
- Tela **Domínio** (Ferramentas): computadores do AD, ligados a ativos ou sem cadastro, com **Vincular**, **Cadastrar** (formulário preenchido com os dados lidos) e **Ignorar**; filtros e busca; alertas de BitLocker suspenso ou ausente, disco C com pouco espaço, Windows 10, máquina sem responder há 30 dias, ligada há mais de 30 dias e usuário logado diferente do cadastro.
- Nos ativos ligados, fabricante, modelo, série, processador, geração, RAM, armazenamento e Windows são **atualizados sozinhos** a cada coleta, com registro no histórico. Usuário, setor, unidade e status continuam manuais.
- Seção **Domínio** na ficha do ativo (usuário logado, IP, MAC, Windows e build, último boot, disco C, BitLocker, BIOS).
- Campos **Armazenamento** (notebook) e **Nome no domínio** (notebook e desktop).
- **Gerar chave do coletor** (administrador): a chave aparece uma única vez; o banco guarda só o hash.

### Corrigido
- Editar um ativo não apaga mais campos que não aparecem no formulário da categoria.

## [2.11.0] — 2026-10-28
### Adicionado
- **Compras centralizadas**: a tela Aprovações virou **Compras** para a TI (o aprovador continua vendo “Aprovações”), com o botão **Nova compra**:
  - **Equipamento (patrimônio)** de qualquer categoria: notebook, celular, monitor, periférico… entra como reposição de estoque (aparece na tela Estoque); categorias de infraestrutura entram no grupo Infraestrutura. Quando chega, **Receber** cadastra como Disponível.
  - **Material / avulso** (cabo de rede, adaptador, toner, ferramenta…): novo grupo **Compras avulsas**. Quando chega, **Receber** só marca como recebida, sem cadastrar no inventário (ou cadastra, se escolher uma categoria).
- Botão **Solicitar compra** na lista de todas as categorias, com a categoria já escolhida.
- Seção **Em andamento** com as compras aprovadas, compradas ou reprovadas de todas as origens (onboarding, chamado, estoque, infraestrutura e avulsas).

## [2.10.1] — 2026-10-28
### Adicionado
- Compra de **equipamento novo** de infraestrutura direto da tela de cada categoria (botão **Solicitar compra** em Switches, Access points etc., com a categoria já escolhida) e pela ficha de um equipamento (opção **Equipamento novo**, sugerindo o mesmo fabricante e modelo).

## [2.10.0] — 2026-10-20
### Adicionado
- **Compras pedidas em chamados do helpdesk** entram em **Aprovações**:
  - um card por chamado, com título, solicitante e setor, **Abrir chamado** e **Aprovar todas**;
  - aprovar, reprovar, registrar a compra e receber funcionam como nas outras compras, e cada passo volta para o chamado;
  - o solicitante recebe e-mail quando a compra é aprovada, reprovada e quando chega.
- Seção **Compras de chamados em andamento** na tela Aprovações (aprovadas, compradas e reprovadas), com **Receber** para a TI.
- **Receber** de compra de chamado cadastra o equipamento como **Reservado** para o solicitante. Para item que não é patrimônio (cabo, toner, licença), a opção **Não entra no inventário** só marca como recebida.
- A ficha do equipamento mostra para quem ele está reservado, com link para o chamado.
- Banco: colunas `chamado_id` e `chamado_info` em `onboarding_compras`, origem `chamado` (migração `20261020_compras_de_chamados.sql`, a mesma do helpdesk).

## [2.9.0] — 2026-10-13
### Adicionado
- **Infraestrutura nas Aprovações**: botão **Solicitar compra** na ficha de cada equipamento de infra e **Nova compra** na Visão geral. Finalidades:
  - **Equipamento novo** e **Substituição**: depois de aprovada, **Receber** cadastra o novo ativo como Disponível;
  - **Renovação** de garantia, licença ou contrato de suporte: **Concluir** grava a nova validade na ficha;
  - **Manutenção** (peça ou serviço): **Concluir** registra a manutenção com o custo da compra.
- A justificativa já vem preenchida com substituição prevista, garantia/licença, data de aquisição e sistemas que dependem do equipamento.
- Grupo **Infraestrutura** na tela Aprovações; seção **Compras** na ficha do equipamento; cada mudança de status entra no histórico do ativo.

## [2.8.0] — 2026-10-13
### Adicionado
- **Infraestrutura**: switches, servidores, roteadores, firewalls, access points e nobreaks no mesmo inventário (etiqueta, QR Code, inventário, fotos e histórico).
- **Ficha técnica por categoria**:
  - rede e localização: hostname, IP de gerência, MAC, local, rack e posição em U;
  - campos próprios de cada tipo: portas/PoE, CPU/RAM/RAID/hipervisor, licença do firewall, autonomia e troca de bateria do nobreak…;
  - ciclo de vida: aquisição, garantia, vida útil, substituição prevista e contrato de suporte.
- **Relacionamentos**:
  - racks com desenho das posições (U);
  - portas e conexões entre equipamentos (aparecem nos dois lados);
  - máquinas virtuais por servidor;
  - **Sistemas** com criticidade e dependências (equipamentos e VMs), mostrando o impacto de uma falha ou manutenção.
- **Manutenções** para qualquer ativo: tipo, responsável, custo, chamado e próxima intervenção, também gravadas no histórico.
- **Alertas**: garantia, substituição, licença, troca de bateria, manutenção prevista e equipamento de infra em manutenção. Aparecem na tela Visão geral e no Dashboard.

## [2.7.0] — 2026-10-13
### Adicionado
- **Estoque e ressuprimento**: tela **Estoque** calculada a partir do inventário. Por categoria (periféricos: por tipo), mostra:
  - disponível, reservado, em uso e em manutenção;
  - pedidos de onboarding ainda sem equipamento;
  - reposição em andamento, projetado e saídas dos últimos 90 dias.
- Mínimo e ideal por categoria, com situação: OK, Repor, Vai faltar, Reposição a caminho, Sem mínimo.
- **Repor**: sugere a quantidade (ideal − projetado), monta a justificativa e envia para o aprovador em **Aprovações**, num grupo “Reposição de estoque”. **Receber** cadastra os equipamentos como Disponível.
- Alerta “Estoque para repor” no Dashboard e contador no menu. Exportação do estoque para Excel.

## [2.6.1] — 2026-10-07
### Adicionado
- **Excluir solicitação** e **Excluir compra** (só administradores), para testes e lançamentos por engano:
  - pede o motivo e, para a solicitação, a digitação do número;
  - os registros saem de todas as telas, mas ficam guardados no banco com quem excluiu, quando e o motivo;
  - não é possível excluir com equipamentos entregues, termo assinado ou compra aprovada/feita: é preciso cancelar antes.

## [2.6.0] — 2026-10-06
### Adicionado
- **Aprovação de compras pelo sistema**:
  - novo perfil **Aprovador de compras**, que acessa a tela **Aprovações** e o onboarding, mas não vê o inventário;
  - aprovar (com observação) e reprovar (com motivo obrigatório), uma compra por vez ou todas da mesma solicitação;
  - o aprovador também pode registrar a compra, com nº do pedido e previsão.
### Alterado
- A TI não aprova as próprias compras.
- Mudar item, quantidade, valor, link ou fornecedor de uma compra aprovada a devolve para aprovação.
- "Receber" só é liberado para compras aprovadas.
- O e-mail passa a ser exceção e traz o link da tela de Aprovações.

## [2.5.0] — 2026-10-06
### Adicionado
- **Solicitação de compra no onboarding**, para quando não há equipamento disponível:
  - item, quantidade, link da loja, fornecedor, valor e justificativa;
  - envio do pedido por e-mail (texto pronto com todos os itens, links e total) ou cópia do texto;
  - andamento: solicitada → enviada → aprovada → comprada → recebida, com nº do pedido e previsão de entrega;
  - **Receber**: cadastra os equipamentos no inventário e já os reserva para o colaborador;
  - alertas de compra atrasada, compra que chega depois da admissão e compra não enviada;
  - painel “Compras em andamento” e e-mail de compras padrão em Configurar.

## [2.4.1] — 2026-10-06
### Corrigido
- Cancelar um onboarding que já tinha sido entregue deixava os equipamentos como "Em uso". Agora eles voltam para Disponível (se ainda estiverem com o colaborador), a devolução fica no histórico do ativo e os termos ligados são cancelados ou marcados como devolvidos.
- O PDF de termos com vários equipamentos saía com o layout antigo, só com os patrimônios, quando o navegador guardava a versão anterior do gerador de PDF. Agora o código do app sempre vem da rede, e o cache fica só para as bibliotecas e imagens.

## [2.4.0] — 2026-10-06
### Adicionado
- **Onboarding de novos colaboradores**, integrado aos ativos existentes:
  - fluxo RH → TI → entrega → aceite, com 8 status;
  - checklist configurável e montado conforme o pedido;
  - reserva de ativos (status **Reservado**) e entrega atômica que atualiza ativo, usuário e histórico;
  - termo único com vários equipamentos;
  - alertas de admissão e de atraso, painel com filtros e exportação para Excel;
  - importação das respostas do Google Forms;
  - histórico que não pode ser apagado.
- Perfil **RH**, com acesso só ao onboarding. O perfil Editor passa a se chamar **TI**.
- Categorias **Desktops** (`DSK`) e **Periféricos** (`PER`: teclado, mouse, headset…). Campo **Unidade** nos ativos.
- CPF guardado em tabela separada, visível só para o RH e administradores.

### Alterado
- O código de verificação dos termos com vários equipamentos inclui a lista de itens.

## [2.3.0] — 2026-09-30
### Adicionado
- **Termos em papel digitalizados**:
  - importação em lote que reconhece o patrimônio, o login e a data pelo nome do arquivo;
  - anexo individual na ficha do equipamento;
  - armazenamento privado e download do arquivo original.
- Exclusão de termos (somente administradores), registrada no histórico.

## [2.2.0] — 2026-09-30
### Adicionado
- **Termo de responsabilidade digital**:
  - geração na ficha do equipamento;
  - assinatura pelo colaborador via link ou QR Code, sem login;
  - PDF no layout do termo da empresa, com página de evidências (data e hora, IP, aparelho e código SHA-256);
  - registro de devolução.
- Tela **Termos**, com filtros e exportação para Excel. Coluna de termos na tela de Usuários.
- Endereço do app em `ativos.grupozerbini.com.br`.

## [2.1.0] — 2026-09-30
### Adicionado
- Categoria **Tablets** (prefixo `TAB`), com campos próprios, etiquetas e inventário.
- Importar e exportar Excel na tela de **Usuários**.
- Logo da empresa no menu, na tela de login e nos ícones do app.

### Corrigido
- Janelas de detalhes e cadastro não passam mais da altura da tela.
- Listas suspensas legíveis no tema escuro.
- Histórico registrava "Cadastrado" a cada salvamento.

## [2.0.0] — 2026-09-29
### Adicionado
- Banco próprio no **Supabase** (Postgres + RLS), com os dados migrados do artifact.
- **Login** por e-mail e senha, com primeiro acesso, redefinição de senha e três permissões: administrador, editor e somente leitura.
- Tela de **acesso ao sistema** para administradores.
- **Histórico de movimentação** automático: usuário, status e setor, com data e autor.
- Fotos no Supabase Storage.
- **PWA**: instalável no iPhone e no Android pelo navegador, e abre mesmo com internet instável.
- **App Android (Capacitor)**: APK gerado pelo GitHub Actions e publicado em Releases. Exportações abrem o menu de compartilhar.
- Publicação automática do site no **GitHub Pages**.

### Alterado
- O QR Code das etiquetas aponta para o endereço do app (`config.js`).
- As bibliotecas passam a ser servidas localmente (`www/vendor`) em vez de CDN.

## [1.1.0] — 2026-09-29
### Adicionado
- Tela **Etiquetas**: PDF para gráfica, folha A4 de teste e CSV, com QR Code e Code128 vetoriais; mensagem pronta para pedir orçamento.
- Tela **Inventário**: conferência com coletor, progresso por categoria, pendentes, conferidos, códigos sem cadastro e exportação para Excel.
- Link direto: abrir o sistema com `#LAP066` abre a ficha do equipamento (usado pelo QR Code).

## [1.0.0] — 2026-09-29
### Adicionado
- Dashboard com totais por categoria, status, setor, disponíveis e em manutenção.
- Cadastro de notebooks, celulares, impressoras, coletores e monitores, com campos específicos por categoria.
- Detalhes, edição e exclusão com confirmação. Upload de foto.
- Importação e exportação de Excel (SheetJS).
- Cadastro de usuários, com os equipamentos vinculados a cada login.
- Banco compartilhado no artifact do claude.ai e modo local (`localStorage`) fora dele.
- Carga inicial com 9 notebooks e 8 usuários.
