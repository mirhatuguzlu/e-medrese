-- Ödevler (ezber, okuma, yazı) ve medrese hatmi. İkisi de dini çalışma verisi
-- olduğu için görev takibi rızasının 2. sürümünü ister; eski uygulamalar
-- parametresiz fonksiyonla sürüm 1 yazmaya devam eder.

-- 1) Rıza sürümü -------------------------------------------------------------

alter table public.task_consents add column version int not null default 1;

create function public.give_task_consent(v int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if v <> 2 then
    raise exception 'unknown consent version';
  end if;
  insert into public.task_consents (user_id, version) values (auth.uid(), v)
  on conflict (user_id) do update set version = v, given_at = now();
end $$;

create function public.require_task_consent_v2() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (
    select 1 from public.task_consents where user_id = auth.uid() and version >= 2
  ) then
    raise exception 'new task consent required';
  end if;
end $$;

create function public.is_staff(m uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(public.my_role(m) in ('owner', 'teacher'), false)
$$;

-- 2) Ödevler -------------------------------------------------------------------

create table public.homeworks (
  id uuid primary key default gen_random_uuid(),
  medrese_id uuid not null references public.medreses on delete cascade,
  -- null: medresedeki bütün öğrenciler.
  student_id uuid references public.profiles on delete cascade,
  kind text not null check (kind in ('ezber', 'okuma', 'yazi', 'diger')),
  title text not null check (length(trim(title)) between 1 and 200),
  body text not null default '' check (length(body) <= 2000),
  due_on date,
  created_by uuid default auth.uid() references public.profiles on delete set null,
  created_at timestamptz not null default now()
);

create index on public.homeworks (medrese_id, created_at desc);

create table public.homework_submissions (
  homework_id uuid not null references public.homeworks on delete cascade,
  student_id uuid not null references public.profiles on delete cascade,
  -- Öğrenci "yaptım" dedi; hoca geri çevirince boşalır.
  done_at timestamptz,
  approved_at timestamptz,
  feedback text not null default '' check (length(feedback) <= 1000),
  primary key (homework_id, student_id)
);

create index on public.homework_submissions (student_id);

alter table public.homeworks enable row level security;
alter table public.homework_submissions enable row level security;

create policy "homeworks: staff or addressed student reads" on public.homeworks
for select to authenticated using (
  public.is_staff(medrese_id)
  or (
    public.my_role(medrese_id) = 'student'
    and (student_id is null or student_id = auth.uid())
  )
);
create policy "homeworks: staff writes" on public.homeworks
for insert to authenticated with check (
  created_by = auth.uid()
  and public.is_staff(medrese_id)
  and (student_id is null or public.role_of(medrese_id, student_id) = 'student')
);
create policy "homeworks: staff deletes" on public.homeworks
for delete to authenticated using (public.is_staff(medrese_id));

create policy "homework_submissions: own or staff reads" on public.homework_submissions
for select to authenticated using (
  student_id = auth.uid()
  or exists (
    select 1 from public.homeworks h
    where h.id = homework_id and public.is_staff(h.medrese_id)
  )
);

revoke insert, update on public.homeworks from anon, authenticated;
grant insert (medrese_id, student_id, kind, title, body, due_on)
  on public.homeworks to authenticated;
revoke insert, update, delete on public.homework_submissions from anon, authenticated;

-- Bildirim metinleri geneldir: aynı metin Google'a da gider.
create function public.notify_homework() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.notifications (user_id, medrese_id, kind, title, body)
  select user_id, new.medrese_id, 'homework', 'Yeni ödev',
    'Hocan sana bir ödev verdi. Görmek için dokun.'
  from public.medrese_members
  where medrese_id = new.medrese_id and role = 'student'
    and (new.student_id is null or user_id = new.student_id);
  return null;
end $$;

create trigger on_homework_created
after insert on public.homeworks
for each row execute function public.notify_homework();

create function public.submit_homework(h uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  hw public.homeworks;
begin
  select * into hw from public.homeworks where id = h;
  if hw.id is null
    or public.my_role(hw.medrese_id) is distinct from 'student'
    or (hw.student_id is not null and hw.student_id <> auth.uid()) then
    raise exception 'not allowed';
  end if;
  perform public.require_task_consent_v2();
  insert into public.homework_submissions (homework_id, student_id, done_at)
  values (h, auth.uid(), now())
  on conflict (homework_id, student_id) do update
    set done_at = now(), feedback = ''
    where public.homework_submissions.done_at is null;
  -- Zaten gönderilmişse hocaya yeniden bildirim gitmez.
  if found and hw.created_by is not null then
    insert into public.notifications (user_id, medrese_id, kind, title, body)
    values (hw.created_by, hw.medrese_id, 'homework_done', 'Bir ödev tamamlandı',
      'Talebelerinden biri ödevini yaptı. Bakmak için dokun.');
  end if;
end $$;

-- 3) Medrese hatmi --------------------------------------------------------------

create table public.hatims (
  id uuid primary key default gen_random_uuid(),
  medrese_id uuid not null references public.medreses on delete cascade,
  title text not null check (length(trim(title)) between 1 and 100),
  created_by uuid default auth.uid() references public.profiles on delete set null,
  created_at timestamptz not null default now(),
  finished_at timestamptz
);

-- Medresede aynı anda tek açık hatim.
create unique index hatims_one_open on public.hatims (medrese_id)
where finished_at is null;

create table public.hatim_parts (
  hatim_id uuid not null references public.hatims on delete cascade,
  part int not null check (part between 1 and 30),
  user_id uuid references public.profiles on delete set null,
  done_at timestamptz,
  primary key (hatim_id, part)
);

create index on public.hatim_parts (user_id);

alter table public.hatims enable row level security;
alter table public.hatim_parts enable row level security;

create policy "hatims: members read" on public.hatims
for select to authenticated using (public.my_role(medrese_id) is not null);
create policy "hatims: staff opens" on public.hatims
for insert to authenticated
with check (created_by = auth.uid() and public.is_staff(medrese_id));
create policy "hatims: staff deletes" on public.hatims
for delete to authenticated using (public.is_staff(medrese_id));

revoke insert, update on public.hatims from anon, authenticated;
grant insert (medrese_id, title) on public.hatims to authenticated;
-- Cüzleri kimin aldığı yalnız hatim_parts_of ile, role göre okunur.
revoke all on public.hatim_parts from anon, authenticated;

create function public.open_hatim() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.hatim_parts (hatim_id, part)
  select new.id, generate_series(1, 30);
  perform public.notify_members(
    new.medrese_id,
    array['owner', 'teacher', 'student']::public.member_role[],
    'hatim', 'Medresede hatim başladı', 'Cüzünü seçmek için dokun.'
  );
  return null;
end $$;

create trigger on_hatim_created
after insert on public.hatims
for each row execute function public.open_hatim();

-- Kimin aldığını yalnız hocalar görür; öğrenci boş/alınmış/okunmuş ve kendi
-- cüzünü görür.
create function public.hatim_parts_of(h uuid)
returns table (part int, taken boolean, done boolean, mine boolean, reader text)
language plpgsql stable security definer set search_path = '' as $$
declare
  m uuid := (select medrese_id from public.hatims where id = h);
begin
  if public.my_role(m) is null then
    raise exception 'not allowed';
  end if;
  return query
  select x.part, x.user_id is not null or x.done_at is not null,
    x.done_at is not null, coalesce(x.user_id = auth.uid(), false),
    case when public.is_staff(m) then p.full_name end
  from public.hatim_parts x
  left join public.profiles p on p.id = x.user_id
  where x.hatim_id = h
  order by x.part;
end $$;

create function public.take_hatim_part(h uuid, n int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if public.my_role((select medrese_id from public.hatims where id = h)) is null then
    raise exception 'not allowed';
  end if;
  perform public.require_task_consent_v2();
  update public.hatim_parts set user_id = auth.uid()
  where hatim_id = h and part = n and user_id is null and done_at is null;
  if not found then
    raise exception 'part taken';
  end if;
end $$;

-- Okumayan bırakır; hoca da başkasının okumadığı cüzü boşa çıkarabilir.
create function public.release_hatim_part(h uuid, n int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.hatim_parts x set user_id = null
  from public.hatims t
  where t.id = h and x.hatim_id = h and x.part = n and x.done_at is null
    and (
      (x.user_id = auth.uid() and public.my_role(t.medrese_id) is not null)
      or public.is_staff(t.medrese_id)
    );
  if not found then
    raise exception 'not allowed';
  end if;
end $$;

create function public.complete_hatim_part(h uuid, n int) returns void
language plpgsql security definer set search_path = '' as $$
declare
  m uuid;
begin
  -- Son iki cüz aynı anda bitince hatim yine de kapansın.
  select medrese_id into m from public.hatims where id = h for update;
  if public.my_role(m) is null then
    raise exception 'not allowed';
  end if;
  perform public.require_task_consent_v2();
  update public.hatim_parts set done_at = now()
  where hatim_id = h and part = n and user_id = auth.uid() and done_at is null;
  if not found then
    raise exception 'not allowed';
  end if;
  if not exists (
    select 1 from public.hatim_parts where hatim_id = h and done_at is null
  ) then
    update public.hatims set finished_at = now() where id = h;
    insert into public.notifications (user_id, medrese_id, kind, title, body)
    select user_id, m, 'hatim', 'Hatim tamamlandı',
      'Medresenizin hatmi bitti. Allah kabul etsin.'
    from public.medrese_members where medrese_id = m;
  end if;
end $$;

-- Medreseden ayrılanın okumadığı cüzler boşa çıkar.
create function public.release_member_parts() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.hatim_parts x set user_id = null
  from public.hatims t
  where t.id = x.hatim_id and t.medrese_id = old.medrese_id
    and x.user_id = old.user_id and x.done_at is null;
  return old;
end $$;

create trigger on_member_removed_hatim
after delete on public.medrese_members
for each row execute function public.release_member_parts();

-- 4) Yetkiler -------------------------------------------------------------------

revoke execute on function
  public.give_task_consent(int),
  public.require_task_consent_v2(),
  public.is_staff(uuid),
  public.submit_homework(uuid),
  public.hatim_parts_of(uuid),
  public.take_hatim_part(uuid, int),
  public.release_hatim_part(uuid, int),
  public.complete_hatim_part(uuid, int)
from public, anon;
revoke execute on function public.require_task_consent_v2() from authenticated;
-- is_staff RLS kurallarında çağrıldığı için okuyan da çalıştırabilmeli.
grant execute on function
  public.give_task_consent(int),
  public.is_staff(uuid),
  public.submit_homework(uuid),
  public.hatim_parts_of(uuid),
  public.take_hatim_part(uuid, int),
  public.release_hatim_part(uuid, int),
  public.complete_hatim_part(uuid, int)
to authenticated;
