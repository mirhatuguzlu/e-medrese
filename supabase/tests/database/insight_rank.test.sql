begin;
set local role postgres;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(25);

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000f1', 'a-hoca@test.com'),
  ('00000000-0000-0000-0000-0000000000f2', 'a-ogrenci1@test.com'),
  ('00000000-0000-0000-0000-0000000000f3', 'a-ogrenci2@test.com'),
  ('00000000-0000-0000-0000-0000000000f4', 'a-yabanci@test.com'),
  ('00000000-0000-0000-0000-0000000000f5', 'a-yenihoca@test.com');

create function pg_temp.login(uid text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
$$;

insert into task_consents (user_id, version) select id, 2 from auth.users where email like 'a-ogrenci%@test.com';

set local role authenticated;
select pg_temp.login('00000000-0000-0000-0000-0000000000f1');
insert into medreses (id, name) values ('70000000-0000-0000-0000-000000000001', 'Analiz Medresesi');
select add_member_by_email('70000000-0000-0000-0000-000000000001', 'a-ogrenci1@test.com');
select add_member_by_email('70000000-0000-0000-0000-000000000001', 'a-ogrenci2@test.com');
select add_member_by_email('70000000-0000-0000-0000-000000000001', 'a-yenihoca@test.com', 'teacher');

-- Rıza ve ziyaret kaydı
select pg_temp.login('00000000-0000-0000-0000-0000000000f2');
select log_visit();
set local role postgres;
select is((select count(*)::int from app_visits), 0, 'rızasız ziyaret kaydedilmez');
set local role authenticated;
select give_insight_consent();
select log_visit();
select log_visit();
select throws_ok($$ select * from app_visits $$, '42501', null, 'ziyaretler doğrudan okunamaz');
select throws_ok($$ insert into insight_consents (user_id) values ('00000000-0000-0000-0000-0000000000f3') $$, '42501', null, 'başkası adına rıza verilemez');
select throws_ok($$ select * from medrese_insights('70000000-0000-0000-0000-000000000001') $$, 'not allowed', 'öğrenci analizi okuyamaz');
select throws_ok($$ select student_insight('70000000-0000-0000-0000-000000000001', auth.uid()) $$, '42501', null, 'iç fonksiyon kapalı');
select pg_temp.login('00000000-0000-0000-0000-0000000000f4');
select throws_ok($$ select * from medrese_insights('70000000-0000-0000-0000-000000000001') $$, 'not allowed', 'yabancı analizi okuyamaz');
select throws_ok($$ select * from teacher_ranks('70000000-0000-0000-0000-000000000001') $$, 'not allowed', 'yabancı rütbeleri okuyamaz');

-- 10 gün önce başlamış program: ilk dönem bitti, ikincisi sürüyor.
set local role postgres;
select is((select count(*)::int from app_visits), 1, 'aynı saatteki girişler tek kayıt');
update medrese_members set joined_at = now() - interval '30 days'
where user_id in ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-0000000000f3');
insert into task_programs (medrese_id, start_date) values ('70000000-0000-0000-0000-000000000001', today_tr() - 10);
insert into app_visits (user_id, day, hour) values
  ('00000000-0000-0000-0000-0000000000f2', today_tr() - 1, 4),
  ('00000000-0000-0000-0000-0000000000f2', today_tr() - 2, 5),
  ('00000000-0000-0000-0000-0000000000f2', today_tr() - 40, 5);
-- Öğrencinin kendi girdileri: 9 ve 8 gün önce sabah namazı.
select pg_temp.login('00000000-0000-0000-0000-0000000000f2');
insert into task_entries (medrese_id, student_id, task_id, day, item, value) values
  ('70000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000f2', 'namaz', today_tr() - 9, 0, 1),
  ('70000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000f2', 'namaz', today_tr() - 9, 1, 1),
  ('70000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000f2', 'namaz', today_tr() - 8, 0, 1);
-- Hocanın yazdığı girdi.
select pg_temp.login('00000000-0000-0000-0000-0000000000f1');
insert into task_entries (medrese_id, student_id, task_id, day, item, value, by_staff) values
  ('70000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000f3', 'namaz', today_tr() - 9, 0, 1, false);
select is((select count(*)::int from task_entries where by_staff), 1, 'hocanın yazdığı girdi damgalanır, uydurulamaz');

set local role authenticated;
select is((select count(*)::int from medrese_insights('70000000-0000-0000-0000-000000000001') where insight is null), 1, 'rızasız öğrencinin özeti yok');
create temp table i as select insight from medrese_insights('70000000-0000-0000-0000-000000000001') where insight is not null;
select is((select (insight ->> 'visit_days')::int from i), 3, 'son 28 günün giriş günleri');
select ok((select (insight -> 'slots' ->> 'seher')::int from i) >= 2, 'seher dilimi sayılır');
select is((select insight -> 'namaz' from i), '[2, 1, 0, 0, 0]'::jsonb, 'vakit vakit sayılır');
select is((select (insight ->> 'marked')::int from i), 2, 'işaretli gün sayısı');
select is((select (insight ->> 'possible')::int from i), 10, 'program başından beri olası gün');
select is((select (insight -> 'tasks' -> 'namaz' ->> 'now')::int from i), 3, 'görev toplamı');
select ok((select not insight::text ~ '(puan|score|total)' from i), 'özette puan yok');

-- Rütbe
select is((my_teacher_progress('70000000-0000-0000-0000-000000000001') ->> 'points')::int, 2, 'öğrencinin kendi işaretlediği her gün 1 puan; hocanınki sayılmaz');
select is((my_teacher_progress('70000000-0000-0000-0000-000000000001') ->> 'points')::int, 2, 'dönem bir kez sayılır');
select pg_temp.login('00000000-0000-0000-0000-0000000000f5');
select is((my_teacher_progress('70000000-0000-0000-0000-000000000001') ->> 'points')::int, 0, 'dönemden sonra gelen hoca puan almaz');
select throws_ok($$ select award_teacher('70000000-0000-0000-0000-000000000001', auth.uid(), 'x', 999, current_date) $$, '42501', null, 'puan elle yazılamaz');

select pg_temp.login('00000000-0000-0000-0000-0000000000f2');
select throws_ok($$ select my_teacher_progress('70000000-0000-0000-0000-000000000001') $$, 'not allowed', 'öğrenci hoca puanını okuyamaz');
select is((select count(*)::int from teacher_ranks('70000000-0000-0000-0000-000000000001') where level = 0), 2, 'öğrenci kademeyi görür');

-- Rıza geri alma: ziyaretler silinir, hocanın puanı kalır.
select revoke_task_consent();
set local role postgres;
select is((select count(*)::int from app_visits) + (select count(*)::int from insight_consents), 0, 'rıza geri alınınca analiz verisi silinir');
set local role authenticated;
select pg_temp.login('00000000-0000-0000-0000-0000000000f1');
select is((my_teacher_progress('70000000-0000-0000-0000-000000000001') ->> 'points')::int, 2, 'öğrenci rızasını geri alsa da rütbe düşmez');

select * from finish();
rollback;
