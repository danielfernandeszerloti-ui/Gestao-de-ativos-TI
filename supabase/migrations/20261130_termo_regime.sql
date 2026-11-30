-- Termo de responsabilidade: regime de contratação (v2.14.0)
-- CLT mantém o desconto em folha (art. 462, § 1º); PJ e Estágio têm cláusula 3 própria.
-- Termos já existentes ficam com regime nulo e continuam com o texto e o código de verificação de antes.

alter table public.termos
  add column if not exists regime text,
  add column if not exists pj_razao_social text,
  add column if not exists pj_cnpj text;

alter table public.termos drop constraint if exists termos_regime_chk;
alter table public.termos add constraint termos_regime_chk check (
  regime is null
  or regime in ('clt','estagio')
  or (regime = 'pj' and length(btrim(coalesce(pj_razao_social,''))) >= 3 and pj_cnpj ~ '^\d{2}\.\d{3}\.\d{3}/\d{4}-\d{2}$')
);

-- Página pública: devolve também o regime e os dados da PJ
create or replace function public.termo_publico(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t public.termos;
begin
  if p_token is null or length(p_token) < 32 then return null; end if;
  select * into t from termos where token = p_token;
  if not found then return null; end if;
  return json_build_object(
    'status', case when t.status='pendente' and t.expira_em < now() then 'expirado' else t.status end,
    'tipo', t.tipo, 'dispositivo', t.dispositivo, 'marca', t.marca, 'modelo', t.modelo, 'serie', t.serie,
    'condicao', t.condicao, 'obs', t.obs, 'itens', t.itens,
    'regime', t.regime, 'pj_razao_social', t.pj_razao_social, 'pj_cnpj', t.pj_cnpj,
    'colaborador_nome', t.colaborador_nome, 'colaborador_email', t.colaborador_email,
    'cargo', t.cargo, 'telefone', t.telefone,
    'entregue_por_nome', t.entregue_por_nome, 'criado_em', t.criado_em, 'expira_em', t.expira_em,
    'assinado_em', t.assinado_em, 'hash', t.hash);
end $$;

-- Assinatura: o regime (e os dados da PJ) também entram no código de verificação.
-- Sem regime, o cálculo é idêntico ao anterior.
create or replace function public.assinar_termo(p_token text, p_nome text, p_cargo text, p_telefone text, p_email text, p_assinatura text, p_user_agent text)
returns json language plpgsql security definer set search_path = public as $$
declare t public.termos; v_ip text; v_quando timestamptz := now(); v_hash text; v_itens text; v_regime text;
begin
  select * into t from termos where token = p_token for update;
  if not found then raise exception 'Link inválido'; end if;
  if t.status <> 'pendente' then raise exception 'Este termo não está mais aguardando assinatura'; end if;
  if t.expira_em < now() then raise exception 'Este link expirou. Peça um novo à TI'; end if;
  p_nome := btrim(coalesce(p_nome,''));
  if length(p_nome) < 5 or length(p_nome) > 150 then raise exception 'Informe o nome completo'; end if;
  if p_assinatura is null or left(p_assinatura,22) <> 'data:image/png;base64,' or length(p_assinatura) > 400000 or length(p_assinatura) < 500 then
    raise exception 'Assinatura inválida';
  end if;
  if t.itens is not null and jsonb_typeof(t.itens) = 'array' and jsonb_array_length(t.itens) > 0 then
    select encode(sha256(convert_to(string_agg(concat_ws(':', coalesce(i->>'ativo_id',''), coalesce(i->>'tipo',''), coalesce(i->>'dispositivo',''),
             coalesce(i->>'marca',''), coalesce(i->>'modelo',''), coalesce(i->>'serie','')), ';' order by n), 'UTF8')), 'hex')
      into v_itens from jsonb_array_elements(t.itens) with ordinality as e(i, n);
  end if;
  if t.regime is not null then
    v_regime := concat_ws(':', t.regime, coalesce(t.pj_razao_social,''), coalesce(t.pj_cnpj,''));
  end if;
  v_ip := btrim(split_part(coalesce(current_setting('request.headers', true)::json->>'x-forwarded-for',''), ',', 1));
  v_hash := encode(sha256(convert_to(concat_ws('|', t.id, t.dispositivo, t.marca, t.modelo, t.serie, t.condicao, t.obs,
              p_nome, btrim(coalesce(p_cargo,'')), btrim(coalesce(p_telefone,'')), lower(btrim(coalesce(p_email,''))),
              t.entregue_por_nome, t.entregue_por_email, to_char(v_quando at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
              encode(sha256(convert_to(p_assinatura,'UTF8')),'hex'), v_itens, v_regime), 'UTF8')), 'hex');
  perform set_config('ga.assinando','1',true);
  update termos set status='assinado', assinado_em=v_quando, colaborador_nome=p_nome,
    cargo=btrim(coalesce(p_cargo,'')), telefone=btrim(coalesce(p_telefone,'')), colaborador_email=lower(btrim(coalesce(p_email,''))),
    assinatura=p_assinatura, ip=nullif(v_ip,''), user_agent=left(coalesce(p_user_agent,''),400), hash=v_hash
  where id = t.id;
  perform set_config('ga.assinando','',true);
  return json_build_object('assinado_em', v_quando, 'hash', v_hash);
end $$;

revoke execute on function public.termo_publico(text) from public;
revoke execute on function public.assinar_termo(text,text,text,text,text,text,text) from public;
grant execute on function public.termo_publico(text) to anon, authenticated;
grant execute on function public.assinar_termo(text,text,text,text,text,text,text) to anon, authenticated;
