begin;
set local role postgres;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

-- f1 hoca, f2-f5 öğrenci, f6 yabancı, f7 ikinci hoca
insert into auth.users (id, email)
select ('00000000-0000-0000-0000-0000000000f' || n)::uuid, 'm-' || n || '@test.com' from generate_series(1, 7) n;

create function pg_temp.login(n int) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000000f' || n, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.uid(n int) returns uuid language sql as $$ select ('00000000-0000-0000-0000-0000000000f' || n)::uuid $$;
create function pg_temp.m() returns uuid language sql as $$ select '71000000-0000-0000-0000-000000000001'::uuid $$;
create function pg_temp.g() returns uuid language sql as $$ select current_setting('t.g')::uuid $$;
create function pg_temp.code() returns text language sql as $$ select current_setting('t.code') $$;
create function pg_temp.quiz(n int) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('text', 'Soru ' || i, 'answer', 'doğru', 'wrong', jsonb_build_array('a', 'b', 'c'), 'why', 'çünkü')) from generate_series(1, n) i
$$;
create function pg_temp.spy(n int) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('topic', 'Yemek', 'word', 'pilav', 'decoys', jsonb_build_array('a', 'b', 'c', 'd', 'e'))) from generate_series(1, n) i
$$;

set local role authenticated;
select pg_temp.login(1);
insert into medreses (id, name) values (pg_temp.m(), 'Meydan Medresesi');
select add_member_by_email(pg_temp.m(), 'm-' || n || '@test.com') from generate_series(2, 5) n;
select add_member_by_email(pg_temp.m(), 'm-7@test.com', 'teacher');

-- Açma ----------------------------------------------------------------------
select pg_temp.login(2);
select throws_ok($$ select create_live_game(pg_temp.m(), 'casus', false, 0, pg_temp.spy(1)) $$, 'not allowed', 'öğrenci oyun açamaz');
select pg_temp.login(6);
select throws_ok($$ select create_live_game(pg_temp.m(), 'casus', false, 0, pg_temp.spy(1)) $$, 'not allowed', 'yabancı oyun açamaz');
select pg_temp.login(1);
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', true, 20, pg_temp.quiz(10)) $$, 'live consent required', 'rızasız hoca oynayarak açamaz');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 20, pg_temp.quiz(9)) $$, 'bad content', 'soru sayısı 10, 15, 20');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 15, pg_temp.quiz(10)) $$, 'bad content', 'süre 10, 20, 30');
select throws_ok($$ select create_live_game(pg_temp.m(), 'son_kandil', false, 20, pg_temp.quiz(10)) $$, 'bad content', 'Son kandil 20 soru');
select throws_ok($$ select create_live_game(pg_temp.m(), 'baska', false, 20, pg_temp.quiz(10)) $$, 'bad content', 'bilinmeyen tür');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 20, pg_temp.quiz(10) #- '{3,why}') $$, 'bad content', 'açıklama eksik');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 20, pg_temp.quiz(10) #- '{3,wrong,0}') $$, 'bad content', 'şık eksik');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 20, jsonb_set(pg_temp.quiz(10), '{3,wrong,0}', '"doğru"')) $$, 'bad content', 'aynı şık iki kez olmaz');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 20, jsonb_set(pg_temp.quiz(10), '{3,text}', to_jsonb(repeat('x', 301)))) $$, 'bad content', 'metin en çok 300');
select throws_ok($$ select create_live_game(pg_temp.m(), 'yarisma', false, 20, '{"a":1}') $$, 'bad content', 'içerik liste olmalı');
select throws_ok($$ select create_live_game(pg_temp.m(), 'casus', false, 0, pg_temp.spy(2)) $$, 'bad content', 'Casus 1, 3, 5 tur');
select throws_ok($$ select create_live_game(pg_temp.m(), 'casus', false, 0, jsonb_set(pg_temp.spy(1), '{0,decoys,0}', '"pilav"')) $$, 'bad content', 'kelime yanlışların içinde olmaz');

select set_config('t.g', create_live_game(pg_temp.m(), 'yarisma', false, 20, pg_temp.quiz(10))::text, true);
select throws_ok($$ select create_live_game(pg_temp.m(), 'casus', false, 0, pg_temp.spy(1)) $$, 'live game open', 'ikinci açık oyun olmaz');
select set_config('t.code', live_view(pg_temp.g()) ->> 'code', true);
select matches(pg_temp.code(), '^[ABCDEFGHJKMNPRSTUVYZ23456789]{5}$', 'kod karışmayan karakterlerden');
select is(live_view(pg_temp.g()) ->> 'phase', 'lobby', 'lobi açılır');

-- Katılma -------------------------------------------------------------------
select pg_temp.login(6);
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live game not found', 'yabancı giremez');
select throws_ok($$ select live_view(pg_temp.g()) $$, 'live game not found', 'yabancı göremez');
select is((select count(*)::int from live_games), 0, 'yabancı satırı okuyamaz');
select pg_temp.login(2);
select throws_ok($$ select join_live_game('ZZZZZ9') $$, 'live game not found', 'yanlış kod');
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live consent required', 'rızasız girilmez');
select throws_ok($$ select give_live_consent(9) $$, 'unknown consent version', 'bilinmeyen rıza sürümü');
select is(live_consent_version(), 0, 'rıza yokken 0');
select give_live_consent(1);
select is(live_consent_version(), 1, 'rıza sürümü');
select is(join_live_game(' ' || lower(left(pg_temp.code(), 2)) || ' ' || lower(substr(pg_temp.code(), 3)) || ' '), pg_temp.g(), 'küçük harf ve boşluk kabul');
select is((select rev from live_games where id = pg_temp.g()), 1, 'katılma rev artırır');
select is(join_live_game(pg_temp.code()), pg_temp.g(), 'ikinci telefon da girer');
select is((live_view(pg_temp.g()) ->> 'player_count')::int, 1, 'aynı hesap tek oyuncu');
select is(my_live_game(), pg_temp.g(), 'açık oyunum');
select is(live_view(pg_temp.g()) -> 'players', null, 'öğrenci lobide kimlik görmez');
select is(jsonb_array_length(live_view(pg_temp.g()) -> 'names'), 1, 'lobide adlar');
select is((live_view(pg_temp.g()) ->> 'me')::uuid, pg_temp.uid(2), 'kişinin kendi kimliği');
select throws_ok($$ select start_live_game(pg_temp.g()) $$, 'not allowed', 'öğrenci başlatamaz');
select throws_ok($$ select kick_live_player(pg_temp.g(), pg_temp.uid(2)) $$, 'not allowed', 'öğrenci çıkaramaz');

select throws_ok($$ select * from live_players $$, '42501', null, 'live_players kapalı');
select throws_ok($$ select * from live_rounds $$, '42501', null, 'live_rounds kapalı');
select throws_ok($$ select * from live_answers $$, '42501', null, 'live_answers kapalı');
select throws_ok($$ select * from live_consents $$, '42501', null, 'live_consents kapalı');
select throws_ok($$ update live_games set phase = 'podium' $$, '42501', null, 'live_games yazılamaz');
select throws_ok($$ select live_enter(pg_temp.g(), 'podium', 1) $$, '42501', null, 'iç fonksiyon kapalı');
select throws_ok($$ select live_casus_step(pg_temp.g()) $$, '42501', null, 'Casus adımı kapalı');
select throws_ok($$ select purge_live_games() $$, '42501', null, 'temizlik kapalı');

select leave_live_game(pg_temp.g());
select is(my_live_game(), null, 'çıkınca oyun yok');
select throws_ok($$ select live_view(pg_temp.g()) $$, 'live game not found', 'çıkan göremez');
select is(join_live_game(pg_temp.code()), pg_temp.g(), 'çıkan geri girer');

-- Çıkarma -------------------------------------------------------------------
select pg_temp.login(3);
select give_live_consent(1);
select join_live_game(pg_temp.code());
select pg_temp.login(1);
select is((select rev from live_games where id = pg_temp.g()), 4, 'çıkma ve yeniden girme rev artırır');
select throws_ok($$ select start_live_game(gen_random_uuid()) $$, 'live game not found', 'olmayan oyun');
select kick_live_player(pg_temp.g(), pg_temp.uid(3));
select is((select rev from live_games where id = pg_temp.g()), 5, 'çıkarma rev artırır');
select throws_ok($$ select start_live_game(pg_temp.g()) $$, 'not enough players', 'yarışma tek kişiyle başlamaz');
select pg_temp.login(3);
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live game not found', 'çıkarılan giremez');
select throws_ok($$ select live_view(pg_temp.g()) $$, 'live game not found', 'çıkarılan göremez');
select revoke_live_consent();
select give_live_consent(1);
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live game not found', 'rıza yenilemek çıkarmayı silmez');

-- Başlatma, rıza geri alma ----------------------------------------------------
select pg_temp.login(4);
select give_live_consent(1);
select join_live_game(pg_temp.code());
select pg_temp.login(1);
select start_live_game(pg_temp.g());
select is(live_view(pg_temp.g()) ->> 'phase', 'countdown', 'geri sayım başlar');
select lives_ok($$ select start_live_game(pg_temp.g()) $$, 'ikinci dokunuş zararsız');
select throws_ok($$ select close_live_game(pg_temp.g()) $$, 'not allowed', 'oyun sürerken kapatılamaz');
select live_advance(pg_temp.g(), 0, 'countdown', 0);
select is(live_view(pg_temp.g()) ->> 'phase', 'countdown', 'süre dolmadan ilerlemez');
set local role postgres;
insert into live_answers (game_id, n, user_id, choice) values (pg_temp.g(), 1, pg_temp.uid(4), 'a');
set local role authenticated;
select pg_temp.login(4);
select revoke_live_consent();
set local role postgres;
select is((select count(*)::int from live_players where user_id = pg_temp.uid(4)), 0, 'rıza geri alınınca satır gider');
select is((select count(*)::int from live_answers where user_id = pg_temp.uid(4)), 0, 'rıza geri alınınca cevap gider');
set local role authenticated;

-- Bitir, Kapat, en son biten ---------------------------------------------------
select pg_temp.login(1);
select finish_live_game(pg_temp.g());
select is(live_view(pg_temp.g()) ->> 'phase', 'podium', 'Bitir kürsüyü açar');
select is(my_live_game(), pg_temp.g(), 'kürsüdeki oyun da döner');
select pg_temp.login(5);
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live game not found', 'bitmiş oyuna girilmez');

select pg_temp.login(1);
select set_config('t.old', pg_temp.g()::text, true);
select set_config('t.g', create_live_game(pg_temp.m(), 'casus', true, 0, pg_temp.spy(1))::text, true);
select set_config('t.code', live_view(pg_temp.g()) ->> 'code', true);
select is(my_live_game(), pg_temp.g(), 'açık oyun bitenden önce gelir');
select is((live_view(pg_temp.g()) ->> 'plays')::boolean, true, 'oynayan hoca oyuncudur');
select close_live_game(current_setting('t.old')::uuid);
set local role postgres;
select is((select count(*)::int from live_games where id = current_setting('t.old')::uuid)
  + (select count(*)::int from live_players where game_id = current_setting('t.old')::uuid)
  + (select count(*)::int from live_rounds where game_id = current_setting('t.old')::uuid)
  + (select count(*)::int from live_answers where game_id = current_setting('t.old')::uuid), 0, 'Kapat iz bırakmaz');
set local role authenticated;

-- Casus lobisi: rıza istemez, en az 4 kişi -----------------------------------
select pg_temp.login(4);
select is(live_consent_version(), 0, 'rızası yok');
select is(join_live_game(pg_temp.code()), pg_temp.g(), 'Casus rıza istemez');
select pg_temp.login(5);
select join_live_game(pg_temp.code());
select pg_temp.login(1);
select throws_ok($$ select start_live_game(pg_temp.g()) $$, 'not enough players', 'Casus 3 kişiyle başlamaz');
select pg_temp.login(4);
select revoke_live_consent();
select is(my_live_game(), pg_temp.g(), 'rıza geri almak Casus''tan çıkarmaz');

-- Medreseden ayrılma ------------------------------------------------------------
select pg_temp.login(1);
delete from medrese_members where medrese_id = pg_temp.m() and user_id = pg_temp.uid(5);
set local role postgres;
select isnt((select left_at from live_players where game_id = pg_temp.g() and user_id = pg_temp.uid(5)), null, 'medreseden çıkarılan oyundan düşer');
set local role authenticated;
select close_live_game(pg_temp.g());

-- Son kandil'e geç girilmez -----------------------------------------------------
select pg_temp.login(7);
select set_config('t.g', create_live_game(pg_temp.m(), 'son_kandil', false, 20, pg_temp.quiz(20))::text, true);
select set_config('t.code', live_view(pg_temp.g()) ->> 'code', true);
select pg_temp.login(2);
select join_live_game(pg_temp.code());
set local role postgres;
update live_games set phase = 'countdown' where id = pg_temp.g();
set local role authenticated;
select is(join_live_game(pg_temp.code()), pg_temp.g(), 'oyundaki kişi yeniden girer');
select pg_temp.login(4);
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live game started', 'başlayan Son kandil''e girilmez');
select pg_temp.login(2);
select leave_live_game(pg_temp.g());
select throws_ok($$ select join_live_game(pg_temp.code()) $$, 'live game started', 'Son kandil''den çıkan dönemez');

-- Hoca medreseden ayrılınca açık oyunu silinir
select pg_temp.login(7);
delete from medrese_members where medrese_id = pg_temp.m() and user_id = pg_temp.uid(7);
set local role postgres;
select is((select count(*)::int from live_games where id = pg_temp.g()), 0, 'hoca ayrılınca açık oyun silinir');

-- Temizlik ------------------------------------------------------------------------
insert into live_games (id, medrese_id, kind, code, host_id, host_plays, seconds, rounds, phase, created_at, ended_at) values
  ('72000000-0000-0000-0000-000000000001', pg_temp.m(), 'casus', 'AAAAA', pg_temp.uid(1), false, 0, 1, 'podium', now() - interval '1 hour', now() - interval '46 minutes'),
  ('72000000-0000-0000-0000-000000000002', pg_temp.m(), 'casus', 'AAAAB', pg_temp.uid(1), false, 0, 1, 'podium', now() - interval '1 hour', now() - interval '10 minutes'),
  ('72000000-0000-0000-0000-000000000003', pg_temp.m(), 'casus', 'AAAAC', pg_temp.uid(1), false, 0, 1, 'lobby', now() - interval '226 minutes', null);
select purge_live_games();
select is((select array_agg(code order by code) from live_games where code like 'AAAA_'), array['AAAAB'], 'eskiler silinir, yeni biten kalır');
select is((select schedule from cron.job where jobname = 'purge-live-games'), '*/10 * * * *', 'temizlik zamanlanır');

-- Hesap silme ---------------------------------------------------------------------
insert into live_players (game_id, user_id) values ('72000000-0000-0000-0000-000000000002', pg_temp.uid(2));
delete from auth.users where id = pg_temp.uid(2);
select is((select count(*)::int from live_players where user_id = pg_temp.uid(2)), 0, 'hesap silinince satır gider');

select * from finish();
rollback;
