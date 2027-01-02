-- Meydan: hocanın başlattığı, kodla girilen canlı oyunlar. Oyunu sunucu
-- yürütür; telefon yalnız live_games satırını dinler ve live_view çağırır.
-- Doğru cevap, kelime ve casus live_games'e yazılmaz: o satır yayınlanır.

-- 1) Tablolar ------------------------------------------------------------------

create table public.live_games (
  id uuid primary key default gen_random_uuid(),
  medrese_id uuid not null references public.medreses on delete cascade,
  kind text not null check (kind in ('yarisma', 'son_kandil', 'casus')),
  code text not null,
  host_id uuid not null references public.profiles on delete cascade,
  host_plays boolean not null,
  seconds int not null,
  rounds int not null,
  phase text not null default 'lobby' check (phase in (
    'lobby', 'countdown', 'question', 'reveal', 'secret', 'clue', 'discuss',
    'vote', 'guess', 'result', 'podium'
  )),
  round int not null default 0,
  -- Casus: konuşanın sırası, 1'den başlar; ipucu adımı dışında 0.
  speaker int not null default 0,
  phase_ends_at timestamptz,
  held boolean not null default false,
  class_wins int not null default 0,
  spy_wins int not null default 0,
  -- Son kandil: elenenlerin biriken doğruları.
  support int not null default 0,
  -- Katılma ve çıkmada artar ki lobi canlı yenilensin.
  rev int not null default 0,
  created_at timestamptz not null default now(),
  ended_at timestamptz
);

create unique index live_games_open_code on public.live_games (code) where ended_at is null;
create unique index live_games_open_host on public.live_games (host_id) where ended_at is null;
create index on public.live_games (medrese_id);

create table public.live_players (
  game_id uuid not null references public.live_games on delete cascade,
  user_id uuid not null references public.profiles on delete cascade,
  joined_at timestamptz not null default now(),
  score int not null default 0,
  correct int not null default 0,
  -- Doğru cevapların toplam süresi; eşitliği bozar.
  ms bigint not null default 0,
  lights int not null default 3,
  supported boolean not null default false,
  out_round int,
  spoken int not null default 0,
  left_at timestamptz,
  kicked boolean not null default false,
  primary key (game_id, user_id)
);

create index on public.live_players (user_id);

create table public.live_rounds (
  game_id uuid not null references public.live_games on delete cascade,
  n int not null,
  content jsonb not null,
  options jsonb not null,
  spy_id uuid,
  speakers uuid[] not null default '{}',
  -- destek: Son kandil'de bu turda elenenlerin desteği kandil yaktı.
  outcome text check (outcome in ('sinif', 'casus', 'iptal', 'destek')),
  primary key (game_id, n)
);

create table public.live_answers (
  game_id uuid not null references public.live_games on delete cascade,
  n int not null,
  user_id uuid not null references public.profiles on delete cascade,
  choice text not null,
  ms int not null default 0,
  correct boolean not null default false,
  points int not null default 0,
  primary key (game_id, n, user_id)
);

create index on public.live_answers (user_id);

create table public.live_consents (
  user_id uuid primary key references public.profiles on delete cascade,
  version int not null,
  given_at timestamptz not null default now()
);

alter table public.live_games enable row level security;
alter table public.live_players enable row level security;
alter table public.live_rounds enable row level security;
alter table public.live_answers enable row level security;
alter table public.live_consents enable row level security;

revoke all on
  public.live_games, public.live_players, public.live_rounds,
  public.live_answers, public.live_consents
from anon, authenticated;
grant select on public.live_games to authenticated;

-- 2) Yardımcılar ---------------------------------------------------------------

create function public.is_live_host(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.live_games
    where id = g and host_id = auth.uid() and public.is_staff(medrese_id)
  )
$$;

create function public.in_live_game(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.is_live_host(g) or exists (
    select 1 from public.live_players p
    join public.live_games x on x.id = p.game_id
    where p.game_id = g and p.user_id = auth.uid() and p.left_at is null
      and public.my_role(x.medrese_id) is not null
  )
$$;

create policy "live_games: players read" on public.live_games
for select to authenticated using (public.in_live_game(id));

alter publication supabase_realtime add table public.live_games;

-- Oyuna yazan herkes önce satırı kilitler: aynı anda gelen iki istek sıraya girer.
create function public.live_lock(g uuid, host_only boolean) returns public.live_games
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
begin
  select * into x from public.live_games where id = g for update;
  if x.id is null or not public.in_live_game(g) then
    raise exception 'live game not found';
  end if;
  if host_only and not public.is_live_host(g) then
    raise exception 'not allowed';
  end if;
  return x;
end $$;

-- Hâlâ oyunda olanlar. Kürsü açıldıktan sonra çıkan, sonuçta sayılmaya devam eder.
create function public.live_active(g uuid) returns setof public.live_players
language sql stable security definer set search_path = '' as $$
  select p.* from public.live_players p
  join public.live_games x on x.id = p.game_id
  where p.game_id = g and (p.left_at is null or p.left_at >= x.ended_at)
$$;

create function public.live_name(u uuid) returns text
language sql stable security definer set search_path = '' as $$
  select full_name from public.profiles where id = u
$$;

create function public.live_enter(g uuid, p text, secs int) returns void
language sql security definer set search_path = '' as $$
  update public.live_games set phase = p, held = false,
    phase_ends_at = now() + make_interval(secs => secs),
    ended_at = case when p = 'podium' then now() end
  where id = g
$$;

-- Dizi, her öğesi boş olmayan ve en çok 300 karakterlik metin, hepsi farklı.
create function public.live_texts_ok(list jsonb, count int) returns boolean
language sql immutable set search_path = '' as $$
  select case when jsonb_typeof(list) is distinct from 'array' then false
    else jsonb_array_length(list) = count
      and (select count(distinct e #>> '{}') = count
        and bool_and(jsonb_typeof(e) = 'string'
          and length(trim(e #>> '{}')) between 1 and 300)
        from jsonb_array_elements(list) e)
    end
$$;

-- 3) Rıza ----------------------------------------------------------------------

create function public.live_consent_version() returns int
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select version from public.live_consents where user_id = auth.uid()), 0)
$$;

create function public.give_live_consent(v int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if v is distinct from 1 then
    raise exception 'unknown consent version';
  end if;
  insert into public.live_consents (user_id, version) values (auth.uid(), v)
  on conflict (user_id) do update set version = v, given_at = now();
end $$;

-- Casus dini veri tutmaz, orada kalınır. Çıkarılan kişinin satırı yalnız
-- sıfırlanır; silinse rızayı yenileyip geri girerdi.
create function public.revoke_live_consent() returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  g uuid;
begin
  delete from public.live_consents where user_id = me;
  for g in
    select x.id from public.live_games x
    join public.live_players p on p.game_id = x.id and p.user_id = me
    where x.kind <> 'casus' order by x.id for update of x
  loop
    delete from public.live_answers where game_id = g and user_id = me;
    delete from public.live_players where game_id = g and user_id = me and not kicked;
    update public.live_players
    set score = 0, correct = 0, ms = 0, lights = 3, supported = false, out_round = null
    where game_id = g and user_id = me;
    update public.live_games set rev = rev + 1 where id = g;
  end loop;
end $$;

-- 4) Açma ve katılma -----------------------------------------------------------

create function public.create_live_game(
  m uuid, kind text, plays boolean, seconds int, content jsonb
) returns uuid
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  quiz boolean := kind in ('yarisma', 'son_kandil');
  total int;
  e jsonb;
  g uuid;
  hit text;
  letters constant text := 'ABCDEFGHJKMNPRSTUVYZ23456789';
begin
  if not public.is_staff(m) then
    raise exception 'not allowed';
  end if;
  if plays is null or jsonb_typeof(content) is distinct from 'array'
    or kind is null or kind not in ('yarisma', 'son_kandil', 'casus') then
    raise exception 'bad content';
  end if;
  total := jsonb_array_length(content);
  if not (case kind
      when 'yarisma' then total in (10, 15, 20)
      when 'son_kandil' then total = 20
      else total in (1, 3, 5) end)
    or (quiz and (seconds is null or seconds not in (10, 20, 30))) then
    raise exception 'bad content';
  end if;
  for e in select value from jsonb_array_elements(content) loop
    if quiz then
      if jsonb_typeof(e -> 'wrong') is distinct from 'array'
        or not public.live_texts_ok((e -> 'wrong') || jsonb_build_array(e -> 'answer'), 4)
        or not public.live_texts_ok(jsonb_build_array(e -> 'text'), 1)
        or not public.live_texts_ok(jsonb_build_array(e -> 'why'), 1) then
        raise exception 'bad content';
      end if;
    elsif jsonb_typeof(e -> 'decoys') is distinct from 'array'
      or not public.live_texts_ok((e -> 'decoys') || jsonb_build_array(e -> 'word'), 6)
      or not public.live_texts_ok(jsonb_build_array(e -> 'topic'), 1) then
      raise exception 'bad content';
    end if;
  end loop;
  if quiz and plays and public.live_consent_version() < 1 then
    raise exception 'live consent required';
  end if;

  loop
    begin
      insert into public.live_games (medrese_id, kind, code, host_id, host_plays, seconds, rounds)
      values (
        m, kind,
        (select string_agg(substr(letters, 1 + floor(random() * length(letters))::int, 1), '')
         from generate_series(1, 5)),
        auth.uid(), plays, case when quiz then seconds else 0 end, total
      ) returning id into g;
      exit;
    exception when unique_violation then
      get stacked diagnostics hit = constraint_name;
      if hit = 'live_games_open_host' then
        raise exception 'live game open';
      end if;
    end;
  end loop;

  insert into public.live_rounds (game_id, n, content, options)
  select g, i,
    case when quiz
      then jsonb_build_object('text', c -> 'text', 'answer', c -> 'answer', 'why', c -> 'why')
      else jsonb_build_object('topic', c -> 'topic', 'word', c -> 'word') end,
    (select jsonb_agg(o order by random()) from jsonb_array_elements(
      case when quiz then (c -> 'wrong') || jsonb_build_array(c -> 'answer')
        else (c -> 'decoys') || jsonb_build_array(c -> 'word') end) o)
  from jsonb_array_elements(content) with ordinality as t(c, i);
  if plays then
    insert into public.live_players (game_id, user_id) values (g, auth.uid());
  end if;
  return g;
end $$;

-- Yanlış kod, başka medrese, bitmiş oyun ve çıkarılmış kişi aynı hatayı alır.
create function public.join_live_game(code text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
  p public.live_players;
begin
  select * into x from public.live_games
  where live_games.code = upper(regexp_replace(join_live_game.code, '\s', '', 'g'))
    and ended_at is null
  for update;
  if x.id is null or public.my_role(x.medrese_id) is null then
    raise exception 'live game not found';
  end if;
  select * into p from public.live_players where game_id = x.id and user_id = auth.uid();
  if p.kicked then
    raise exception 'live game not found';
  end if;
  if (p.user_id is not null and p.left_at is null) or public.is_live_host(x.id) then
    return x.id;
  end if;
  if x.kind = 'son_kandil' and x.phase <> 'lobby' then
    raise exception 'live game started';
  end if;
  if x.kind <> 'casus' and public.live_consent_version() < 1 then
    raise exception 'live consent required';
  end if;
  insert into public.live_players (game_id, user_id) values (x.id, auth.uid())
  on conflict (game_id, user_id) do update set left_at = null, joined_at = now();
  update public.live_games set rev = rev + 1 where id = x.id;
  return x.id;
end $$;

create function public.my_live_game() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.live_games
  where public.in_live_game(id)
  order by (ended_at is null) desc, coalesce(ended_at, created_at) desc
  limit 1
$$;

-- 5) Çıkma ve çıkarma ------------------------------------------------------------

create function public.live_drop(g uuid, u uuid, kick boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.live_players set left_at = now(), kicked = kick
  where game_id = g and user_id = u and left_at is null;
  if not found then
    return;
  end if;
  update public.live_games set rev = rev + 1 where id = g;
  if (select kind from public.live_games where id = g) = 'casus' then
    perform public.live_casus_left(g, u);
  end if;
end $$;

-- Hoca yalnız ekrandan çıkar; oyun onsuz da sürer.
create function public.leave_live_game(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.live_lock(g, false);
  if not public.is_live_host(g) then
    perform public.live_drop(g, auth.uid(), false);
  end if;
end $$;

create function public.kick_live_player(g uuid, u uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, true);
begin
  if u = x.host_id or x.phase = 'podium' then
    raise exception 'not allowed';
  end if;
  perform public.live_drop(g, u, true);
end $$;

-- Medreseden ayrılan açık oyunlardan düşer; hocaysa açık oyunu silinir.
create function public.leave_medrese_games() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  g uuid;
begin
  delete from public.live_games
  where medrese_id = old.medrese_id and host_id = old.user_id and ended_at is null;
  for g in
    select id from public.live_games
    where medrese_id = old.medrese_id and ended_at is null order by id for update
  loop
    perform public.live_drop(g, old.user_id, false);
  end loop;
  return old;
end $$;

create trigger on_member_removed_live
after delete on public.medrese_members
for each row execute function public.leave_medrese_games();

-- 6) Oyunun yürümesi --------------------------------------------------------------

create function public.start_live_game(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, true);
begin
  if x.phase <> 'lobby' then
    return;
  end if;
  if (select count(*) from public.live_active(g))
    < (case x.kind when 'yarisma' then 2 when 'son_kandil' then 3 else 4 end) then
    raise exception 'not enough players';
  end if;
  perform public.live_enter(g, 'countdown', 3);
end $$;

create function public.live_answer(g uuid, r int, choice text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, false);
begin
  if not exists (
    select 1 from public.live_players
    where game_id = g and user_id = auth.uid() and left_at is null
  ) then
    raise exception 'not allowed';
  end if;
  if x.round is distinct from r or x.phase not in ('question', 'vote', 'guess')
    or now() > x.phase_ends_at + interval '1 second' then
    raise exception 'answer closed';
  end if;
  if x.kind = 'casus' then
    perform public.live_casus_answer(g, choice);
  else
    perform public.live_quiz_answer(g, choice);
  end if;
end $$;

-- Süre dolunca odadaki herhangi bir telefon ister. Adım çoktan geçtiyse ya da
-- süre dolmadıysa bir şey olmaz; böylece aynı istek iki kez ilerletmez.
create function public.live_advance(g uuid, r int, p text, s int) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, false);
  early boolean;
begin
  if (x.round, x.phase, x.speaker) is distinct from (r, p, s)
    or x.phase in ('lobby', 'podium') then
    return;
  end if;
  -- Soru ve oylamayı hoca da erken kapatamaz: cevaplamayan yanlış sayılırdı.
  early := (x.phase in ('reveal', 'discuss', 'result') and public.is_live_host(g))
    or (x.phase = 'clue' and exists (
      select 1 from public.live_rounds
      where game_id = g and n = x.round and speakers[x.speaker] = auth.uid()));
  if not early and now() < x.phase_ends_at + (case
      when x.phase in ('question', 'vote', 'guess') then interval '1 second'
      else interval '0' end) then
    return;
  end if;
  if x.kind = 'casus' then
    if x.phase = 'countdown' then
      perform public.live_casus_begin(g);
    else
      perform public.live_casus_step(g);
    end if;
  elsif x.phase = 'countdown' then
    perform public.live_quiz_begin(g);
  else
    perform public.live_quiz_step(g);
  end if;
end $$;

create function public.hold_live_game(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, true);
begin
  -- Yeniden basmak süreyi uzatmaz: bekletme en çok 5 dakikadır.
  if x.phase in ('reveal', 'result') and not x.held then
    update public.live_games
    set held = true, phase_ends_at = now() + interval '300 seconds'
    where id = g;
  end if;
end $$;

-- Süren tur sayılmaz: yarışmada cevapları silinir, Casus'ta tur iptal olur.
create function public.finish_live_game(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, true);
begin
  if x.phase = 'lobby' then
    raise exception 'not allowed';
  elsif x.phase = 'podium' then
    return;
  end if;
  if x.phase = 'question' then
    delete from public.live_answers where game_id = g and n = x.round;
    update public.live_games set round = round - 1 where id = g;
  elsif x.kind = 'casus' then
    update public.live_rounds set outcome = 'iptal'
    where game_id = g and n = x.round and outcome is null;
  end if;
  perform public.live_enter(g, 'podium', null);
end $$;

create function public.close_live_game(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games := public.live_lock(g, true);
begin
  if x.phase not in ('lobby', 'podium') then
    raise exception 'not allowed';
  end if;
  delete from public.live_games where id = g;
end $$;

-- 7) Görünüm ------------------------------------------------------------------------

-- Tek an görüntüsü (stable): adım ile içerik aynı andan okunur.
create function public.live_view(g uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  x public.live_games;
  host boolean := public.is_live_host(g);
  v jsonb;
begin
  select * into x from public.live_games where id = g;
  if x.id is null or not public.in_live_game(g) then
    raise exception 'live game not found';
  end if;
  v := jsonb_build_object(
    'id', x.id, 'kind', x.kind, 'code', x.code, 'phase', x.phase,
    'round', x.round, 'rounds', x.rounds, 'speaker', x.speaker,
    'seconds', x.seconds, 'held', x.held, 'ends_at', x.phase_ends_at,
    'now', now(), 'me', auth.uid(), 'is_host', host,
    'plays', exists (
      select 1 from public.live_players
      where game_id = g and user_id = auth.uid() and left_at is null),
    'player_count', (select count(*) from public.live_active(g))
  );
  if x.phase = 'lobby' then
    v := v || jsonb_build_object('names', coalesce((
      select jsonb_agg(public.live_name(user_id) order by joined_at, user_id)
      from public.live_active(g)), '[]'));
    if host then
      v := v || jsonb_build_object('players', coalesce((
        select jsonb_agg(jsonb_build_object('id', user_id, 'name', public.live_name(user_id))
          order by joined_at, user_id)
        from public.live_active(g)), '[]'));
    end if;
  elsif x.phase <> 'countdown' and x.kind = 'casus' then
    v := v || public.live_casus_view(g);
  elsif x.phase <> 'countdown' then
    v := v || public.live_quiz_view(g);
  end if;
  return v;
end $$;

-- 8) Temizlik -------------------------------------------------------------------------

-- Görev 10 dakikada bir çalışır; sınırlar aydınlatma metnindeki 1 ve 4 saatin
-- içinde kalsın diye 15'er dakika erkendir.
create function public.purge_live_games() returns void
language sql security definer set search_path = '' as $$
  delete from public.live_games
  where ended_at < now() - interval '45 minutes'
    or created_at < now() - interval '3 hours 45 minutes'
$$;

select cron.schedule('purge-live-games', '*/10 * * * *', 'select public.purge_live_games()');

-- 9) Yetkiler ---------------------------------------------------------------------------

revoke execute on function
  public.is_live_host(uuid),
  public.in_live_game(uuid),
  public.live_lock(uuid, boolean),
  public.live_active(uuid),
  public.live_name(uuid),
  public.live_enter(uuid, text, int),
  public.live_texts_ok(jsonb, int),
  public.live_consent_version(),
  public.give_live_consent(int),
  public.revoke_live_consent(),
  public.create_live_game(uuid, text, boolean, int, jsonb),
  public.join_live_game(text),
  public.my_live_game(),
  public.live_drop(uuid, uuid, boolean),
  public.leave_live_game(uuid),
  public.kick_live_player(uuid, uuid),
  public.leave_medrese_games(),
  public.start_live_game(uuid),
  public.live_answer(uuid, int, text),
  public.live_advance(uuid, int, text, int),
  public.hold_live_game(uuid),
  public.finish_live_game(uuid),
  public.close_live_game(uuid),
  public.live_view(uuid),
  public.purge_live_games()
from public, anon, authenticated;
-- in_live_game RLS kuralında çağrıldığı için okuyan da çalıştırabilmeli.
grant execute on function
  public.in_live_game(uuid),
  public.live_consent_version(),
  public.give_live_consent(int),
  public.revoke_live_consent(),
  public.create_live_game(uuid, text, boolean, int, jsonb),
  public.join_live_game(text),
  public.my_live_game(),
  public.leave_live_game(uuid),
  public.kick_live_player(uuid, uuid),
  public.start_live_game(uuid),
  public.live_answer(uuid, int, text),
  public.live_advance(uuid, int, text, int),
  public.hold_live_game(uuid),
  public.finish_live_game(uuid),
  public.close_live_game(uuid),
  public.live_view(uuid)
to authenticated;
