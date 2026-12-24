-- Claude na Being: banco de cadastros e progresso
-- Cole tudo no Supabase em SQL Editor > New query e clique em Run.

-- 1. Só e-mails @being.com.br podem criar conta (checado no servidor)
create or replace function public.so_being()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if lower(new.email) !~ '^[^@\s]+@being\.com\.br$' then
    raise exception 'Cadastro permitido só para e-mails @being.com.br';
  end if;
  return new;
end $$;

drop trigger if exists so_being on auth.users;
create trigger so_being before insert on auth.users
  for each row execute function public.so_being();

-- 2. Perfil de cada aluno (nome e e-mail vêm da conta Google)
create table if not exists public.perfis (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null,
  usuario text not null unique,
  email text not null,
  papel text not null default 'aluno' check (papel in ('aluno','instrutor')),
  consentimento_em timestamptz,
  criado_em timestamptz not null default now()
);

create or replace function public.novo_perfil()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfis (id, nome, usuario, email, consentimento_em)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', ''),
    lower(split_part(new.email, '@', 1)),
    lower(new.email),
    null
  );
  return new;
end $$;

drop trigger if exists novo_perfil on auth.users;
create trigger novo_perfil after insert on auth.users
  for each row execute function public.novo_perfil();

-- Registra o consentimento dado na tela de entrada (só a própria pessoa, só uma vez)
create or replace function public.registrar_consentimento()
returns void language sql security definer set search_path = public as $$
  update public.perfis set consentimento_em = now()
  where id = auth.uid() and consentimento_em is null;
$$;
revoke all on function public.registrar_consentimento() from public, anon;
grant execute on function public.registrar_consentimento() to authenticated;

-- 3. Progresso de cada aluno
create table if not exists public.progresso (
  user_id uuid primary key references auth.users(id) on delete cascade,
  done jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- 4. Cada pessoa só lê e grava o que é dela
alter table public.perfis enable row level security;
alter table public.progresso enable row level security;

drop policy if exists "perfil proprio" on public.perfis;
create policy "perfil proprio" on public.perfis
  for select using (auth.uid() = id);

drop policy if exists "progresso proprio ler" on public.progresso;
create policy "progresso proprio ler" on public.progresso
  for select using (auth.uid() = user_id);
drop policy if exists "progresso proprio criar" on public.progresso;
create policy "progresso proprio criar" on public.progresso
  for insert with check (auth.uid() = user_id);
drop policy if exists "progresso proprio mudar" on public.progresso;
create policy "progresso proprio mudar" on public.progresso
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 5. Visão para o instrutor acompanhar a turma (só aparece no painel do Supabase)
create or replace view public.turma with (security_invoker = true) as
  select p.nome, p.usuario, p.email, p.criado_em,
         coalesce((select count(*) from jsonb_object_keys(g.done)), 0) as itens_feitos,
         g.updated_at as ultima_atividade
  from public.perfis p left join public.progresso g on g.user_id = p.id;
revoke all on public.turma from anon, authenticated;

-- 6. Depois de entrar pela primeira vez no site, rode esta linha com o seu e-mail para virar instrutor:
-- update public.perfis set papel = 'instrutor' where email = 'seu.email@being.com.br';
