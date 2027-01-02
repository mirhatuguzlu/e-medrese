-- Meydan: Casus kuralları. Hepsi iç fonksiyondur; oyun satırı live_core'daki
-- çağıran tarafından kilitlenmiş gelir.

-- Tur sonucunu yazar, kazanana ekler ve sonuç adımını açar.
create function public.live_casus_end(g uuid, result text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.live_rounds set outcome = result
  where game_id = g and n = (select round from public.live_games where id = g);
  update public.live_games set speaker = 0,
    class_wins = class_wins + (result = 'sinif')::int,
    spy_wins = spy_wins + (result = 'casus')::int
  where id = g;
  perform public.live_enter(g, 'result', 10);
end $$;

-- Süren turda sayılanlar: tur başladıktan sonra katılan sonrakini bekler.
create function public.live_casus_party(g uuid) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select p.user_id from public.live_active(g) p
  join public.live_games x on x.id = p.game_id
  join public.live_rounds r on r.game_id = x.id and r.n = x.round
  where p.joined_at <= (r.content ->> 'started_at')::timestamptz
$$;

create function public.live_casus_begin(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
  chosen uuid[];
begin
  select * into x from public.live_games where id = g;
  if x.round >= x.rounds or (select count(*) from public.live_active(g)) < 4 then
    perform public.live_enter(g, 'podium', null);
    return;
  end if;
  -- Önce az konuşmuş olanlar; seçilenlerin sırası ayrıca karıştırılır.
  select array_agg(user_id order by random()) into chosen from (
    select user_id from public.live_active(g) order by spoken, random() limit 10
  ) s;
  update public.live_players set spoken = spoken + 1
  where game_id = g and user_id = any(chosen);
  update public.live_rounds
  set speakers = chosen,
    spy_id = chosen[1 + floor(random() * array_length(chosen, 1))::int],
    content = content || jsonb_build_object('started_at', now())
  where game_id = g and n = x.round + 1;
  update public.live_games set round = round + 1, speaker = 0 where id = g;
  perform public.live_enter(g, 'secret', 10);
end $$;

create function public.live_casus_step(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
  r public.live_rounds;
  turn int;
  caught boolean;
begin
  select * into x from public.live_games where id = g;
  select * into r from public.live_rounds where game_id = g and n = x.round;
  if x.phase in ('secret', 'clue') then
    -- Çıkan konuşmacının sırası atlanır.
    select min(i) into turn
    from unnest(r.speakers) with ordinality as t(u, i)
    join public.live_active(g) p on p.user_id = t.u
    where i > x.speaker;
    update public.live_games set speaker = coalesce(turn, 0) where id = g;
    if turn is null then
      perform public.live_enter(g, 'discuss', 60);
    else
      perform public.live_enter(g, 'clue', 20);
    end if;
  elsif x.phase = 'discuss' then
    perform public.live_enter(g, 'vote', 20);
  elsif x.phase = 'vote' then
    -- En çok oyu tek başına casus almalı.
    with votes as (
      select a.choice, count(*) as c from public.live_answers a
      join public.live_active(g) p on p.user_id = a.user_id
      where a.game_id = g and a.n = x.round group by a.choice
    )
    select count(*) = 1 and bool_and(choice = r.spy_id::text) into caught
    from votes where c = (select max(c) from votes);
    if caught then
      perform public.live_enter(g, 'guess', 15);
    else
      perform public.live_casus_end(g, 'casus');
    end if;
  elsif x.phase = 'guess' then
    perform public.live_casus_end(g, 'sinif');
  else
    perform public.live_casus_begin(g);
  end if;
end $$;

create function public.live_casus_answer(g uuid, choice text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  x public.live_games;
  r public.live_rounds;
begin
  select * into x from public.live_games where id = g;
  select * into r from public.live_rounds where game_id = g and n = x.round;
  if x.phase = 'guess' then
    if me <> r.spy_id then
      raise exception 'not allowed';
    end if;
    if choice is null or not r.options ? choice then
      raise exception 'bad content';
    end if;
    perform public.live_casus_end(
      g, case when choice = r.content ->> 'word' then 'casus' else 'sinif' end);
    return;
  end if;

  if not exists (select 1 from public.live_casus_party(g) u where u = me) then
    raise exception 'not allowed';
  end if;
  if choice is null or choice = me::text or not exists (
    select 1 from unnest(r.speakers) u
    join public.live_active(g) p on p.user_id = u
    where u::text = choice
  ) then
    raise exception 'bad content';
  end if;
  insert into public.live_answers (game_id, n, user_id, choice)
  values (g, x.round, me, choice) on conflict do nothing;
  if not exists (
    select 1 from public.live_casus_party(g) u
    where not exists (
      select 1 from public.live_answers a
      where a.game_id = g and a.n = x.round and a.user_id = u)
  ) then
    perform public.live_casus_step(g);
  end if;
end $$;

-- Biri çıkınca: casus gittiyse ya da konuşan 3'ten azsa tur, 4 kişi kalmadıysa
-- oyun biter. Sonuç ekranı kesilmez.
create function public.live_casus_left(g uuid, u uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
  r public.live_rounds;
begin
  select * into x from public.live_games where id = g;
  if x.phase in ('lobby', 'countdown', 'result', 'podium') then
    return;
  end if;
  select * into r from public.live_rounds where game_id = g and n = x.round;
  if (select count(*) from public.live_active(g)) < 4 then
    perform public.live_casus_end(g, 'iptal');
    perform public.live_enter(g, 'podium', null);
  elsif u = r.spy_id or (
    select count(*) from public.live_active(g) where user_id = any(r.speakers)) < 3 then
    perform public.live_casus_end(g, 'iptal');
  elsif x.phase = 'clue' and r.speakers[x.speaker] = u then
    perform public.live_casus_step(g);
  end if;
end $$;

create function public.live_casus_view(g uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  x public.live_games;
  r public.live_rounds;
  manages boolean;
  open boolean;
  spy boolean;
  v jsonb;
begin
  select * into x from public.live_games where id = g;
  select * into r from public.live_rounds where game_id = g and n = x.round;
  manages := public.is_live_host(g) and not x.host_plays;
  open := x.phase in ('result', 'podium');
  spy := me is not distinct from r.spy_id;

  v := jsonb_build_object(
    'class_wins', x.class_wins, 'spy_wins', x.spy_wins,
    'speakers', coalesce((
      select jsonb_agg(jsonb_build_object('id', u, 'name', public.live_name(u)) order by i)
      from unnest(r.speakers) with ordinality as t(u, i)), '[]'),
    'my_choice', (select choice from public.live_answers
      where game_id = g and n = x.round and user_id = me and x.phase <> 'guess')
  );
  -- Hoca oyun sürerken de birini çıkarabilsin.
  if public.is_live_host(g) and x.phase <> 'podium' then
    v := v || jsonb_build_object('players', (
      select jsonb_agg(jsonb_build_object('id', user_id, 'name', public.live_name(user_id))
        order by public.live_name(user_id), user_id)
      from public.live_active(g)));
  end if;
  if not manages and not open
    and not exists (select 1 from public.live_casus_party(g) u where u = me) then
    return v || jsonb_build_object('waiting', true);
  end if;
  v := v || jsonb_build_object('topic', r.content ->> 'topic', 'i_am_spy', spy);
  if manages or open or not spy then
    v := v || jsonb_build_object('word', r.content ->> 'word');
  end if;
  if manages or open then
    v := v || jsonb_build_object('spy_name', public.live_name(r.spy_id));
  end if;
  if open then
    v := v || jsonb_build_object('outcome', r.outcome);
  end if;
  if x.phase = 'guess' and spy then
    v := v || jsonb_build_object('guess_options', r.options);
  end if;
  if manages then
    v := v || jsonb_build_object('votes', coalesce((
      select jsonb_agg(jsonb_build_object(
          'voter', public.live_name(user_id), 'target', public.live_name(choice::uuid))
        order by public.live_name(user_id), user_id)
      from public.live_answers where game_id = g and n = x.round), '[]'));
  end if;
  return v;
end $$;

revoke execute on function
  public.live_casus_end(uuid, text),
  public.live_casus_party(uuid),
  public.live_casus_begin(uuid),
  public.live_casus_step(uuid),
  public.live_casus_answer(uuid, text),
  public.live_casus_left(uuid, uuid),
  public.live_casus_view(uuid)
from public, anon, authenticated;
