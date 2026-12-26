-- Hoca-öğrenci mesajlaşması: her sohbet tam bir öğrenci ve bir hoca (ya da
-- kurucu) arasında. Grup ve öğrenci-öğrenci sohbeti kapalı.

revoke execute on function public.create_conversation(uuid, uuid[], text)
from public, anon, authenticated;

alter table public.conversations
  add column student_id uuid references public.profiles on delete cascade,
  add column staff_id uuid references public.profiles on delete cascade;

create unique index conversations_pair
on public.conversations (medrese_id, student_id, staff_id);

alter table public.conversation_members add column last_read_at timestamptz;

-- Bir sohbeti okumak başka sohbetin bildirimini okundu saymasın.
alter table public.notifications
  add column conversation_id uuid references public.conversations on delete cascade;

create function public.open_direct_chat(m uuid, other uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  mine public.member_role := public.my_role(m);
  theirs public.member_role := public.role_of(m, other);
  s uuid;
  t uuid;
  c uuid;
begin
  if mine = 'student' and theirs in ('owner', 'teacher') then
    s := auth.uid();
    t := other;
  elsif mine in ('owner', 'teacher') and theirs = 'student' then
    s := other;
    t := auth.uid();
  else
    raise exception 'not allowed';
  end if;
  insert into public.conversations (medrese_id, student_id, staff_id)
  values (m, s, t)
  on conflict (medrese_id, student_id, staff_id) do nothing;
  select id into c from public.conversations
  where medrese_id = m and student_id = s and staff_id = t;
  -- Medreseden ayrılıp dönen kişi eski sohbetine yeniden girer.
  insert into public.conversation_members (conversation_id, user_id)
  values (c, s), (c, t)
  on conflict do nothing;
  return c;
end $$;

-- Roller sonradan değişmiş olabilir; her mesajda yeniden bakılır.
create function public.can_send_message(c uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.conversations x
    where x.id = c
      and auth.uid() in (x.student_id, x.staff_id)
      and public.role_of(x.medrese_id, x.student_id) = 'student'
      and public.role_of(x.medrese_id, x.staff_id) in ('owner', 'teacher')
  )
$$;

drop policy "messages: members send" on public.messages;
create policy "messages: student and staff send" on public.messages
for insert to authenticated
with check (sender_id = auth.uid() and public.can_send_message(conversation_id));
create policy "messages: sender deletes" on public.messages
for delete to authenticated using (sender_id = auth.uid());

revoke insert on public.messages from anon, authenticated;
grant insert (conversation_id, body) on public.messages to authenticated;

create function public.mark_chat_read(c uuid) returns void
language sql security definer set search_path = '' as $$
  update public.conversation_members set last_read_at = now()
  where conversation_id = c and user_id = auth.uid();
  -- Okuyana sonraki mesaj için yeniden bildirim gitsin.
  update public.notifications set read_at = now()
  where user_id = auth.uid() and conversation_id = c and read_at is null
$$;

-- Medresedeki sohbetlerim, son mesaja göre; boş sohbetler gelmez.
create function public.my_chats(m uuid)
returns table (
  conversation_id uuid, other_id uuid, other_name text,
  last_body text, last_at timestamptz, last_mine boolean, unread int
)
language sql stable security definer set search_path = '' as $$
  select x.id, p.id, p.full_name, l.body, l.created_at,
    l.sender_id = auth.uid(),
    (select count(*)::int from public.messages u
     where u.conversation_id = x.id and u.sender_id <> auth.uid()
       and u.created_at > coalesce(cm.last_read_at, '-infinity'))
  from public.conversations x
  join public.conversation_members cm
    on cm.conversation_id = x.id and cm.user_id = auth.uid()
  join public.profiles p
    on p.id = case when x.student_id = auth.uid() then x.staff_id else x.student_id end
  cross join lateral (
    select body, created_at, sender_id from public.messages
    where conversation_id = x.id order by created_at desc limit 1
  ) l
  where x.medrese_id = m
  order by l.created_at desc
$$;

-- Metin Google'a gitmesin diye bildirim geneldir. Karşı taraf 10 dakika
-- içinde okumadığı bir mesaj bildirimi almışsa yenisi yazılmaz.
create function public.notify_message() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.notifications (user_id, medrese_id, kind, title, body, conversation_id)
  select case when x.student_id = new.sender_id then x.staff_id else x.student_id end,
    x.medrese_id, 'message', 'Yeni mesajın var', 'Okumak için dokun.', x.id
  from public.conversations x
  where x.id = new.conversation_id and x.student_id is not null
    and not exists (
      select 1 from public.notifications n
      where n.user_id = case when x.student_id = new.sender_id
                             then x.staff_id else x.student_id end
        and n.conversation_id = x.id
        and n.read_at is null and n.created_at > now() - interval '10 minutes'
    );
  return null;
end $$;

create trigger on_message_created
after insert on public.messages
for each row execute function public.notify_message();

select cron.schedule(
  'purge-reports', '35 0 * * *',
  $$delete from public.reports where created_at < now() - interval '2 years'$$
);

-- Şikayet (5651) --------------------------------------------------------------

alter table public.reports
  add column message_id uuid references public.messages on delete set null;

create function public.report_message(msg uuid, reason text, note text default '')
returns void
language plpgsql security definer set search_path = '' as $$
declare
  x public.messages;
begin
  select * into x from public.messages where id = msg;
  if x.id is null or not public.in_conversation(x.conversation_id)
    or x.sender_id = auth.uid() then
    raise exception 'not allowed';
  end if;
  insert into public.reports (message_id, reason, note, content, author_id)
  values (msg, report_message.reason, trim(report_message.note), x.body, x.sender_id);
end $$;

revoke execute on function
  public.open_direct_chat(uuid, uuid),
  public.can_send_message(uuid),
  public.mark_chat_read(uuid),
  public.my_chats(uuid),
  public.report_message(uuid, text, text)
from public, anon;
grant execute on function
  public.open_direct_chat(uuid, uuid),
  public.can_send_message(uuid),
  public.mark_chat_read(uuid),
  public.my_chats(uuid),
  public.report_message(uuid, text, text)
to authenticated;
