-- =====================================================================
-- mesa_tabelas.sql — MESA VIRTUAL (tabletop 2D) do Colisão RPG
--
-- Rode UMA vez no SQL Editor do Supabase (pode rodar de novo sem problema).
--
-- NÃO altera nenhuma tabela antiga. Só cria coisas novas, todas com o
-- prefixo "mesa_" (tabelas, funções e o bucket de imagens):
--   mesa_mapas    um mapa por linha (imagem + tamanho da grade); 1 ativo por campanha
--   mesa_tokens   as peças em cima do mapa
--   bucket mesa-mapas (Storage) com as imagens dos mapas
-- As tabelas antigas (campanhas, campanha_jogadores, jogadores, personagens)
-- só são LIDAS, dentro das funções mesa_*, para saber quem é o mestre e quem
-- participa. Não existe chave estrangeira para elas.
--
-- Para desfazer tudo: rode o bloco "DESFAZER" no final deste arquivo.
-- =====================================================================

-- ---------- funções de apoio (só leem as tabelas antigas) ----------
-- id do jogador logado, como texto (assim não importa se o id é número ou uuid)
create or replace function public.mesa_meu_id() returns text
language sql stable security definer set search_path = public as $$
  select j.id::text from public.jogadores j where j.auth_id = auth.uid() limit 1
$$;

-- sou o mestre dessa campanha?
create or replace function public.mesa_sou_mestre(p_campanha text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.campanhas c
    where c.id::text = p_campanha and c.mestre_id::text = public.mesa_meu_id()
  )
$$;

-- sou o mestre OU jogador dessa campanha?
create or replace function public.mesa_participa(p_campanha text) returns boolean
language sql stable security definer set search_path = public as $$
  select public.mesa_sou_mestre(p_campanha) or exists (
    select 1 from public.campanha_jogadores cj
    where cj.campanha_id::text = p_campanha and cj.jogador_id::text = public.mesa_meu_id()
  )
$$;

revoke all on function public.mesa_meu_id()            from public, anon;
revoke all on function public.mesa_sou_mestre(text)    from public, anon;
revoke all on function public.mesa_participa(text)     from public, anon;
grant execute on function public.mesa_meu_id()         to authenticated;
grant execute on function public.mesa_sou_mestre(text) to authenticated;
grant execute on function public.mesa_participa(text)  to authenticated;

-- ---------- mapas ----------
create table if not exists public.mesa_mapas (
  id           uuid primary key default gen_random_uuid(),
  campanha_id  text not null,
  nome         text not null check (char_length(nome) between 1 and 80),
  imagem_url   text not null,
  largura      integer not null check (largura > 0),   -- tamanho da imagem em pixels
  altura       integer not null check (altura > 0),
  grade        integer not null default 70 check (grade between 10 and 400),  -- lado de uma casa, em pixels
  mostrar_grade boolean not null default true,
  ativo        boolean not null default false,
  criado_em    timestamptz not null default now()
);
create index if not exists mesa_mapas_campanha on public.mesa_mapas (campanha_id);

-- ---------- tokens ----------
-- x e y em CASAS (não em pixels): se o mestre mudar a grade, as peças acompanham.
create table if not exists public.mesa_tokens (
  id            uuid primary key default gen_random_uuid(),
  mapa_id       uuid not null references public.mesa_mapas(id) on delete cascade,
  campanha_id   text not null,
  nome          text not null check (char_length(nome) between 1 and 40),
  x             double precision not null default 0,
  y             double precision not null default 0,
  tamanho       double precision not null default 1 check (tamanho between 0.5 and 8),  -- em casas
  cor           text not null default '#a970ff' check (cor ~ '^#[0-9a-fA-F]{6}$'),
  imagem_url    text,
  personagem_id text,      -- id da ficha (sem chave estrangeira, só referência)
  dono          text,      -- id do jogador que pode mover esta peça (vazio = só o mestre)
  oculto        boolean not null default false,
  criado_em     timestamptz not null default now()
);
create index if not exists mesa_tokens_mapa on public.mesa_tokens (mapa_id);
create index if not exists mesa_tokens_campanha on public.mesa_tokens (campanha_id);

-- ---------- regras (RLS) ----------
alter table public.mesa_mapas  enable row level security;
alter table public.mesa_tokens enable row level security;

drop policy if exists mesa_mapas_ver     on public.mesa_mapas;
drop policy if exists mesa_mapas_criar   on public.mesa_mapas;
drop policy if exists mesa_mapas_mudar   on public.mesa_mapas;
drop policy if exists mesa_mapas_apagar  on public.mesa_mapas;
drop policy if exists mesa_tokens_ver    on public.mesa_tokens;
drop policy if exists mesa_tokens_criar  on public.mesa_tokens;
drop policy if exists mesa_tokens_mudar  on public.mesa_tokens;
drop policy if exists mesa_tokens_apagar on public.mesa_tokens;

-- mapas: o mestre vê todos; jogadores só veem o mapa ativo. Só o mestre cria/muda/apaga.
create policy mesa_mapas_ver on public.mesa_mapas for select to authenticated
  using (public.mesa_sou_mestre(campanha_id) or (ativo and public.mesa_participa(campanha_id)));
create policy mesa_mapas_criar on public.mesa_mapas for insert to authenticated
  with check (public.mesa_sou_mestre(campanha_id));
create policy mesa_mapas_mudar on public.mesa_mapas for update to authenticated
  using (public.mesa_sou_mestre(campanha_id)) with check (public.mesa_sou_mestre(campanha_id));
create policy mesa_mapas_apagar on public.mesa_mapas for delete to authenticated
  using (public.mesa_sou_mestre(campanha_id));

-- tokens: o mestre vê todos (inclusive ocultos); jogadores veem os não ocultos.
-- Jogador cria e move só peças que são dele (dono = ele mesmo).
create policy mesa_tokens_ver on public.mesa_tokens for select to authenticated
  using (public.mesa_sou_mestre(campanha_id)
         or (public.mesa_participa(campanha_id) and not oculto));
create policy mesa_tokens_criar on public.mesa_tokens for insert to authenticated
  with check (
    exists (select 1 from public.mesa_mapas m where m.id = mapa_id and m.campanha_id = mesa_tokens.campanha_id)
    and (public.mesa_sou_mestre(campanha_id)
         or (public.mesa_participa(campanha_id) and dono = public.mesa_meu_id() and not oculto))
  );
create policy mesa_tokens_mudar on public.mesa_tokens for update to authenticated
  using (public.mesa_sou_mestre(campanha_id)
         or (public.mesa_participa(campanha_id) and dono = public.mesa_meu_id()))
  with check (public.mesa_sou_mestre(campanha_id)
         or (public.mesa_participa(campanha_id) and dono = public.mesa_meu_id() and not oculto));
create policy mesa_tokens_apagar on public.mesa_tokens for delete to authenticated
  using (public.mesa_sou_mestre(campanha_id)
         or (public.mesa_participa(campanha_id) and dono = public.mesa_meu_id()));

grant select, insert, update, delete on public.mesa_mapas  to authenticated;
grant select, insert, update, delete on public.mesa_tokens to authenticated;

-- ---------- tempo real ----------
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
                 and schemaname = 'public' and tablename = 'mesa_mapas') then
    alter publication supabase_realtime add table public.mesa_mapas;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
                 and schemaname = 'public' and tablename = 'mesa_tokens') then
    alter publication supabase_realtime add table public.mesa_tokens;
  end if;
end $$;

-- ---------- imagens dos mapas (Storage) ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('mesa-mapas', 'mesa-mapas', true, 20971520,
        array['image/png', 'image/jpeg', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

-- a pasta de cada campanha é o id dela: "<id da campanha>/arquivo.png"
drop policy if exists mesa_mapas_enviar        on storage.objects;
drop policy if exists mesa_mapas_apagar_imagem on storage.objects;

create policy mesa_mapas_enviar on storage.objects for insert to authenticated
  with check (bucket_id = 'mesa-mapas'
              and (storage.foldername(name))[1] ~ '^[0-9A-Za-z-]+$'
              and public.mesa_sou_mestre((storage.foldername(name))[1]));
create policy mesa_mapas_apagar_imagem on storage.objects for delete to authenticated
  using (bucket_id = 'mesa-mapas'
         and (storage.foldername(name))[1] ~ '^[0-9A-Za-z-]+$'
         and public.mesa_sou_mestre((storage.foldername(name))[1]));

-- ---------- monstros e NPCs (biblioteca do mestre) ----------
-- Só o mestre da campanha vê e mexe. As imagens ficam no bucket mesa-mapas,
-- na pasta "<id da campanha>/monstros/".
create table if not exists public.mesa_monstros (
  id           uuid primary key default gen_random_uuid(),
  campanha_id  text not null,
  nome         text not null check (char_length(nome) between 1 and 40),
  imagem_url   text not null,
  criado_em    timestamptz not null default now()
);
create index if not exists mesa_monstros_campanha on public.mesa_monstros (campanha_id);
alter table public.mesa_monstros enable row level security;
drop policy if exists mesa_monstros_mestre on public.mesa_monstros;
create policy mesa_monstros_mestre on public.mesa_monstros for all to authenticated
  using (public.mesa_sou_mestre(campanha_id)) with check (public.mesa_sou_mestre(campanha_id));
grant select, insert, update, delete on public.mesa_monstros to authenticated;

-- =====================================================================
-- DESFAZER (só se quiser remover a mesa; apaga mapas e tokens!)
-- Copie, tire os "-- " do começo das linhas e rode.
-- =====================================================================
-- drop table if exists public.mesa_monstros;
-- drop table if exists public.mesa_tokens;
-- drop table if exists public.mesa_mapas;
-- drop function if exists public.mesa_participa(text);
-- drop function if exists public.mesa_sou_mestre(text);
-- drop function if exists public.mesa_meu_id();
-- drop policy if exists mesa_mapas_enviar        on storage.objects;
-- drop policy if exists mesa_mapas_apagar_imagem on storage.objects;
-- (as imagens: apague o bucket "mesa-mapas" pelo painel, em Storage)

-- Um jogador (não mestre) só pode ter UMA peça na mesa da campanha.
create or replace function public.mesa_limite_peca_jogador() returns trigger
language plpgsql security definer set search_path to 'public' as $$
begin
  if not public.mesa_sou_mestre(new.campanha_id) then
    if exists (select 1 from public.mesa_tokens t where t.campanha_id = new.campanha_id and t.dono = new.dono) then
      raise exception 'Cada jogador pode ter só uma peça na mesa. Remova a atual para colocar outra.';
    end if;
  end if;
  return new;
end; $$;
drop trigger if exists mesa_limite_peca_jogador on public.mesa_tokens;
create trigger mesa_limite_peca_jogador before insert on public.mesa_tokens
  for each row execute function public.mesa_limite_peca_jogador();
