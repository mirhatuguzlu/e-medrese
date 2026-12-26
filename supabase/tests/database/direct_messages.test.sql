begin;
set local role postgres;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(20);

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000e1', 'm-hoca@test.com'),
  ('00000000-0000-0000-0000-0000000000e2', 'm-ogrenci1@test.com'),
  ('00000000-0000-0000-0000-0000000000e3', 'm-ogrenci2@test.com'),
  ('00000000-0000-0000-0000-0000000000e4', 'm-yabanci@test.com');

create function pg_temp.login(uid text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;
select pg_temp.login('00000000-0000-0000-0000-0000000000e1');
insert into medreses (id, name) values ('60000000-0000-0000-0000-000000000001', 'Mesaj Medresesi');
select add_member_by_email('60000000-0000-0000-0000-000000000001', 'm-ogrenci1@test.com');
select add_member_by_email('60000000-0000-0000-0000-000000000001', 'm-ogrenci2@test.com');

select pg_temp.login('00000000-0000-0000-0000-0000000000e2');
select throws_ok($$ select open_direct_chat('60000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000e3') $$,
  'not allowed', 'öğrenci öğrenciye yazamaz');
select throws_ok($$ select create_conversation('60000000-0000-0000-0000-000000000001', array['00000000-0000-0000-0000-0000000000e3']::uuid[]) $$,
  '42501', null, 'eski sohbet açma yolu kapalı');
select lives_ok($$ select open_direct_chat('60000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000e1') $$,
  'öğrenci hocasına sohbet açar');
select throws_ok($$ select open_direct_chat('60000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000e4') $$,
  'not allowed', 'üye olmayana yazılamaz');

set local role postgres;
create temp table c as select id from conversations;
grant select on c to authenticated;
set local role authenticated;

insert into messages (conversation_id, body) select id, 'Selamün aleyküm hocam' from c;
select throws_ok($$ insert into messages (conversation_id, body, created_at) select id, 'x', now() + interval '1 year' from c $$,
  '42501', null, 'mesaj zamanı uydurulamaz');

select pg_temp.login('00000000-0000-0000-0000-0000000000e1');
select is(open_direct_chat('60000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000e2'),
  (select id from c), 'iki taraf aynı sohbeti açar');
select is((select unread from my_chats('60000000-0000-0000-0000-000000000001')), 1, 'okunmamış sayılır');
select is((select title || body from notifications where kind = 'message'), 'Yeni mesajın varOkumak için dokun.', 'bildirimde mesaj metni yok');
select mark_chat_read((select id from c));
select is((select unread from my_chats('60000000-0000-0000-0000-000000000001')), 0, 'okununca sıfırlanır');
select lives_ok($$ select report_message((select id from messages limit 1), 'insult') $$, 'karşı tarafın mesajı şikayet edilir');

select pg_temp.login('00000000-0000-0000-0000-0000000000e2');
insert into messages (conversation_id, body) select id, 'İkinci' from c;
select throws_ok($$ select report_message((select id from messages limit 1), 'insult') $$, 'not allowed', 'kendi mesajı şikayet edilmez');
select pg_temp.login('00000000-0000-0000-0000-0000000000e1');
select is((select count(*)::int from notifications where kind = 'message'), 2, 'okuduktan sonra gelen mesaj yeniden bildirilir');
select pg_temp.login('00000000-0000-0000-0000-0000000000e2');
insert into messages (conversation_id, body) select id, 'Üçüncü' from c;
select pg_temp.login('00000000-0000-0000-0000-0000000000e1');
select is((select count(*)::int from notifications where kind = 'message'), 2, 'okunmamış bildirim varken yenisi yazılmaz');
delete from messages;
select is((select count(*)::int from messages), 3, 'başkasının mesajı silinemez');

select pg_temp.login('00000000-0000-0000-0000-0000000000e3');
select is((select count(*)::int from messages), 0, 'üçüncü kişi mesajları görmez');
select throws_ok($$ insert into messages (conversation_id, body) select id, 'x' from c $$, '42501', null, 'üçüncü kişi yazamaz');
select throws_ok($$ select report_message((select id from messages limit 1), 'insult') $$, 'not allowed', 'görmediği mesajı şikayet edemez');

-- Öğrenci hoca olunca eski sohbet yazmaya kapanır.
select pg_temp.login('00000000-0000-0000-0000-0000000000e1');
update medrese_members set role = 'teacher' where user_id = '00000000-0000-0000-0000-0000000000e2';
select throws_ok($$ insert into messages (conversation_id, body) select id, 'x' from c $$, '42501', null, 'roller değişince yazılamaz');
update medrese_members set role = 'student' where user_id = '00000000-0000-0000-0000-0000000000e2';
delete from medrese_members where user_id = '00000000-0000-0000-0000-0000000000e2';
select throws_ok($$ insert into messages (conversation_id, body) select id, 'x' from c $$, '42501', null, 'ayrılana yazılamaz');
select pg_temp.login('00000000-0000-0000-0000-0000000000e2');
select is((select count(*)::int from messages), 0, 'ayrılan eski mesajları görmez');

select * from finish();
rollback;
