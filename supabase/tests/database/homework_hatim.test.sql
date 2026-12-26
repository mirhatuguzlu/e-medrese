begin;
set local role postgres;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(29);

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000d1', 'o-hoca@test.com'),
  ('00000000-0000-0000-0000-0000000000d2', 'o-ogrenci1@test.com'),
  ('00000000-0000-0000-0000-0000000000d3', 'o-ogrenci2@test.com'),
  ('00000000-0000-0000-0000-0000000000d4', 'o-yabanci@test.com');

create function pg_temp.login(uid text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
insert into medreses (id, name) values ('50000000-0000-0000-0000-000000000001', 'Ödev Medresesi');
select add_member_by_email('50000000-0000-0000-0000-000000000001', 'o-ogrenci1@test.com');
select add_member_by_email('50000000-0000-0000-0000-000000000001', 'o-ogrenci2@test.com');

insert into homeworks (medrese_id, kind, title) values
  ('50000000-0000-0000-0000-000000000001', 'okuma', 'Herkese');
insert into homeworks (medrese_id, kind, title, student_id) values
  ('50000000-0000-0000-0000-000000000001', 'ezber', 'Yalnız birinciye', '00000000-0000-0000-0000-0000000000d2');

set local role postgres;
create temp table ids as
  select (select id from homeworks where title = 'Herkese') as everyone,
    (select id from homeworks where title = 'Yalnız birinciye') as single;
grant select on ids to authenticated;
select is((select count(*)::int from notifications where kind = 'homework'), 3, 'ödev bildirimi yalnız ilgili öğrencilere');
set local role authenticated;

select pg_temp.login('00000000-0000-0000-0000-0000000000d3');
select is((select count(*)::int from homeworks), 1, 'başkasına verilen ödev görünmez');
select throws_ok($$ insert into homeworks (medrese_id, kind, title)
  values ('50000000-0000-0000-0000-000000000001', 'okuma', 'x') $$, '42501', null, 'öğrenci ödev veremez');
select throws_ok($$ select submit_homework((select single from ids)) $$, 'not allowed', 'başkasının ödevi gönderilemez');
select throws_ok($$ select submit_homework((select everyone from ids)) $$, 'new task consent required', 'rızasız ödev gönderilemez');
select give_task_consent();
select throws_ok($$ select submit_homework((select everyone from ids)) $$, 'new task consent required', 'eski rıza metni yetmez');

select pg_temp.login('00000000-0000-0000-0000-0000000000d4');
select is((select count(*)::int from homeworks), 0, 'yabancı ödev görmez');
select throws_ok($$ select review_homework((select everyone from ids), '00000000-0000-0000-0000-0000000000d2', true) $$,
  'not staff of this medrese', 'yabancı onaylayamaz');

select pg_temp.login('00000000-0000-0000-0000-0000000000d2');
select give_task_consent(2);
select lives_ok($$ select submit_homework((select everyone from ids)) $$, 'öğrenci yaptım der');
select submit_homework((select everyone from ids));
select throws_ok($$ select review_homework((select everyone from ids), auth.uid(), true) $$,
  'not staff of this medrese', 'öğrenci kendi ödevini onaylayamaz');
select throws_ok($$ update homework_submissions set approved_at = now() $$, '42501', null, 'doğrudan yazılamaz');

select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select is((select count(*)::int from notifications where kind = 'homework_done'), 1, 'ikinci gönderim yeniden bildirmez');
select review_homework((select everyone from ids), '00000000-0000-0000-0000-0000000000d2', false, 'Tekrar oku');
select is((select done_at is null and feedback = 'Tekrar oku' from homework_submissions), true, 'geri çevrilen ödev yeniden yapılır');
select is((my_teacher_progress('50000000-0000-0000-0000-000000000001') ->> 'points')::int, 0, 'geri çevrilen ödev puan vermez');

select pg_temp.login('00000000-0000-0000-0000-0000000000d2');
select submit_homework((select everyone from ids));
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select review_homework((select everyone from ids), '00000000-0000-0000-0000-0000000000d2', true);
select is((my_teacher_progress('50000000-0000-0000-0000-000000000001') ->> 'points')::int, 5, 'onaylanan ödev hocaya 5 puan');
select throws_ok($$ select review_homework((select everyone from ids), '00000000-0000-0000-0000-0000000000d2', true) $$,
  'not pending', 'aynı ödev iki kez onaylanamaz');

-- Hatim
insert into hatims (medrese_id, title) values ('50000000-0000-0000-0000-000000000001', 'Hatim');
select throws_ok($$ insert into hatims (medrese_id, title) values ('50000000-0000-0000-0000-000000000001', 'İkinci') $$,
  '23505', null, 'aynı anda tek açık hatim');
set local role postgres;
create temp table h as select id from hatims;
grant select on h to authenticated;
set local role authenticated;

select pg_temp.login('00000000-0000-0000-0000-0000000000d4');
select throws_ok($$ select * from hatim_parts_of((select id from h)) $$, 'not allowed', 'yabancı cüzleri göremez');
select throws_ok($$ select take_hatim_part((select id from h), 1) $$, 'not allowed', 'yabancı cüz alamaz');

select pg_temp.login('00000000-0000-0000-0000-0000000000d2');
select take_hatim_part((select id from h), 1);
select complete_hatim_part((select id from h), 1);
select take_hatim_part((select id from h), 2);
select pg_temp.login('00000000-0000-0000-0000-0000000000d3');
select throws_ok($$ select take_hatim_part((select id from h), 2) $$, 'new task consent required', 'eski rızayla cüz alınamaz');
select give_task_consent(2);
select throws_ok($$ select take_hatim_part((select id from h), 2) $$, 'part taken', 'alınmış cüz alınamaz');
select throws_ok($$ select complete_hatim_part((select id from h), 2) $$, 'not allowed', 'başkasının cüzü bitirilemez');
select throws_ok($$ select release_hatim_part((select id from h), 2) $$, 'not allowed', 'başkasının cüzü bırakılamaz');
select is((select count(*)::int from hatim_parts_of((select id from h)) where reader is not null), 0, 'öğrenci kimin aldığını göremez');
select throws_ok($$ select * from hatim_parts $$, '42501', null, 'cüz tablosu doğrudan okunamaz');

select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select is((my_teacher_progress('50000000-0000-0000-0000-000000000001') ->> 'points')::int, 7, 'okunan cüz hocaya 2 puan');
select lives_ok($$ select release_hatim_part((select id from h), 2) $$, 'hoca okunmayan cüzü boşa çıkarır');

-- Rıza geri alınınca
select pg_temp.login('00000000-0000-0000-0000-0000000000d2');
select revoke_task_consent();
select is((select count(*)::int from homework_submissions), 0, 'rıza geri alınınca ödevler silinir');
select is((select done and not mine from hatim_parts_of((select id from h)) where part = 1), true, 'okunan cüz kalır, sahibi silinir');

select * from finish();
rollback;
