-- Hoca rütbesi: öğrencileri bir şey yaptıkça hocanın hizmet puanı artar.
-- Defter günlük toplam tutar, öğrenci kimliği taşımaz; öğrenci rızasını geri
-- alsa ya da hesabını silse de hocanın rütbesi düşmez.
-- Hocanın öğrenci yerine yazdığı girdiler ve uyum puanı sayılmaz.

create table public.teacher_points (
  medrese_id uuid not null references public.medreses on delete cascade,
  teacher_id uuid not null references public.profiles on delete cascade,
  -- gorev | odev | hatim | kurs
  source text not null,
  day date not null,
  points int not null,
  primary key (medrese_id, teacher_id, source, day)
);

-- Dönem bir kez sayılsın.
create table public.teacher_periods (
  medrese_id uuid not null references public.medreses on delete cascade,
  period_start date not null,
  primary key (medrese_id, period_start)
);

alter table public.teacher_points enable row level security;
alter table public.teacher_periods enable row level security;
revoke all on public.teacher_points, public.teacher_periods from anon, authenticated;

create function public.award_teacher(m uuid, t uuid, src text, pts int, d date)
returns void
language sql security definer set search_path = '' as $$
  insert into public.teacher_points (medrese_id, teacher_id, source, day, points)
  select m, t, src, d, pts
  where pts > 0 and public.role_of(m, t) in ('owner', 'teacher')
  on conflict (medrese_id, teacher_id, source, day)
  do update set points = public.teacher_points.points + excluded.points
$$;

-- 1) Görevler: biten dönemde bir öğrencinin kendi işaretlediği her gün 1 puan --

alter table public.task_entries add column by_staff boolean not null default false;

create function public.stamp_task_entry() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.by_staff := auth.uid() is distinct from new.student_id;
  return new;
end $$;

create trigger task_entries_stamp
before insert or update on public.task_entries
for each row execute function public.stamp_task_entry();

create function public.award_period(m uuid, p date) returns void
language plpgsql security definer set search_path = '' as $$
declare
  n int;
begin
  insert into public.teacher_periods (medrese_id, period_start) values (m, p)
  on conflict do nothing;
  if not found then
    return;
  end if;
  select count(distinct (student_id, day)) into n from public.task_entries
  where medrese_id = m and day between p and p + 6 and not by_staff;
  perform public.award_teacher(m, user_id, 'gorev', n, least(p + 7, public.today_tr()))
  from public.medrese_members
  where medrese_id = m and role in ('owner', 'teacher')
    and joined_at < (p + 7)::timestamptz;
end $$;

create or replace function public.finalize_task_scores(m uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  prog public.task_programs;
  p date;
begin
  if public.my_role(m) is null then
    raise exception 'not allowed';
  end if;
  select * into prog from public.task_programs where medrese_id = m and active;
  if not found then
    return;
  end if;
  for p in
    select prog.start_date + 7 * i
    from generate_series(0, (public.today_tr() - prog.start_date) / 7 - 1) i
  loop
    insert into public.weekly_scores (medrese_id, student_id, period_start, total, details, note)
    select m, s.student_id, p, s.total, s.details, s.note
    from public.period_scores(m, p) s
    on conflict do nothing;
    perform public.award_period(m, p);
  end loop;
end $$;

create or replace function public.finish_task_program(m uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  p date := public.current_period_start(m);
begin
  if public.my_role(m) is null or public.my_role(m) not in ('owner', 'teacher') then
    raise exception 'not allowed';
  end if;
  perform public.finalize_task_scores(m);
  if p is not null then
    insert into public.weekly_scores (medrese_id, student_id, period_start, total, details, note)
    select m, s.student_id, p, s.total, s.details, s.note
    from public.period_scores(m, p) s
    on conflict do nothing;
    perform public.award_period(m, p);
  end if;
  update public.task_programs set active = false, paused = false
  where medrese_id = m;
end $$;

-- 2) Ödev: onaylanan her ödev, veren hocaya 5 puan ------------------------------

create function public.review_homework(h uuid, s uuid, approve boolean, feedback text default '')
returns void
language plpgsql security definer set search_path = '' as $$
declare
  hw public.homeworks;
begin
  select * into hw from public.homeworks where id = h;
  if hw.id is null or not public.is_staff(hw.medrese_id) then
    raise exception 'not staff of this medrese';
  end if;
  update public.homework_submissions u
  set approved_at = case when approve then now() end,
    done_at = case when approve then u.done_at end,
    feedback = trim(coalesce(review_homework.feedback, ''))
  where u.homework_id = h and u.student_id = s
    and u.done_at is not null and u.approved_at is null;
  if not found then
    raise exception 'not pending';
  end if;
  if approve then
    perform public.award_teacher(hw.medrese_id, hw.created_by, 'odev', 5, public.today_tr());
  end if;
  insert into public.notifications (user_id, medrese_id, kind, title, body)
  values (s, hw.medrese_id, 'homework_reviewed',
    case when approve then 'Ödevin onaylandı' else 'Ödevine bir daha bak' end,
    'Hocan ödevine baktı. Görmek için dokun.');
end $$;

-- 3) Hatim: öğrencinin okuduğu her cüz, hatmi açan hocaya 2 puan ----------------

create function public.award_hatim_part() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  t public.hatims;
begin
  select * into t from public.hatims where id = new.hatim_id;
  if public.role_of(t.medrese_id, new.user_id) = 'student' then
    perform public.award_teacher(t.medrese_id, t.created_by, 'hatim', 2, public.today_tr());
  end if;
  return null;
end $$;

create trigger on_hatim_part_done
after update on public.hatim_parts
for each row when (old.done_at is null and new.done_at is not null)
execute function public.award_hatim_part();

-- 4) Kurs: verilen kursta biten her ders, veren hocaya 1 puan --------------------

create function public.award_lesson() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.completed_at is null
    or (tg_op = 'UPDATE' and old.completed_at is not null)
    or public.course_consent_version(new.user_id) < 3 then
    return null;
  end if;
  perform public.award_teacher(a.medrese_id, a.assigned_by, 'kurs', 1, public.today_tr())
  from public.lessons l
  join public.course_assignments a on a.course_id = l.course_id
  where l.id = new.lesson_id
    and public.role_of(a.medrese_id, new.user_id) = 'student';
  return null;
end $$;

create trigger on_lesson_completed
after insert or update on public.lesson_progress
for each row execute function public.award_lesson();

-- 5) Okuma ----------------------------------------------------------------------

-- Kademe eşikleri; adları uygulamada (TeacherRank).
create function public.teacher_level_at(l int) returns int
language sql immutable set search_path = '' as $$
  select (array[0, 100, 300, 700, 1500, 3000, 6000])[l + 1]
$$;

-- Herkes yalnız kademeyi (0-6) görür; puanı yalnız hocanın kendisi.
create function public.teacher_ranks(m uuid)
returns table (teacher_id uuid, level int)
language plpgsql security definer set search_path = '' as $$
begin
  if public.my_role(m) is null then
    raise exception 'not allowed';
  end if;
  perform public.finalize_task_scores(m);
  return query
  select mm.user_id, (
    select max(l) from generate_series(0, 6) l
    where public.teacher_level_at(l) <= coalesce(
      (select sum(tp.points) from public.teacher_points tp
       where tp.medrese_id = m and tp.teacher_id = mm.user_id), 0)
  )
  from public.medrese_members mm
  where mm.medrese_id = m and mm.role in ('owner', 'teacher');
end $$;

create function public.my_teacher_progress(m uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  total int;
  l int;
begin
  if not public.is_staff(m) then
    raise exception 'not allowed';
  end if;
  perform public.finalize_task_scores(m);
  select coalesce(sum(points), 0) into total from public.teacher_points
  where medrese_id = m and teacher_id = auth.uid();
  select max(x) into l from generate_series(0, 6) x
  where public.teacher_level_at(x) <= total;
  return jsonb_build_object(
    'points', total,
    'level', l,
    'level_at', public.teacher_level_at(l),
    'next_at', public.teacher_level_at(l + 1),
    'week', (select coalesce(sum(points), 0) from public.teacher_points
             where medrese_id = m and teacher_id = auth.uid()
               and day > public.today_tr() - 7),
    'sources', coalesce((
      select jsonb_object_agg(source, pts) from (
        select source, sum(points) as pts from public.teacher_points
        where medrese_id = m and teacher_id = auth.uid() group by source
      ) q), '{}')
  );
end $$;

revoke execute on function
  public.award_teacher(uuid, uuid, text, int, date),
  public.award_period(uuid, date),
  public.review_homework(uuid, uuid, boolean, text),
  public.teacher_ranks(uuid),
  public.my_teacher_progress(uuid)
from public, anon;
revoke execute on function
  public.award_teacher(uuid, uuid, text, int, date),
  public.award_period(uuid, date)
from authenticated;
grant execute on function
  public.review_homework(uuid, uuid, boolean, text),
  public.teacher_ranks(uuid),
  public.my_teacher_progress(uuid)
to authenticated;
