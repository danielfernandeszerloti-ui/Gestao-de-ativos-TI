-- Termo de Ciência e Responsabilidade pelo Uso de IA (v2.16.0)
-- Aceite eletrônico pelo colaborador, por link individual, como os termos de empréstimo.
-- Cada versão do texto fica congelada depois do primeiro aceite; uma versão nova pede novo aceite.

create table if not exists public.ia_termo_versoes (
  versao text primary key check (versao ~ '^\d+(\.\d+){0,2}$'),
  codigo text not null default 'TER-TI-IA-001',
  politica_codigo text not null default 'POL-TI-IA-001',
  politica_versao text not null default '1.0',
  politica_url text not null default '' check (politica_url = '' or politica_url ~* '^https?://'),
  texto text not null check (length(btrim(texto)) >= 50),
  texto_hash text not null default '',
  vigente boolean not null default false,
  publicado_em timestamptz not null default now(),
  publicado_por text not null default ''
);
create unique index if not exists ia_termo_versoes_vigente on public.ia_termo_versoes (vigente) where vigente;

create table if not exists public.ia_aceites (
  id text primary key default (gen_random_uuid())::text,
  token text not null unique default (replace((gen_random_uuid())::text,'-','') || replace((gen_random_uuid())::text,'-','')),
  versao text not null references public.ia_termo_versoes(versao),
  usuario_login text not null check (length(btrim(usuario_login)) >= 1),
  colaborador_nome text not null default '',
  colaborador_email text not null default '',
  setor text not null default '',
  status text not null default 'pendente' check (status in ('pendente','aceito','cancelado')),
  criado_em timestamptz not null default now(),
  criado_por text not null default '',
  expira_em timestamptz not null default (now() + interval '30 days'),
  aceito_em timestamptz,
  nome_aceite text,
  ip text,
  user_agent text,
  hash text,
  cancelado_em timestamptz
);
-- no máximo um termo ativo (pendente ou aceito) por colaborador em cada versão
create unique index if not exists ia_aceites_um_por_versao on public.ia_aceites (lower(usuario_login), versao) where status in ('pendente','aceito');
create index if not exists ia_aceites_login on public.ia_aceites (lower(usuario_login));

-- versões: carimbo, hash do texto e texto congelado depois do primeiro aceite
create or replace function public.ia_versao_proteger() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' and exists (select 1 from ia_aceites where versao = old.versao and status = 'aceito') then
    if new.texto is distinct from old.texto or new.versao is distinct from old.versao or new.codigo is distinct from old.codigo
       or new.politica_codigo is distinct from old.politica_codigo or new.politica_versao is distinct from old.politica_versao then
      raise exception 'A versão % já foi aceita por colaboradores e não pode ser alterada. Publique uma versão nova.', old.versao;
    end if;
  end if;
  new.texto_hash := encode(sha256(convert_to(new.texto,'UTF8')),'hex');
  if tg_op = 'INSERT' then new.publicado_em := now(); new.publicado_por := coalesce(auth.jwt()->>'email','');
  else new.publicado_em := old.publicado_em; new.publicado_por := old.publicado_por; end if;
  return new;
end $$;
drop trigger if exists ia_versao_proteger on public.ia_termo_versoes;
create trigger ia_versao_proteger before insert or update on public.ia_termo_versoes for each row execute function public.ia_versao_proteger();

create or replace function public.ia_versao_bloquear_exclusao() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from ia_aceites where versao = old.versao) then raise exception 'Esta versão já tem termos gerados e não pode ser excluída'; end if;
  return old;
end $$;
drop trigger if exists ia_versao_bloquear_exclusao on public.ia_termo_versoes;
create trigger ia_versao_bloquear_exclusao before delete on public.ia_termo_versoes for each row execute function public.ia_versao_bloquear_exclusao();

-- aceites: a TI só gera, renova ou cancela; o aceite só é gravado pela função do colaborador
create or replace function public.ia_aceite_proteger() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    new.status := 'pendente'; new.aceito_em := null; new.nome_aceite := null; new.ip := null; new.user_agent := null; new.hash := null; new.cancelado_em := null;
    new.criado_em := now(); new.criado_por := coalesce(auth.jwt()->>'email','');
    new.usuario_login := lower(btrim(new.usuario_login));
    if new.expira_em is null or new.expira_em > now() + interval '90 days' or new.expira_em < now() then new.expira_em := now() + interval '30 days'; end if;
    if not exists (select 1 from ia_termo_versoes where versao = new.versao and vigente) then raise exception 'Só é possível gerar termos da versão vigente'; end if;
    return new;
  end if;
  if coalesce(current_setting('ga.aceitando', true),'') = '1' then return new; end if;
  if old.status = 'aceito' then raise exception 'Termo aceito não pode ser alterado'; end if;
  if old.status = 'cancelado' then raise exception 'Termo cancelado não pode ser alterado'; end if;
  if new.status = 'aceito' then raise exception 'O aceite só pode ser feito pelo colaborador'; end if;
  new.id := old.id; new.token := old.token; new.versao := old.versao; new.usuario_login := old.usuario_login;
  new.criado_em := old.criado_em; new.criado_por := old.criado_por;
  new.aceito_em := null; new.nome_aceite := null; new.ip := null; new.user_agent := null; new.hash := null;
  if new.status = 'cancelado' then new.cancelado_em := now(); end if;
  if new.expira_em > now() + interval '90 days' then new.expira_em := now() + interval '30 days'; end if;
  return new;
end $$;
drop trigger if exists ia_aceite_proteger on public.ia_aceites;
create trigger ia_aceite_proteger before insert or update on public.ia_aceites for each row execute function public.ia_aceite_proteger();

revoke execute on function public.ia_versao_proteger() from public, anon, authenticated;
revoke execute on function public.ia_versao_bloquear_exclusao() from public, anon, authenticated;
revoke execute on function public.ia_aceite_proteger() from public, anon, authenticated;

alter table public.ia_termo_versoes enable row level security;
alter table public.ia_aceites enable row level security;
create policy ia_tv_ler on public.ia_termo_versoes for select to authenticated using (public.pode_ler());
create policy ia_tv_ins on public.ia_termo_versoes for insert to authenticated with check (public.papel_atual() = 'admin');
create policy ia_tv_upd on public.ia_termo_versoes for update to authenticated using (public.papel_atual() = 'admin') with check (public.papel_atual() = 'admin');
create policy ia_tv_del on public.ia_termo_versoes for delete to authenticated using (public.papel_atual() = 'admin');
create policy ia_ac_ler on public.ia_aceites for select to authenticated using (public.pode_ler());
create policy ia_ac_ins on public.ia_aceites for insert to authenticated with check (public.pode_editar());
create policy ia_ac_upd on public.ia_aceites for update to authenticated using (public.pode_editar()) with check (public.pode_editar());
create policy ia_ac_del on public.ia_aceites for delete to authenticated using (public.papel_atual() = 'admin' and status <> 'aceito');

-- Página pública: lê o termo pelo token
create or replace function public.ia_termo_publico(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare a public.ia_aceites; v public.ia_termo_versoes;
begin
  if p_token is null or length(p_token) < 32 then return null; end if;
  select * into a from ia_aceites where token = p_token;
  if not found then return null; end if;
  select * into v from ia_termo_versoes where versao = a.versao;
  return json_build_object(
    'status', case when a.status = 'pendente' and a.expira_em < now() then 'expirado'
                   when a.status = 'pendente' and not v.vigente then 'substituido' else a.status end,
    'colaborador_nome', a.colaborador_nome, 'setor', a.setor, 'usuario_login', a.usuario_login,
    'versao', v.versao, 'codigo', v.codigo, 'politica_codigo', v.politica_codigo, 'politica_versao', v.politica_versao,
    'politica_url', v.politica_url, 'texto', v.texto,
    'criado_em', a.criado_em, 'expira_em', a.expira_em, 'aceito_em', a.aceito_em, 'nome_aceite', a.nome_aceite, 'hash', a.hash);
end $$;

-- Aceite do colaborador: grava data, hora, IP, aparelho e o código de verificação
create or replace function public.ia_aceitar_termo(p_token text, p_nome text, p_user_agent text) returns json
language plpgsql security definer set search_path = public as $$
declare a public.ia_aceites; v public.ia_termo_versoes; v_ip text; v_quando timestamptz := now(); v_hash text;
begin
  select * into a from ia_aceites where token = p_token for update;
  if not found then raise exception 'Link inválido'; end if;
  if a.status <> 'pendente' then raise exception 'Este termo não está mais aguardando aceite'; end if;
  if a.expira_em < now() then raise exception 'Este link expirou. Peça um novo à TI'; end if;
  select * into v from ia_termo_versoes where versao = a.versao;
  if not v.vigente then raise exception 'Este termo foi substituído por uma versão mais nova. Peça o link atualizado à TI'; end if;
  p_nome := regexp_replace(btrim(coalesce(p_nome,'')), '\s+', ' ', 'g');
  if length(p_nome) < 5 or length(p_nome) > 150 or position(' ' in p_nome) = 0 then raise exception 'Informe seu nome completo'; end if;
  v_ip := btrim(split_part(coalesce(current_setting('request.headers', true)::json->>'x-forwarded-for',''), ',', 1));
  v_hash := encode(sha256(convert_to(concat_ws('|', a.id, a.usuario_login, a.colaborador_nome, a.setor, p_nome,
              v.codigo, v.versao, v.texto_hash, v.politica_codigo, v.politica_versao,
              to_char(v_quando at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"')), 'UTF8')), 'hex');
  perform set_config('ga.aceitando','1',true);
  update ia_aceites set status = 'aceito', aceito_em = v_quando, nome_aceite = p_nome, ip = nullif(v_ip,''),
    user_agent = left(coalesce(p_user_agent,''),400), hash = v_hash where id = a.id;
  perform set_config('ga.aceitando','',true);
  return json_build_object('aceito_em', v_quando, 'hash', v_hash);
end $$;

revoke execute on function public.ia_termo_publico(text) from public;
revoke execute on function public.ia_aceitar_termo(text,text,text) from public;
grant execute on function public.ia_termo_publico(text) to anon, authenticated;
grant execute on function public.ia_aceitar_termo(text,text,text) to anon, authenticated;

alter publication supabase_realtime add table public.ia_aceites;
alter publication supabase_realtime add table public.ia_termo_versoes;

-- Versão 1.0 (texto do TER-TI-IA-001). Os dados de identificação são preenchidos pelo sistema no aceite.
insert into public.ia_termo_versoes (versao, codigo, politica_codigo, politica_versao, texto, vigente) values ('1.0', 'TER-TI-IA-001', 'POL-TI-IA-001', '1.0', $txt$### 1. Finalidade

O presente termo tem como finalidade formalizar a ciência e o compromisso do colaborador quanto à utilização segura, ética e responsável de ferramentas de Inteligência Artificial no ambiente corporativo do Grupo Zerbini.

### 2. Declaração de ciência

Declaro que tive acesso, li e compreendi a Política de Uso de Inteligência Artificial e Proteção de Dados Corporativos do Grupo Zerbini, estando ciente das diretrizes, responsabilidades e restrições estabelecidas.

### 3. Compromissos e responsabilidades

Ao aceitar este termo, comprometo-me a:

1. Utilizar exclusivamente ferramentas de Inteligência Artificial autorizadas pela empresa para atividades corporativas.
2. Utilizar contas e licenças corporativas disponibilizadas ou autorizadas pelo departamento de TI.
3. Respeitar a classificação das informações e as restrições de compartilhamento estabelecidas pela empresa.
4. Não compartilhar senhas, tokens, chaves de API, credenciais de acesso ou outras informações de autenticação com ferramentas de Inteligência Artificial.
5. Não compartilhar informações confidenciais ou restritas sem a autorização exigida pela política interna.
6. Não enviar dados pessoais de clientes, colaboradores, fornecedores ou terceiros sem autorização institucional para a finalidade pretendida.
7. Avaliar previamente os documentos, planilhas, imagens, códigos e demais arquivos antes de compartilhá-los com ferramentas de Inteligência Artificial.
8. Compartilhar somente as informações necessárias à execução das minhas atividades, priorizando a anonimização e a minimização dos dados.
9. Não transferir informações corporativas para contas pessoais ou ferramentas não autorizadas.
10. Não contratar ferramentas, assinaturas ou serviços de Inteligência Artificial em nome da empresa sem aprovação prévia.
11. Não conceder acesso a sistemas, e-mails, bancos de dados ou arquivos corporativos a ferramentas de Inteligência Artificial sem autorização do TI.
12. Revisar e validar os conteúdos gerados por Inteligência Artificial antes de utilizá-los em atividades profissionais.
13. Respeitar os direitos de propriedade intelectual da empresa e de terceiros.
14. Comunicar imediatamente ao departamento de TI qualquer suspeita de exposição de informações, compartilhamento indevido ou incidente de segurança.
15. Cumprir as demais normas internas de segurança da informação, privacidade e proteção de dados aplicáveis às minhas atividades.

### 4. Responsabilidade pela utilização

Estou ciente de que as ferramentas de Inteligência Artificial poderão apresentar informações incorretas, incompletas ou inadequadas e que sou responsável pela revisão e utilização dos resultados no âmbito das minhas atribuições profissionais.

Reconheço que a utilização de Inteligência Artificial não elimina minha responsabilidade pelo cumprimento das políticas internas e dos procedimentos estabelecidos pela empresa.

### 5. Monitoramento e conformidade

Estou ciente de que a empresa poderá realizar atividades de monitoramento e auditoria relacionadas à utilização corporativa de Inteligência Artificial, respeitando a legislação vigente e as diretrizes internas de privacidade e segurança da informação.

### 6. Descumprimento

Estou ciente de que o descumprimento das diretrizes estabelecidas poderá resultar na suspensão ou revogação dos acessos e na aplicação das medidas administrativas ou disciplinares cabíveis, observadas a legislação vigente e as normas internas da empresa.

### 7. Aceite eletrônico

Declaro que li e compreendi integralmente este termo e a política a ele vinculada, comprometendo-me a cumprir suas disposições.

O presente aceite será registrado eletronicamente no sistema corporativo, associado à minha identificação, à versão dos documentos e à data e hora da formalização.$txt$, true)
on conflict (versao) do nothing;
