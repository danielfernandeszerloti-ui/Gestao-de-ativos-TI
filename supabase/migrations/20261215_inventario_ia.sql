-- Inventário de IAs (v2.15.0): ferramentas de IA usadas na empresa e quem usa cada uma.
-- A TI cadastra as ferramentas (com a política de uso) e registra os usos por setor ou colaborador.

create table if not exists public.ia_ferramentas (
  id bigint generated always as identity primary key,
  nome text not null check (length(btrim(nome)) between 2 and 80),
  fornecedor text not null default '',
  categoria text not null default 'assistente'
    check (categoria in ('assistente','imagem','codigo','transcricao','embutida','automacao','outro')),
  url text not null default '',
  status text not null default 'avaliacao'
    check (status in ('aprovada','avaliacao','restrita','proibida')),
  dados_permitidos text not null default 'publicos'
    check (dados_permitidos in ('nenhum','publicos','internos','confidenciais')),
  treina_dados text not null default 'desconhecido' check (treina_dados in ('sim','nao','desconhecido')),
  plano text not null default '',
  licencas int check (licencas is null or licencas >= 0),
  custo_mensal numeric(12,2) check (custo_mensal is null or custo_mensal >= 0),
  renovacao date,
  responsavel text not null default '',
  obs text not null default '',
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  atualizado_por text not null default ''
);
create unique index if not exists ia_ferramentas_nome on public.ia_ferramentas (lower(btrim(nome)));

create table if not exists public.ia_usos (
  id bigint generated always as identity primary key,
  ferramenta_id bigint not null references public.ia_ferramentas(id) on delete cascade,
  setor text not null default '',
  usuario_login text not null default '',          -- vazio = o setor todo / vários colaboradores
  finalidade text not null default '',
  frequencia text not null default 'semanal' check (frequencia in ('diaria','semanal','eventual')),
  conta text not null default 'pessoal' check (conta in ('corporativa','pessoal','desconhecida')),
  dados text[] not null default '{}'::text[]
    check (dados <@ array['publicos','internos','pessoais_clientes','pessoais_colaboradores','financeiros','estrategicos','codigo']::text[]),
  desde date,
  obs text not null default '',
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  atualizado_por text not null default '',
  check (setor <> '' or usuario_login <> '')
);
create index if not exists ia_usos_ferramenta on public.ia_usos (ferramenta_id);
create index if not exists ia_usos_setor on public.ia_usos (lower(setor));
create index if not exists ia_usos_login on public.ia_usos (lower(usuario_login));

-- quem e quando alterou (não confia no que vem do navegador)
create or replace function public.ia_carimbo() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.atualizado_em := now();
  new.atualizado_por := coalesce(auth.jwt()->>'email','');
  if tg_op = 'INSERT' then new.criado_em := now(); else new.criado_em := old.criado_em; end if;
  if tg_table_name = 'ia_usos' then new.usuario_login := lower(btrim(new.usuario_login)); new.setor := btrim(new.setor); end if;
  return new;
end $$;
revoke execute on function public.ia_carimbo() from public, anon, authenticated;
drop trigger if exists ia_ferramentas_carimbo on public.ia_ferramentas;
create trigger ia_ferramentas_carimbo before insert or update on public.ia_ferramentas for each row execute function public.ia_carimbo();
drop trigger if exists ia_usos_carimbo on public.ia_usos;
create trigger ia_usos_carimbo before insert or update on public.ia_usos for each row execute function public.ia_carimbo();

alter table public.ia_ferramentas enable row level security;
alter table public.ia_usos enable row level security;
create policy ia_ferr_ler on public.ia_ferramentas for select to authenticated using (public.pode_ler());
create policy ia_ferr_ins on public.ia_ferramentas for insert to authenticated with check (public.pode_editar());
create policy ia_ferr_upd on public.ia_ferramentas for update to authenticated using (public.pode_editar()) with check (public.pode_editar());
create policy ia_ferr_del on public.ia_ferramentas for delete to authenticated using (public.pode_editar());
create policy ia_usos_ler on public.ia_usos for select to authenticated using (public.pode_ler());
create policy ia_usos_ins on public.ia_usos for insert to authenticated with check (public.pode_editar());
create policy ia_usos_upd on public.ia_usos for update to authenticated using (public.pode_editar()) with check (public.pode_editar());
create policy ia_usos_del on public.ia_usos for delete to authenticated using (public.pode_editar());

alter publication supabase_realtime add table public.ia_ferramentas;
alter publication supabase_realtime add table public.ia_usos;

-- Progresso do levantamento: setor marcado como levantado (inclusive quando não usa IA)
create table if not exists public.ia_levantamentos (
  setor text primary key check (length(btrim(setor)) >= 1),
  sem_uso boolean not null default false,
  obs text not null default '',
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  atualizado_por text not null default ''
);
drop trigger if exists ia_levantamentos_carimbo on public.ia_levantamentos;
create trigger ia_levantamentos_carimbo before insert or update on public.ia_levantamentos for each row execute function public.ia_carimbo();
alter table public.ia_levantamentos enable row level security;
create policy ia_lev_ler on public.ia_levantamentos for select to authenticated using (public.pode_ler());
create policy ia_lev_ins on public.ia_levantamentos for insert to authenticated with check (public.pode_editar());
create policy ia_lev_upd on public.ia_levantamentos for update to authenticated using (public.pode_editar()) with check (public.pode_editar());
create policy ia_lev_del on public.ia_levantamentos for delete to authenticated using (public.pode_editar());
alter publication supabase_realtime add table public.ia_levantamentos;
