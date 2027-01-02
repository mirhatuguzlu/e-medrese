begin;
set local role postgres;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

-- 01 hoca, 02-13 öğrenci
insert into auth.users (id, email)
select ('00000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, 'c-' || n || '@test.com' from generate_series(1, 13) n;
update profiles set full_name = 'Kişi ' || right(id::text, 2) where id in (select id from auth.users where email like 'c-%@test.com');

create function pg_temp.uid(n int) returns uuid language sql as $$ select ('00000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid $$;
create function pg_temp.as_user(u uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.login(n int) returns void language sql as $$ select pg_temp.as_user(pg_temp.uid(n)) $$;
create function pg_temp.m() returns uuid language sql as $$ select '71000000-0000-0000-0000-000000000003'::uuid $$;
create function pg_temp.g() returns uuid language sql as $$ select current_setting('t.g')::uuid $$;
create function pg_temp.spy_content(n int) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('topic', 'Yemek', 'word', 'pilav', 'decoys', jsonb_build_array('a', 'b', 'c', 'd', 'e'))) from generate_series(1, n) i
$$;
-- Süren turun gizli satırı; yalnız testte.
create function pg_temp.r() returns live_rounds language sql security definer as $$
  select r.* from public.live_rounds r join public.live_games g on g.id = r.game_id and g.round = r.n
  where g.id = current_setting('t.g')::uuid
$$;
create function pg_temp.phase() returns text language sql security definer as $$
  select phase from public.live_games where id = current_setting('t.g')::uuid
$$;
create function pg_temp.expire() returns void language sql security definer as $$
  update public.live_games set phase_ends_at = now() - interval '2 seconds' where id = current_setting('t.g')::uuid
$$;
create function pg_temp.view_as(u uuid) returns jsonb language plpgsql as $$
begin perform pg_temp.as_user(u); return live_view(pg_temp.g()); end $$;
create function pg_temp.ask() returns void language plpgsql as $$
declare x live_games;
begin
  select * into x from live_games where id = pg_temp.g();
  perform live_advance(x.id, x.round, x.phase, x.speaker);
end $$;
create function pg_temp.next() returns text language plpgsql as $$
begin perform pg_temp.login(1); perform pg_temp.expire(); perform pg_temp.ask(); return pg_temp.phase(); end $$;
create function pg_temp.until(p text) returns void language plpgsql as $$
begin
  for i in 1..40 loop exit when pg_temp.phase() = p; perform pg_temp.next(); end loop;
  if pg_temp.phase() <> p then raise exception 'adım gelmedi: %', p; end if;
end $$;
create function pg_temp.vote(voter uuid, target uuid) returns void language plpgsql as $$
begin
  perform pg_temp.as_user(voter);
  perform live_answer(pg_temp.g(), (pg_temp.r()).n, target::text);
end $$;
-- Casus olmayan, hâlâ oyundaki i. konuşmacı.
create function pg_temp.innocent(i int) returns uuid language sql security definer as $$
  select u from (select u, row_number() over () k from unnest((pg_temp.r()).speakers) u where u <> (pg_temp.r()).spy_id and u in (select user_id from public.live_players where game_id = pg_temp.g() and left_at is null)) t where k = i
$$;
create function pg_temp.open(plays boolean, players int, n int) returns void language plpgsql as $$
declare code text;
begin
  perform pg_temp.login(1);
  perform set_config('t.g', create_live_game(pg_temp.m(), 'casus', plays, 0, pg_temp.spy_content(n))::text, true);
  code := live_view(pg_temp.g()) ->> 'code';
  perform set_config('t.code', code, true);
  for i in 2..players + 1 loop perform pg_temp.login(i); perform join_live_game(code); end loop;
  perform pg_temp.login(1);
  perform start_live_game(pg_temp.g());
  perform pg_temp.next();
end $$;
create function pg_temp.shut() returns void language plpgsql as $$
begin perform pg_temp.login(1); perform finish_live_game(pg_temp.g()); perform close_live_game(pg_temp.g()); end $$;

set local role authenticated;
select pg_temp.login(1);
insert into medreses (id, name) values (pg_temp.m(), 'Casus Medresesi');
select add_member_by_email(pg_temp.m(), 'c-' || n || '@test.com') from generate_series(2, 13) n;

-- 12 oyuncu: konuşmacılar ve sıra ---------------------------------------------------
select pg_temp.open(false, 12, 3);
select is(pg_temp.phase(), 'secret', 'gizli kartla başlar');
select is(array_length((pg_temp.r()).speakers, 1), 10, 'en çok 10 konuşmacı');
select ok((pg_temp.r()).spy_id = any((pg_temp.r()).speakers), 'casus konuşmacılardan biri');
select set_config('t.first', (pg_temp.r()).speakers::text, true);

select ok(not (pg_temp.view_as((pg_temp.r()).spy_id) ? 'word'), 'casus kelimeyi görmez');
select is(pg_temp.view_as((pg_temp.r()).spy_id) ->> 'i_am_spy', 'true', 'casus olduğunu bilir');
select is(pg_temp.view_as((pg_temp.r()).spy_id) ->> 'topic', 'Yemek', 'casus konuyu bilir');
select is(pg_temp.view_as(pg_temp.innocent(1)) ->> 'word', 'pilav', 'diğerleri kelimeyi görür');
select is(pg_temp.view_as(pg_temp.innocent(1)) ->> 'i_am_spy', 'false', 'casus değildir');
select ok(not (pg_temp.view_as(pg_temp.innocent(1)) ?| array['spy_name', 'votes', 'outcome', 'guess_options', 'top', 'players']), 'öğrenciye casus, oy ve sıralama gitmez');
select ok(pg_temp.view_as(pg_temp.uid(1)) ?& array['spy_name', 'word', 'votes'], 'yöneten hoca casusu ve kelimeyi görür');
select is(jsonb_array_length(pg_temp.view_as(pg_temp.uid(1)) -> 'speakers'), 10, 'konuşmacı listesi');

select is(pg_temp.next(), 'clue', 'karttan sonra ipucu');
select is((pg_temp.view_as(pg_temp.uid(1)) ->> 'speaker')::int, 1, 'ilk konuşmacı');
select pg_temp.as_user((pg_temp.r()).speakers[2]);
select pg_temp.ask();
select is((pg_temp.view_as(pg_temp.uid(1)) ->> 'speaker')::int, 1, 'başkası sırayı geçemez');
select pg_temp.ask();
select is((pg_temp.view_as(pg_temp.uid(1)) ->> 'speaker')::int, 1, 'hoca da ipucu sırasını geçemez');
select pg_temp.as_user((pg_temp.r()).speakers[1]);
select pg_temp.ask();
select is((pg_temp.view_as(pg_temp.uid(1)) ->> 'speaker')::int, 2, 'konuşan kendi sırasını geçer');
-- Sıradaki çıkınca atlanır.
select pg_temp.as_user((select u from unnest((pg_temp.r()).speakers) with ordinality t(u, i) where i between 3 and 4 and u <> (pg_temp.r()).spy_id order by i limit 1));
select leave_live_game(pg_temp.g());
select is(pg_temp.phase(), 'clue', 'bir konuşmacı çıkınca tur sürer');
select pg_temp.until('discuss');
select is((pg_temp.view_as(pg_temp.uid(1)) ->> 'speaker')::int, 0, 'tartışmada konuşan yok');
select pg_temp.as_user(pg_temp.innocent(1));
select pg_temp.ask();
select is(pg_temp.phase(), 'discuss', 'öğrenci tartışmayı bitiremez');
select pg_temp.login(1);
select pg_temp.ask();
select is(pg_temp.phase(), 'vote', 'hoca tartışmayı bitirir');

-- Oylama: eşitlikte casus kaçar
select throws_ok($$ select pg_temp.vote((pg_temp.r()).speakers[1], (pg_temp.r()).speakers[1]) $$, 'bad content', 'kendine oy yok');
select throws_ok($$ select pg_temp.vote((pg_temp.r()).speakers[1], pg_temp.uid(1)) $$, 'bad content', 'konuşmacı olmayana oy yok');
select throws_ok($$ select pg_temp.vote((pg_temp.r()).speakers[1], null) $$, 'bad content', 'boş oy yok');
select pg_temp.vote((pg_temp.r()).spy_id, pg_temp.innocent(1));
select pg_temp.vote(pg_temp.innocent(1), (pg_temp.r()).spy_id);
select is(pg_temp.view_as(pg_temp.innocent(1)) ->> 'my_choice', (pg_temp.r()).spy_id::text, 'kendi oyunu görür');
select is(jsonb_array_length(pg_temp.view_as(pg_temp.uid(1)) -> 'votes'), 2, 'hoca oyları görür');
select ok(not (pg_temp.view_as(pg_temp.innocent(2)) ? 'votes'), 'öğrenci oyları görmez');
select pg_temp.login(1);
select pg_temp.ask();
select is(pg_temp.phase(), 'vote', 'hoca oylamayı erken kapatamaz');
select is(pg_temp.next(), 'result', 'eşitlikte casus kaçar');
select is((pg_temp.r()).outcome, 'casus', 'tur casusun');
select is((pg_temp.view_as(pg_temp.innocent(1)) ->> 'spy_wins')::int, 1, 'casuslara yazılır');
select ok(pg_temp.view_as(pg_temp.innocent(2)) ?& array['spy_name', 'word', 'outcome'], 'sonuçta casus ve kelime açılır');
select ok(not (pg_temp.view_as(pg_temp.innocent(2)) ? 'votes'), 'sonuçta da oylar öğrenciye gitmez');

-- İkinci tur: konuşmamış iki kişi mutlaka konuşur
select is(pg_temp.next(), 'secret', 'ikinci tur');
select is((select count(*)::int from generate_series(2, 13) n
  where pg_temp.uid(n) <> all(current_setting('t.first')::uuid[]) and pg_temp.uid(n) = any((pg_temp.r()).speakers)), 2, 'önce konuşmamış olanlar');

-- Yakalanan casus: son şans
select pg_temp.until('vote');
select pg_temp.vote(pg_temp.innocent(1), (pg_temp.r()).spy_id);
select is(pg_temp.next(), 'guess', 'yakalanan casusa son şans');
select is(jsonb_array_length(pg_temp.view_as((pg_temp.r()).spy_id) -> 'guess_options'), 6, 'casus altı kelime görür');
select ok(not (pg_temp.view_as(pg_temp.innocent(1)) ? 'guess_options'), 'başkası görmez');
select throws_ok($$ select pg_temp.vote(pg_temp.innocent(1), null) $$, 'not allowed', 'başkası tahmin edemez');
select pg_temp.as_user((pg_temp.r()).spy_id);
select throws_ok($$ select live_answer(pg_temp.g(), 2, 'yok') $$, 'bad content', 'listede olmayan kelime');
select live_answer(pg_temp.g(), 2, 'pilav');
select is((pg_temp.r()).outcome, 'casus', 'kelimeyi bilen casus kazanır');
select is(pg_temp.phase(), 'result', 'tahminden sonra sonuç');

select pg_temp.until('vote');
select pg_temp.vote(pg_temp.innocent(1), (pg_temp.r()).spy_id);
select pg_temp.next();
select pg_temp.as_user((pg_temp.r()).spy_id);
select live_answer(pg_temp.g(), 3, 'a');
select is((pg_temp.r()).outcome, 'sinif', 'bilemezse sınıf kazanır');
select is(pg_temp.next(), 'podium', 'son turdan sonra kürsü');
select is(pg_temp.view_as(pg_temp.uid(1)) ->> 'class_wins', '1', 'sınıfın kazancı');
select is(pg_temp.view_as(pg_temp.uid(1)) ->> 'spy_wins', '2', 'casusların kazancı');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- Tahmin süresi dolar; hiç oy yok; herkes oy verince beklenmez -------------------------
select pg_temp.open(false, 4, 3);
select pg_temp.until('vote');
select pg_temp.vote(u, case when u = (pg_temp.r()).spy_id then pg_temp.innocent(1) else (pg_temp.r()).spy_id end)
from unnest((pg_temp.r()).speakers) u;
select is(pg_temp.phase(), 'guess', 'herkes oy verince beklenmez');
select is(pg_temp.view_as((pg_temp.r()).spy_id) ->> 'my_choice', null, 'oy vermiş casus yine de tahmin edebilir');
select is(pg_temp.next(), 'result', 'tahmin süresi dolar');
select is((pg_temp.r()).outcome, 'sinif', 'tahmin yoksa sınıf kazanır');
select pg_temp.next();
select pg_temp.until('vote');
select pg_temp.next();
select is((pg_temp.r()).outcome, 'casus', 'hiç oy yoksa casus kaçar');

-- Tur ortasında katılan: bu tur sayılmaz
select pg_temp.next();
set local role postgres;
update live_rounds set content = content || jsonb_build_object('started_at', now() - interval '1 minute') where game_id = pg_temp.g() and n = 3;
update live_players set joined_at = now() - interval '5 minutes' where game_id = pg_temp.g();
set local role authenticated;
select pg_temp.login(6);
select join_live_game(current_setting('t.code'));
select is(pg_temp.view_as(pg_temp.uid(6)) ->> 'waiting', 'true', 'sonraki turu bekler');
select ok(not (pg_temp.view_as(pg_temp.uid(6)) ? 'word'), 'kelimeyi görmez');
select pg_temp.until('vote');
select throws_ok($$ select pg_temp.vote(pg_temp.uid(6), (pg_temp.r()).speakers[1]) $$, 'not allowed', 'bu turda oy veremez');
select pg_temp.vote(u, case when u = (pg_temp.r()).spy_id then pg_temp.innocent(1) else (pg_temp.r()).spy_id end)
from unnest((pg_temp.r()).speakers) u;
select is(pg_temp.phase(), 'guess', 'bekleyenin oyu aranmaz');
select pg_temp.shut();

-- Çıkmalar ---------------------------------------------------------------------------
select pg_temp.open(false, 5, 3);
select pg_temp.until('clue');
select pg_temp.as_user((pg_temp.r()).spy_id);
select leave_live_game(pg_temp.g());
select is(pg_temp.phase(), 'result', 'casus çıkınca tur biter');
select is((pg_temp.r()).outcome, 'iptal', 'tur iptal');
select is((select class_wins + spy_wins from live_games where id = pg_temp.g()), 0, 'kimseye yazılmaz')
from (select pg_temp.login(1)) x;
select is(pg_temp.next(), 'secret', 'sonraki tur başlar');
-- Casusu hoca çıkarır: 3 kişi kalır, oyun biter.
select pg_temp.login(1);
select kick_live_player(pg_temp.g(), (pg_temp.r()).spy_id);
select is(pg_temp.phase(), 'podium', '4 kişinin altında biter');
select is((pg_temp.r()).outcome, 'iptal', 'yarım tur iptal');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- Sonuç ekranında 4'ün altına düşerse kürsüye sonuçtan sonra geçilir.
select pg_temp.open(false, 4, 3);
select pg_temp.until('result');
select pg_temp.as_user(pg_temp.innocent(1));
select leave_live_game(pg_temp.g());
select is(pg_temp.phase(), 'result', 'sonuç ekranı kesilmez');
select is(pg_temp.next(), 'podium', 'sonra biter');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- Oynayan hoca casusu göremez -----------------------------------------------------------
select pg_temp.open(true, 4, 1);
select ok(not (pg_temp.view_as(pg_temp.uid(1)) ?| array['spy_name', 'votes']), 'oynayan hoca casusu görmez');
select is((select count(*)::int from jsonb_array_elements(pg_temp.view_as(pg_temp.uid(1)) -> 'players') p where (select array_agg(k order by k) from jsonb_object_keys(p) k) = array['id', 'name']), 5, 'hoca çıkarabilmek için yalnız adları görür');
select pg_temp.until('result');
select ok(pg_temp.view_as(pg_temp.uid(1)) ? 'spy_name', 'sonuçta görür');
select ok(not (pg_temp.view_as(pg_temp.uid(1)) ? 'votes'), 'oynayan hoca oyları görmez');

select * from finish();
rollback;
