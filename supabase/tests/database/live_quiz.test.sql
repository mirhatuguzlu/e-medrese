begin;
set local role postgres;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

-- f1 hoca, f2-f6 öğrenci
insert into auth.users (id, email)
select ('00000000-0000-0000-0000-0000000000f' || n)::uuid, 'q-' || n || '@test.com' from generate_series(1, 6) n;
update profiles set full_name = 'Kişi ' || right(id::text, 1) where id::text like '00000000-0000-0000-0000-0000000000f_';
insert into live_consents (user_id, version)
select id, 1 from auth.users where email like 'q-%@test.com';

create function pg_temp.login(n int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000000f' || n, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.uid(n int) returns uuid language sql as $$ select ('00000000-0000-0000-0000-0000000000f' || n)::uuid $$;
create function pg_temp.m() returns uuid language sql as $$ select '71000000-0000-0000-0000-000000000002'::uuid $$;
create function pg_temp.g() returns uuid language sql as $$ select current_setting('t.g')::uuid $$;
create function pg_temp.quiz(n int) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('text', 'Soru ' || i, 'answer', 'doğru', 'wrong', jsonb_build_array('a', 'b', 'c'), 'why', 'çünkü')) from generate_series(1, n) i
$$;
-- Adımın bitişine kalan süreyi değiştirir; eksi: süre doldu.
create function pg_temp.left_secs(s int) returns void language sql security definer as $$
  update public.live_games set phase_ends_at = now() + make_interval(secs => s) where id = current_setting('t.g')::uuid
$$;
create function pg_temp.view(n int) returns jsonb language plpgsql as $$
begin perform pg_temp.login(n); return live_view(pg_temp.g()); end $$;
-- choice null: cevaplamaz.
create function pg_temp.ans(n int, choice text) returns void language plpgsql as $$
begin
  if choice is not null then
    perform pg_temp.login(n);
    perform live_answer(pg_temp.g(), (select round from live_games where id = pg_temp.g()), choice);
  end if;
end $$;
-- Süresi dolmuş gibi sonraki adımı ister.
create function pg_temp.next() returns text language plpgsql as $$
declare x live_games;
begin
  perform pg_temp.login(1);
  perform pg_temp.left_secs(-2);
  select * into x from live_games where id = pg_temp.g();
  perform live_advance(x.id, x.round, x.phase, x.speaker);
  return (select phase from live_games where id = x.id);
end $$;
-- f2..f6 cevaplarıyla bir tur: sorudayken cevaplar, turu kapatır, açıklamayı geçer.
create function pg_temp.turn(a text[]) returns text language plpgsql as $$
declare p text;
begin
  for i in 1..array_length(a, 1) loop perform pg_temp.ans(i + 1, a[i]); end loop;
  p := (select phase from live_games where id = pg_temp.g());
  if p = 'question' then p := pg_temp.next(); end if;
  return p;
end $$;
create function pg_temp.open(kind text, plays boolean, players int, n int) returns void language plpgsql as $$
declare code text;
begin
  perform pg_temp.login(1);
  perform set_config('t.g', create_live_game(pg_temp.m(), kind, plays, 20, pg_temp.quiz(n))::text, true);
  code := live_view(pg_temp.g()) ->> 'code';
  for i in 2..players + 1 loop perform pg_temp.login(i); perform join_live_game(code); end loop;
  perform pg_temp.login(1);
  perform start_live_game(pg_temp.g());
  perform pg_temp.next();
end $$;
create function pg_temp.shut() returns void language plpgsql as $$
begin perform pg_temp.login(1); perform finish_live_game(pg_temp.g()); perform close_live_game(pg_temp.g()); end $$;

set local role authenticated;
select pg_temp.login(1);
insert into medreses (id, name) values (pg_temp.m(), 'Yarışma Medresesi');
select add_member_by_email(pg_temp.m(), 'q-' || n || '@test.com') from generate_series(2, 6) n;

-- Canlı yarışma, 2 oyuncu, hoca yönetiyor ---------------------------------------
select pg_temp.open('yarisma', false, 2, 10);
select is(pg_temp.view(2) ->> 'phase', 'question', 'geri sayımdan sonra soru');
select is((pg_temp.view(2) ->> 'round')::int, 1, 'ilk soru');
select is(jsonb_array_length(pg_temp.view(2) -> 'options'), 4, 'dört şık');
select ok(not (pg_temp.view(2) ?| array['answer', 'why', 'players', 'top', 'right_percent']), 'öğrenci soruda cevabı ve listeyi görmez');
select ok(pg_temp.view(1) ? 'players', 'yöneten hoca soruda listeyi görür');

select throws_ok($$ select pg_temp.ans(2, 'başka') $$, 'bad content', 'şıklarda olmayan cevap');
select pg_temp.login(2);
select throws_ok($$ select live_answer(pg_temp.g(), 2, 'a') $$, 'answer closed', 'başka sorunun cevabı');
select pg_temp.login(1);
select throws_ok($$ select live_answer(pg_temp.g(), 1, 'a') $$, 'not allowed', 'oynamayan hoca cevaplamaz');

select pg_temp.left_secs(10);
select pg_temp.ans(2, 'doğru');
select is(pg_temp.view(2) ->> 'my_choice', 'doğru', 'seçimi görünür');
select is((pg_temp.view(2) -> 'my' ->> 'score')::int, 0, 'sonuç süre dolmadan anlaşılmaz');
select pg_temp.ans(2, 'a');
select is(pg_temp.view(2) ->> 'my_choice', 'doğru', 'ikinci cevap ilkini değiştirmez');
select pg_temp.login(1);
select live_advance(pg_temp.g(), 1, 'question', 0);
select is(pg_temp.view(1) ->> 'phase', 'question', 'hoca soruyu erken kapatamaz');
select pg_temp.left_secs(0);
select live_advance(pg_temp.g(), 1, 'question', 0);
select is(pg_temp.view(1) ->> 'phase', 'question', 'bir saniyelik pay beklenir');
select pg_temp.left_secs(-2);
select throws_ok($$ select pg_temp.ans(3, 'a') $$, 'answer closed', 'geç cevap alınmaz');
select pg_temp.left_secs(10);
select pg_temp.ans(3, 'a');
select is(pg_temp.view(2) ->> 'phase', 'reveal', 'son cevapla soru kapanır');
select is((pg_temp.view(2) -> 'my' ->> 'score')::int, 750, 'yarı sürede doğru 750');
select is((pg_temp.view(3) -> 'my' ->> 'score')::int, 0, 'yanlış 0');
select is(pg_temp.view(3) ->> 'answer', 'doğru', 'açıklamada doğru cevap');
select is((pg_temp.view(3) ->> 'right_percent')::int, 50, 'doğru yüzdesi');
select is(pg_temp.view(3) -> 'top', '[{"name": "Kişi 2", "score": 750, "winner": false}]'::jsonb, '2 oyuncuda ilk üçte 1 ad');
select ok(not pg_temp.view(3) ? 'players', 'öğrenci listeyi açıklamada da görmez');

select pg_temp.login(2);
select live_advance(pg_temp.g(), 1, 'reveal', 0);
select is(pg_temp.view(1) ->> 'phase', 'reveal', 'öğrenci açıklamayı erken geçemez');
select pg_temp.login(1);
select hold_live_game(pg_temp.g());
select is((pg_temp.view(1) ->> 'held')::boolean, true, 'beklet');
select is((pg_temp.view(1) ->> 'ends_at')::timestamptz, now() + interval '300 seconds', 'en çok 5 dakika');
select live_advance(pg_temp.g(), 1, 'reveal', 0);
select is(pg_temp.view(1) ->> 'phase', 'question', 'hoca açıklamayı geçer');
select is((pg_temp.view(1) ->> 'held')::boolean, false, 'bekletme biter');
select live_advance(pg_temp.g(), 1, 'reveal', 0);
select is((pg_temp.view(1) ->> 'round')::int, 2, 'aynı istek iki kez ilerletmez');

-- Bitir: süren soru sayılmaz.
select pg_temp.ans(3, 'doğru');
select pg_temp.login(1);
select finish_live_game(pg_temp.g());
select is((pg_temp.view(3) -> 'my' ->> 'score')::int, 0, 'kesilen sorudan puan yazılmaz');
select is((pg_temp.view(1) ->> 'round')::int, 1, 'kesilen soru sayılmaz');
select is(pg_temp.view(1) -> 'hardest', '{"n": 1, "text": "Soru 1", "right_percent": 50}'::jsonb, 'en zorlanılan soru hocaya');
select ok(not pg_temp.view(2) ? 'hardest', 'en zorlanılan soru öğrenciye yazılmaz');
select close_live_game(pg_temp.g()) from (select pg_temp.login(1)) x;

-- İlk soru sürerken Bitir: gösterecek cevap yok.
select pg_temp.open('yarisma', false, 2, 10);
select pg_temp.login(1);
select finish_live_game(pg_temp.g());
select is(pg_temp.view(2) ->> 'phase', 'podium', 'ilk soruda bitirilebilir');
select is(pg_temp.view(2) -> 'top', '[]'::jsonb, '0 puanlı kimse ilk üçte yazmaz');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- 5 oyuncu: ilk üç, eşitlikler, kürsü -------------------------------------------
select pg_temp.open('yarisma', false, 5, 10);
select pg_temp.turn(array['a', 'doğru', 'doğru', 'doğru', 'doğru']);
set local role postgres;
-- Eşit puan: önce doğru sayısı, sonra hız.
update live_players set score = 900 where game_id = pg_temp.g() and user_id <> pg_temp.uid(2);
update live_players set correct = 2, ms = 9000 where game_id = pg_temp.g() and user_id = pg_temp.uid(6);
update live_players set correct = 1, ms = 100 where game_id = pg_temp.g() and user_id = pg_temp.uid(5);
update live_players set correct = 1, ms = 200 where game_id = pg_temp.g() and user_id = pg_temp.uid(4);
update live_players set correct = 1, ms = 300 where game_id = pg_temp.g() and user_id = pg_temp.uid(3);
set local role authenticated;
select is((select array_agg(e ->> 'name') from jsonb_array_elements(pg_temp.view(2) -> 'top') e), array['Kişi 6', 'Kişi 5', 'Kişi 4'], 'eşitlikte doğru sayısı, sonra hız');
-- Yarışmaya geç giren 0 puanla başlar; kürsüden sonra çıkan sonuçtan düşmez.
select pg_temp.login(6);
select leave_live_game(pg_temp.g());
select is((pg_temp.view(1) ->> 'player_count')::int, 4, 'çıkan sayılmaz');
set local role postgres;
update live_games set round = 10 where id = pg_temp.g();
-- Testte saat durur; çıkış kürsüden önce olsun.
update live_players set left_at = now() - interval '1 minute' where game_id = pg_temp.g() and user_id = pg_temp.uid(6);
set local role authenticated;
select is(pg_temp.next(), 'podium', 'son sorunun açıklamasından sonra kürsü');
select pg_temp.login(5);
select leave_live_game(pg_temp.g());
select is(pg_temp.view(2) -> 'top' -> 0 ->> 'name', 'Kişi 5', 'kürsüden sonra çıkan birinci kalır');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- Oynayan hoca -------------------------------------------------------------------
select pg_temp.open('yarisma', true, 1, 10);
select ok(not (pg_temp.view(1) ?| array['answer', 'why', 'players']), 'oynayan hoca soruda cevabı ve listeyi görmez');
select pg_temp.ans(1, 'doğru');
select pg_temp.ans(2, 'a');
select ok(pg_temp.view(1) ?& array['answer', 'players'], 'oynayan hoca açıklamada görür');
select pg_temp.shut();

-- Son kandil -----------------------------------------------------------------------
select pg_temp.open('son_kandil', false, 5, 20);
select is((pg_temp.view(2) -> 'my' ->> 'lights')::int, 3, 'üç kandille başlanır');
-- f2 hep doğru, f3 boş bırakır, f4 yanlış, f5 ve f6 doğru
select is(pg_temp.turn(array['doğru', null, 'a', 'doğru', 'doğru']), 'reveal', 'süre dolunca kapanır');
select is((pg_temp.view(3) -> 'my' ->> 'lights')::int, 2, 'boş cevap kandil söndürür');
select is((pg_temp.view(4) -> 'my' ->> 'lights')::int, 2, 'yanlış cevap kandil söndürür');
select is((pg_temp.view(2) -> 'my' ->> 'lights')::int, 3, 'doğru cevap söndürmez');
select ok(not pg_temp.view(2) ? 'top', 'açıklamada ilk üç yazmaz');
select pg_temp.next();
select pg_temp.turn(array['doğru', 'a', 'a', 'doğru', 'doğru']);
select pg_temp.next();
select pg_temp.turn(array['doğru', 'a', 'a', 'doğru', 'doğru']);
select is((pg_temp.view(3) -> 'my' ->> 'out')::boolean, true, 'üç yanlışta elenir');
select is((pg_temp.view(2) ->> 'standing')::int, 3, 'ayakta kalan sayısı');
select ok(pg_temp.view(2)::text !~ 'Kişi', 'elenenin adı öğrenciye gitmez');
set local role postgres;
select is((select array_agg(out_round) from live_players where game_id = pg_temp.g() and user_id in (pg_temp.uid(3), pg_temp.uid(4))), array[3, 3], 'elendiği tur yazılır');
-- f5 tek kandilli, elenenlerden 3 doğru birikmiş
update live_players set lights = 1 where game_id = pg_temp.g() and user_id = pg_temp.uid(5);
update live_games set support = 3 where id = pg_temp.g();
set local role authenticated;
select pg_temp.next();
select pg_temp.turn(array['doğru', 'doğru', 'doğru', 'doğru', 'doğru']);
select is((pg_temp.view(5) -> 'my' ->> 'lights')::int, 2, '5. destek doğrusunda kandil yanar');
select is((pg_temp.view(2) ->> 'support_given')::boolean, true, 'destek duyurulur');
select is((pg_temp.view(2) -> 'my' ->> 'lights')::int, 3, 'çok kandillinin kandili artmaz');
set local role postgres;
select is((select support from live_games where id = pg_temp.g()), 0, 'destek harcanır');
update live_players set lights = 1 where game_id = pg_temp.g() and user_id = pg_temp.uid(5);
update live_games set support = 3 where id = pg_temp.g();
set local role authenticated;
select pg_temp.next();
select pg_temp.turn(array['doğru', 'doğru', 'doğru', 'doğru', 'doğru']);
select is((pg_temp.view(5) -> 'my' ->> 'lights')::int, 1, 'aynı kişi ikinci kez destek almaz');
select is((pg_temp.view(2) ->> 'support_given')::boolean, false, 'kandil yanmadıysa duyurulmaz');
select is((pg_temp.view(3) -> 'my' ->> 'out')::boolean, true, 'elenen geri dönmez');
-- Kesilen soru kandil söndürmez.
select pg_temp.next();
select pg_temp.ans(5, 'a');
select pg_temp.login(1);
select finish_live_game(pg_temp.g());
select is((pg_temp.view(5) -> 'my' ->> 'lights')::int, 1, 'Bitir kandil söndürmez');
select is((select array_agg(e ->> 'name') from jsonb_array_elements(pg_temp.view(3) -> 'top') e where (e ->> 'winner')::boolean), array['Kişi 2', 'Kişi 6'], 'en çok kandilliler birlikte kazanır');
select is(jsonb_array_length(pg_temp.view(3) -> 'top'), 3, 'en çok üç ad');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- Kalanların hepsi aynı soruda söner: hepsi kazanır, adları yazılır.
select pg_temp.open('son_kandil', false, 5, 20);
set local role postgres;
update live_players set lights = 1 where game_id = pg_temp.g();
set local role authenticated;
select is(pg_temp.turn(array['a', 'a', 'a', 'a', 'a']), 'reveal', 'son sorunun da açıklaması gösterilir');
select is(pg_temp.next(), 'podium', 'ayakta kimse kalmayınca biter');
select is((select count(*)::int from jsonb_array_elements(pg_temp.view(3) -> 'top') e where (e ->> 'winner')::boolean), 5, 'birlikte sönenlerin hepsi kazanır');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- Tek kişi kalınca biter; kazananın altında en son elenen yazar.
select pg_temp.open('son_kandil', false, 4, 20);
set local role postgres;
update live_players set lights = 0, out_round = 0 where game_id = pg_temp.g() and user_id = pg_temp.uid(4);
update live_players set lights = 1 where game_id = pg_temp.g() and user_id in (pg_temp.uid(3), pg_temp.uid(5));
set local role authenticated;
select is(pg_temp.turn(array['doğru', 'a', 'doğru', 'a']), 'reveal', 'kazananı belirleyen sorunun açıklaması');
select is(pg_temp.next(), 'podium', 'tek kişi kalınca biter');
select is(pg_temp.view(2) -> 'top' -> 0, '{"name": "Kişi 2", "score": 1, "winner": true}'::jsonb, 'ayakta kalan kazanır');
select ok((select not bool_or(e ->> 'name' = 'Kişi 4') from jsonb_array_elements(pg_temp.view(2) -> 'top') e), 'ilk elenenin adı yazmaz');
select pg_temp.login(1);
select close_live_game(pg_temp.g());

-- 20. sorudan sonra biter.
select pg_temp.open('son_kandil', false, 3, 20);
set local role postgres;
update live_games set round = 20 where id = pg_temp.g();
set local role authenticated;
select pg_temp.turn(array['doğru', 'doğru', 'a']);
select is(pg_temp.next(), 'podium', 'son sorudan sonra biter');
select is((select array_agg(e ->> 'name') from jsonb_array_elements(pg_temp.view(4) -> 'top') e), array['Kişi 2', 'Kişi 3'], 'en çok kandilliler kazanır, sonuncu yazmaz');

select * from finish();
rollback;
