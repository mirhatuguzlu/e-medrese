-- Meydan: Canlı yarışma ve Son kandil kuralları. Hepsi iç fonksiyondur; oyun
-- satırı live_core'daki çağıran tarafından kilitlenmiş gelir.

create function public.live_quiz_begin(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
begin
  select * into x from public.live_games where id = g;
  if x.round >= x.rounds then
    perform public.live_enter(g, 'podium', null);
    return;
  end if;
  update public.live_games set round = round + 1 where id = g;
  perform public.live_enter(g, 'question', x.seconds);
end $$;

-- Puan ve kandil burada değil, soru kapanırken işlenir; yoksa öğrenci sonucu
-- süre dolmadan anlardı.
create function public.live_quiz_answer(g uuid, choice text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
  r public.live_rounds;
  remaining numeric;
  hit boolean;
begin
  select * into x from public.live_games where id = g;
  select * into r from public.live_rounds where game_id = g and n = x.round;
  if choice is null or not r.options ? choice then
    raise exception 'bad content';
  end if;
  remaining := least(x.seconds, greatest(0, extract(epoch from x.phase_ends_at - now())));
  hit := choice = r.content ->> 'answer';
  insert into public.live_answers (game_id, n, user_id, choice, ms, correct, points)
  values (
    g, x.round, auth.uid(), choice, round((x.seconds - remaining) * 1000), hit,
    case when hit then 500 + round(500 * remaining / x.seconds) else 0 end
  ) on conflict do nothing;
  if not exists (
    select 1 from public.live_active(g) p
    where not exists (
      select 1 from public.live_answers a
      where a.game_id = g and a.n = x.round and a.user_id = p.user_id)
  ) then
    perform public.live_quiz_step(g);
  end if;
end $$;

create function public.live_quiz_step(g uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.live_games;
  helped int;
begin
  select * into x from public.live_games where id = g;
  if x.phase = 'reveal' then
    perform public.live_quiz_begin(g);
    return;
  end if;

  update public.live_players p
  set score = p.score + a.points,
    correct = p.correct + a.correct::int,
    ms = p.ms + case when a.correct then a.ms else 0 end
  from public.live_answers a
  where p.game_id = g and a.game_id = g and a.n = x.round and a.user_id = p.user_id;

  if x.kind = 'son_kandil' then
    update public.live_players p
    set lights = lights - 1, out_round = case when lights = 1 then x.round end
    where p.game_id = g and p.left_at is null and p.out_round is null
      and not exists (
        select 1 from public.live_answers a
        where a.game_id = g and a.n = x.round and a.user_id = p.user_id and a.correct);
    if (select count(*) from public.live_active(g) where out_round is null) <= 1 then
      perform public.live_enter(g, 'podium', null);
      return;
    end if;
    -- Önceden elenenlerin doğruları kalanlara destek olur.
    update public.live_games set support = support + (
      select count(*) from public.live_active(g) p
      join public.live_answers a on a.game_id = g and a.n = x.round and a.user_id = p.user_id
      where a.correct and p.out_round < x.round
    ) where id = g returning support into helped;
    if helped >= 5 then
      update public.live_games set support = support - 5 where id = g;
      update public.live_players set lights = 2, supported = true
      where game_id = g and left_at is null and lights = 1 and not supported;
      if found then
        update public.live_rounds set outcome = 'destek' where game_id = g and n = x.round;
      end if;
    end if;
    if x.round >= x.rounds then
      perform public.live_enter(g, 'podium', null);
      return;
    end if;
  end if;
  perform public.live_enter(g, 'reveal', 8);
end $$;

-- Sıralama. Son kandil'de ayakta kalan varsa en çok kandilliler, yoksa en son
-- birlikte sönenler kazanır.
create function public.live_quiz_ranks(g uuid)
returns table (user_id uuid, place bigint, winner boolean)
language sql stable security definer set search_path = '' as $$
  with p as (
    select a.*, x.kind,
      coalesce(a.out_round, 1000) as stood,
      case when a.out_round is null then a.lights else 0 end as lit
    from public.live_active(g) a join public.live_games x on x.id = a.game_id
  ), w as (
    select p.*, p.kind = 'son_kandil'
      and (stood, lit) = (select q.stood, q.lit from p q order by q.stood desc, q.lit desc limit 1) as won
    from p
  )
  select w.user_id,
    row_number() over (order by
      case when w.kind = 'yarisma' then w.score else 0 end desc,
      case when w.kind = 'son_kandil' then w.stood else 0 end desc,
      case when w.kind = 'son_kandil' then w.lit else 0 end desc,
      w.correct desc, w.ms, w.user_id),
    w.won
  from w
$$;

create function public.live_quiz_view(g uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  host boolean := public.is_live_host(g);
  x public.live_games;
  r public.live_rounds;
  total int;
  open boolean;
  v jsonb;
begin
  select * into x from public.live_games where id = g;
  select * into r from public.live_rounds where game_id = g and n = x.round;
  select count(*) into total from public.live_active(g);
  open := x.phase in ('reveal', 'podium');

  v := jsonb_build_object(
    'question', r.content ->> 'text',
    'options', r.options,
    'my_choice', (select choice from public.live_answers
      where game_id = g and n = x.round and user_id = me),
    'my', (select jsonb_build_object('score', score, 'correct', correct,
        'lights', lights, 'out', out_round is not null)
      from public.live_active(g) where user_id = me)
  );
  if x.kind = 'son_kandil' then
    v := v || jsonb_build_object('standing',
      (select count(*) from public.live_active(g) where out_round is null));
  end if;
  if open then
    v := v || jsonb_build_object(
      'answer', r.content ->> 'answer',
      'why', r.content ->> 'why',
      'right_percent', (select round(100.0 * count(*) / nullif(total, 0))
        from public.live_active(g) p
        join public.live_answers a on a.game_id = g and a.n = x.round and a.user_id = p.user_id
        where a.correct),
      'support_given', r.outcome is not distinct from 'destek'
    );
  end if;
  -- Liste herkesi saymaz; yarışmada puansız kişi de yazmaz.
  if x.phase = 'podium' or (open and x.kind = 'yarisma') then
    v := v || jsonb_build_object('top', coalesce((
      select jsonb_agg(jsonb_build_object(
          'name', public.live_name(p.user_id),
          'score', case when x.kind = 'yarisma' then p.score else p.correct end,
          'winner', k.winner) order by k.place)
      from public.live_quiz_ranks(g) k
      join public.live_active(g) p on p.user_id = k.user_id
      where k.winner
        or (k.place <= least(3, total - 1) and (x.kind = 'son_kandil' or p.score > 0))
    ), '[]'));
  end if;
  if host and (open or not x.host_plays) then
    v := v || jsonb_build_object('players', coalesce((
      select jsonb_agg(jsonb_build_object(
          'id', p.user_id, 'name', public.live_name(p.user_id),
          'answered', a.user_id is not null, 'correct', a.correct, 'ms', a.ms,
          'score', p.score, 'lights', p.lights)
        order by case when x.phase = 'podium' then k.place end,
          public.live_name(p.user_id), p.user_id)
      from public.live_active(g) p
      join public.live_quiz_ranks(g) k on k.user_id = p.user_id
      left join public.live_answers a
        on a.game_id = g and a.n = x.round and a.user_id = p.user_id
    ), '[]'));
  end if;
  if host and x.phase = 'podium' then
    v := v || jsonb_build_object('hardest', (
      select jsonb_build_object('n', q.n, 'text', q.content ->> 'text',
        'right_percent', round(100.0 * c.hits / nullif(total, 0)))
      from public.live_rounds q
      cross join lateral (
        select count(*) as hits from public.live_answers a
        join public.live_active(g) p on p.user_id = a.user_id
        where a.game_id = g and a.n = q.n and a.correct
      ) c
      where q.game_id = g and q.n <= x.round
      order by c.hits, q.n limit 1
    ));
  end if;
  return v;
end $$;

revoke execute on function
  public.live_quiz_begin(uuid),
  public.live_quiz_answer(uuid, text),
  public.live_quiz_step(uuid),
  public.live_quiz_ranks(uuid),
  public.live_quiz_view(uuid)
from public, anon, authenticated;
