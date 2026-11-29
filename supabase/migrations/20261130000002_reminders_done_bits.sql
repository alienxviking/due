-- Due: reminders every 3 hours in the last 24 hours, "done" per person, and BITS assignments.
-- Run after 20261130000001_groups.sql.

-- ---------------------------------------------------------------------------
-- BITS assignments: for the whole batch, tagged separately.
-- ---------------------------------------------------------------------------
create or replace function private.posts_check_audience() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.audience := coalesce(nullif(btrim(new.audience), ''), 'all');
  if new.audience not in ('all', 'bits') and not (new.audience = any (private.batch_groups(new.batch))) then
    raise exception 'That group doesn''t exist in your batch';
  end if;
  return new;
end
$$;

-- ---------------------------------------------------------------------------
-- "Done": each person can tick off a deadline. Done = no more reminders for them.
-- ---------------------------------------------------------------------------
create table public.post_done (
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  post_id uuid not null references public.posts (id) on delete cascade,
  done_at timestamptz not null default now(),
  primary key (user_id, post_id)
);
create index post_done_post_idx on public.post_done (post_id);

alter table public.post_done enable row level security;

create policy "manage own done marks" on public.post_done
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

grant select, insert, delete on public.post_done to authenticated;

-- ---------------------------------------------------------------------------
-- Reminders: every 3 hours during the last 24 (at 24, 21, 18, 15, 12, 9, 6 and 3 hours left).
-- ---------------------------------------------------------------------------

-- Hours-left slot a deadline is in right now: 23h30m left -> 24, 4h left -> 6, 40m left -> 3.
create function private.reminder_slot(d timestamptz) returns int
language sql stable set search_path = '' as $$
  select (ceil(extract(epoch from (d - now())) / 10800.0) * 3)::int
$$;

-- The last slot a reminder went out for (null = none yet).
alter table public.posts add column last_reminder_slot int;

-- Keeps last_reminder_slot honest. Runs after the other "before" triggers (name order).
create function private.posts_reminder_slot() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    new.last_reminder_slot := null;
  elsif new.deadline is distinct from old.deadline or (new.status = 'approved' and old.status <> 'approved') then
    new.last_reminder_slot := null;           -- new date or newly live: start over
  elsif coalesce(current_setting('due.reminder_job', true), '') <> 'on' then
    new.last_reminder_slot := old.last_reminder_slot;  -- only the reminder job may change it
  end if;
  -- Goes live (or moves) inside the last 24 hours: that notification covers the current slot,
  -- so the next reminder waits for the next 3-hour mark.
  if new.last_reminder_slot is null and new.status = 'approved'
     and new.deadline > now() and new.deadline <= now() + interval '24 hours' then
    new.last_reminder_slot := private.reminder_slot(new.deadline);
  end if;
  return new;
end
$$;

create trigger posts_reminder_slot
  before insert or update on public.posts
  for each row execute function private.posts_reminder_slot();

alter table private.outbox drop constraint outbox_kind_check;
alter table private.outbox add constraint outbox_kind_check check (kind in (
  'submitted', 'approved', 'rejected', 'deadline_set', 'deadline_changed',
  'reminder_24h', 'reminder_2h', 'reminder'
));

-- Called every 5 minutes by private.tick(): queue a reminder for each post that reached a new slot.
create or replace function private.enqueue_reminders() returns int
language plpgsql security definer set search_path = '' as $$
declare
  n int;
begin
  perform set_config('due.reminder_job', 'on', true);
  with due as (
    update public.posts p
       set last_reminder_slot = private.reminder_slot(p.deadline)
     where p.status = 'approved'
       and p.deadline > now() and p.deadline <= now() + interval '24 hours'
       and private.reminder_slot(p.deadline) < coalesce(p.last_reminder_slot, 99)
    returning p.id
  )
  insert into private.outbox (kind, post_id) select 'reminder', id from due;
  get diagnostics n = row_count;
  perform set_config('due.reminder_job', '', true);
  return n;
end
$$;

-- Posts already inside their last 24 hours: start from the current slot instead of firing at once.
select set_config('due.reminder_job', 'on', false);
update public.posts
   set last_reminder_slot = private.reminder_slot(deadline)
 where status = 'approved' and deadline > now() and deadline <= now() + interval '24 hours';
select set_config('due.reminder_job', '', false);

revoke execute on function private.reminder_slot(timestamptz) from public;
revoke execute on function private.posts_reminder_slot() from public;
revoke execute on function private.enqueue_reminders() from public;
