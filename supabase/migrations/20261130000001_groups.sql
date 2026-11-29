-- Due: groups within a batch (24bcs is split into Group A and Group B).
-- Each person picks their group on first sign-in; each post is for one group or everyone.
-- Run after 20261125000002_jobs.sql.

-- Which groups a batch is split into. Empty = no groups (nobody is asked).
alter table private.allowed_batches add column groups text[] not null default '{}';
update private.allowed_batches set groups = '{A,B}' where batch = '24bcs';

create function private.batch_groups(b text) returns text[]
language sql stable security definer set search_path = '' as $$
  select coalesce((select groups from private.allowed_batches where batch = b), '{}')
$$;

-- The person's group. Null until they pick one.
alter table public.profiles add column group_name text;

-- Who a post is for: 'all', or one of its batch's groups.
alter table public.posts add column audience text not null default 'all';

-- The signed-in user's profile plus the groups they can pick from, in one call.
create function public.me() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'id', p.id, 'email', p.email, 'name', p.name, 'batch', p.batch, 'role', p.role,
    'group_name', p.group_name, 'groups', private.batch_groups(p.batch)
  )
  from public.profiles p where p.id = auth.uid()
$$;

-- Pick or change your group.
create function public.set_my_group(g text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  b text;
begin
  select batch into b from public.profiles where id = auth.uid();
  if b is null then
    raise exception 'not signed in';
  end if;
  if not (g = any (private.batch_groups(b))) then
    raise exception 'Pick one of your batch''s groups';
  end if;
  update public.profiles set group_name = g where id = auth.uid();
end
$$;

-- Runs after posts_before_insert/update (triggers fire in name order), so batch is already set.
create function private.posts_check_audience() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.audience := coalesce(nullif(btrim(new.audience), ''), 'all');
  if new.audience <> 'all' and not (new.audience = any (private.batch_groups(new.batch))) then
    raise exception 'That group doesn''t exist in your batch';
  end if;
  return new;
end
$$;

create trigger posts_check_audience
  before insert or update on public.posts
  for each row execute function private.posts_check_audience();

revoke execute on function private.batch_groups(text) from public;
revoke execute on function private.posts_check_audience() from public;
revoke execute on function public.me() from public, anon;
revoke execute on function public.set_my_group(text) from public, anon;
grant execute on function public.me() to authenticated;
grant execute on function public.set_my_group(text) to authenticated;

-- Snehangshu is in Group A.
update public.profiles set group_name = 'A' where email = 'snehangshu.24bcs10155@sst.scaler.com';
