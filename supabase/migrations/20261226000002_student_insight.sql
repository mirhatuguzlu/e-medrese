-- Hocanın öğrencisini cümlelerle tanıması: uygulamaya giriş saatleri ve görev
-- alışkanlıklarından özet. Ayrı, geri alınabilir açık rıza ister. Hoca ham
-- girişleri değil, yalnız son 28 günün özetini alır; cümleler uygulamada kurulur.

create table public.insight_consents (
  user_id uuid primary key references public.profiles on delete cascade,
  given_at timestamptz not null default now(),
  -- Rıza verilirken öğrencisi olunan medreseler. Kişi sorulmadan başka bir
  -- medreseye eklenebilir; oranın hocası analizi okuyamamalı.
  medreses uuid[] not null default '{}'
);

alter table public.insight_consents enable row level security;
create policy "insight_consents: read own" on public.insight_consents
for select to authenticated using (user_id = auth.uid());
revoke insert, update, delete on public.insight_consents from anon, authenticated;

-- Dakika tutulmaz: gün ve saat dilimi yeter (veri minimizasyonu).
create table public.app_visits (
  user_id uuid not null references public.profiles on delete cascade,
  day date not null,
  hour smallint not null check (hour between 0 and 23),
  primary key (user_id, day, hour)
);

create index on public.app_visits (day);

-- İstemci doğrudan okuyamaz, yazamaz.
alter table public.app_visits enable row level security;
revoke all on public.app_visits from anon, authenticated;

create function public.give_insight_consent() returns void
language sql security definer set search_path = '' as $$
  insert into public.insight_consents (user_id, medreses)
  select auth.uid(), coalesce(array_agg(medrese_id), '{}')
  from public.medrese_members
  where user_id = auth.uid() and role = 'student'
  on conflict (user_id) do update set medreses = excluded.medreses
$$;

-- 0: rıza yok, 1: sonradan girilen bir medrese kapsam dışı, 2: hepsi açık.
create function public.insight_consent_state() returns int
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select case when exists (
      select 1 from public.medrese_members mm
      where mm.user_id = c.user_id and mm.role = 'student'
        and mm.medrese_id <> all (c.medreses)
    ) then 1 else 2 end
    from public.insight_consents c where c.user_id = auth.uid()
  ), 0)
$$;

-- Ayrılan sonradan sorulmadan yeniden eklenirse rıza geri gelmesin.
create function public.drop_member_insight() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.insight_consents
  set medreses = array_remove(medreses, old.medrese_id)
  where user_id = old.user_id;
  return null;
end $$;

create trigger on_member_removed_insight
after delete on public.medrese_members
for each row execute function public.drop_member_insight();

create function public.revoke_insight_consent() returns void
language sql security definer set search_path = '' as $$
  delete from public.app_visits where user_id = auth.uid();
  delete from public.insight_consents where user_id = auth.uid();
$$;

-- Rıza yoksa hiçbir şey yazmaz.
create function public.log_visit() returns void
language sql security definer set search_path = '' as $$
  insert into public.app_visits (user_id, day, hour)
  select user_id, public.today_tr(),
    extract(hour from now() at time zone 'Europe/Istanbul')
  from public.insight_consents where user_id = auth.uid()
  on conflict do nothing
$$;

select cron.schedule(
  'purge-app-visits', '40 0 * * *',
  $$delete from public.app_visits where day < public.today_tr() - 90$$
);

-- Son 14 gün (dün dahil, bugün hariç: gün bitmedi) ve ondan önceki 14 gün.
-- Puan yazmaz; süren dönemin puanı sandığa kadar gizlidir.
create function public.student_insight(m uuid, s uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  with j as (
    select (joined_at at time zone 'Europe/Istanbul')::date as joined
    from public.medrese_members where medrese_id = m and user_id = s
  ),
  -- Öğrenci katılmadan önceki günler ve ödevler ondan sayılmaz.
  t as (
    select public.today_tr() as today, j.joined,
      (select greatest(start_date, j.joined) from public.task_programs
       where medrese_id = m and active) as start
    from j
  ),
  v as (
    select day, hour from public.app_visits, t
    where user_id = s and day >= t.today - 28
  ),
  e as (
    select x.* from public.task_entries x, t
    where x.medrese_id = m and x.student_id = s
      and x.day between t.today - 28 and t.today - 1
  ),
  hw as (
    select h.due_on, u.done_at, u.approved_at
    from public.homeworks h
    left join public.homework_submissions u
      on u.homework_id = h.id and u.student_id = s
    cross join t
    where h.medrese_id = m and (h.student_id is null or h.student_id = s)
      and h.created_at > now() - interval '60 days'
      and h.created_at >= t.joined
  )
  select jsonb_build_object(
    'days_known', t.today - (c.given_at at time zone 'Europe/Istanbul')::date,
    'visit_days', (select count(distinct day) from v),
    'weekend_days', (select count(distinct day) from v where extract(isodow from day) >= 6),
    'last_visit', (select t.today - max(day) from v),
    'slots', jsonb_build_object(
      'seher', (select count(distinct day) from v where hour between 3 and 5),
      'sabah', (select count(distinct day) from v where hour between 6 and 10),
      'ogle', (select count(distinct day) from v where hour between 11 and 14),
      'ikindi', (select count(distinct day) from v where hour between 15 and 17),
      'aksam', (select count(distinct day) from v where hour between 18 and 21),
      'gece', (select count(distinct day) from v where hour >= 22 or hour < 3)
    ),
    -- least/greatest null'ı atlar; program yoksa null gitsin.
    'possible', case when t.start is not null
      then greatest(0, least(14, t.today - t.start)) end,
    'possible_prev', case when t.start is not null
      then greatest(0, least(14, t.today - 14 - t.start)) end,
    'marked', (select count(distinct day) from e where day >= t.today - 14),
    'marked_prev', (select count(distinct day) from e where day < t.today - 14),
    'last_mark', (select t.today - max(day) from public.task_entries
                  where medrese_id = m and student_id = s),
    'namaz', (select jsonb_agg((select count(*) from e
                where task_id = 'namaz' and item = i and day >= t.today - 14) order by i)
              from generate_series(0, 4) i),
    'tasks', coalesce((
      select jsonb_object_agg(task_id, jsonb_build_object('now', a, 'prev', b, 'days', d))
      from (
        select task_id,
          coalesce(sum(value) filter (where day >= t.today - 14), 0) as a,
          coalesce(sum(value) filter (where day < t.today - 14), 0) as b,
          count(distinct day) filter (where day >= t.today - 14) as d
        from e group by task_id
      ) q
    ), '{}'),
    'homework', jsonb_build_object(
      'given', (select count(*) from hw),
      'done', (select count(*) from hw where done_at is not null),
      'approved', (select count(*) from hw where approved_at is not null),
      'late', (select count(*) from hw where due_on < coalesce(
        (done_at at time zone 'Europe/Istanbul')::date, t.today))
    )
  )
  from t join public.insight_consents c on c.user_id = s and m = any (c.medreses)
$$;

-- Medresenin bütün öğrencileri; rıza vermeyenin özeti null.
create function public.medrese_insights(m uuid)
returns table (student_id uuid, insight jsonb)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_staff(m) then
    raise exception 'not allowed';
  end if;
  return query
  select mm.user_id, public.student_insight(m, mm.user_id)
  from public.medrese_members mm
  where mm.medrese_id = m and mm.role = 'student';
end $$;

-- Görev rızası geri alınınca ödevler, cüzler ve analiz de silinir. Okunmuş
-- cüz hatimde kalır ama kimin okuduğu silinir.
create or replace function public.revoke_task_consent() returns void
language sql security definer set search_path = '' as $$
  delete from public.task_entries where student_id = auth.uid();
  delete from public.weekly_scores where student_id = auth.uid();
  delete from public.uyum_grades where student_id = auth.uid();
  delete from public.reward_goals where student_id = auth.uid();
  delete from public.reward_claims where student_id = auth.uid();
  delete from public.homework_submissions where student_id = auth.uid();
  update public.hatim_parts set user_id = null where user_id = auth.uid();
  delete from public.app_visits where user_id = auth.uid();
  delete from public.insight_consents where user_id = auth.uid();
  delete from public.task_consents where user_id = auth.uid();
$$;

revoke execute on function
  public.give_insight_consent(),
  public.revoke_insight_consent(),
  public.insight_consent_state(),
  public.log_visit(),
  public.student_insight(uuid, uuid),
  public.medrese_insights(uuid)
from public, anon;
revoke execute on function public.student_insight(uuid, uuid) from authenticated;
grant execute on function
  public.give_insight_consent(),
  public.revoke_insight_consent(),
  public.insight_consent_state(),
  public.log_visit(),
  public.medrese_insights(uuid)
to authenticated;
