-- ĐÃ áp dụng lên project Supabase "MobileApp". File này chỉ để tham khảo và nộp bài.
create table public.schedules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind text not null check (kind in ('study','exam','shift','personal')),
  title text not null check (length(trim(title)) > 0),
  place text not null default '',
  note text not null default '',
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  remind_minutes int check (remind_minutes between 0 and 10080), -- null = không nhắc
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);
create index schedules_user_start on public.schedules(user_id, starts_at);

create table public.cases (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  driver text not null check (length(trim(driver)) > 0),
  summary text not null default '',
  owner text not null default '',
  seen boolean not null default false,
  eta_at timestamptz,
  submitted_at timestamptz,
  closed_at timestamptz,            -- null = đang mở
  created_at timestamptz not null default now(),
  unique (id, user_id)
);
create index cases_user_created on public.cases(user_id, created_at desc);

create table public.case_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  case_id uuid not null,
  source text not null,
  body text not null check (length(trim(body)) between 1 and 6000),
  received_at timestamptz not null default now(),
  foreign key (case_id, user_id) references public.cases(id, user_id) on delete cascade
);
create index case_messages_case on public.case_messages(case_id, user_id);
create index case_messages_user on public.case_messages(user_id);

create table public.user_settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  theme text not null default 'system' check (theme in ('system','light','dark')),
  color bigint not null default 4285880200, -- 0xff755788
  background text not null default 'none' check (background in ('none','mist','dusk'))
);

-- Mỗi người chỉ đọc/ghi được dòng của chính mình.
alter table public.schedules enable row level security;
alter table public.cases enable row level security;
alter table public.case_messages enable row level security;
alter table public.user_settings enable row level security;

create policy own_rows on public.schedules for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy own_rows on public.cases for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy own_rows on public.case_messages for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy own_rows on public.user_settings for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

revoke all on public.schedules, public.cases, public.case_messages, public.user_settings from anon;
grant select, insert, update, delete
  on public.schedules, public.cases, public.case_messages, public.user_settings to authenticated;

-- Đợt 2 (ĐÃ áp dụng): các lịch tạo cùng lúc bằng "lặp hằng tuần" có chung series_id. null = lịch lẻ.
alter table public.schedules add column series_id uuid;
create index schedules_user_series on public.schedules(user_id, series_id) where series_id is not null;

-- Đợt 4 (ĐÃ áp dụng 26/12/2026): hồ sơ người dùng, tự tạo khi đăng ký.
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 80),
  student_id text not null default '' check (char_length(student_id) <= 20),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
create policy profiles_select_own on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy profiles_update_own on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
grant select, update (full_name, student_id, updated_at) on public.profiles to authenticated;

-- Trigger: đăng ký xong thì tạo hồ sơ từ họ tên / MSSV gửi kèm lúc signUp (data: {full_name, student_id}).
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, student_id)
  values (new.id,
          left(coalesce(new.raw_user_meta_data->>'full_name', ''), 80),
          left(coalesce(new.raw_user_meta_data->>'student_id', ''), 20));
  return new;
end $$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();
insert into public.profiles (id) select id from auth.users on conflict do nothing;

-- Đợt 6 (ĐÃ áp dụng 27/12/2026): bài tập / deadline, điểm danh, thống kê tuần.
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 200),
  subject text not null default '' check (char_length(subject) <= 120),
  note text not null default '' check (char_length(note) <= 1000),
  due_at timestamptz not null,
  remind_minutes int check (remind_minutes in (0, 5, 15, 30, 60, 1440)),
  done_at timestamptz,
  created_at timestamptz not null default now()
);
create index tasks_user_due on public.tasks (user_id, due_at);
alter table public.tasks enable row level security;
create policy own_rows on public.tasks for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
grant select, insert, update, delete on public.tasks to authenticated;

create table public.attendance (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  schedule_id uuid not null unique references public.schedules(id) on delete cascade,
  status text not null check (status in ('present', 'absent', 'late')),
  note text not null default '' check (char_length(note) <= 300),
  marked_at timestamptz not null default now()
);
create index attendance_user on public.attendance (user_id);
alter table public.attendance enable row level security;
create policy own_rows on public.attendance for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id
    and exists (select 1 from public.schedules s where s.id = schedule_id and s.user_id = (select auth.uid())));
grant select, insert, update, delete on public.attendance to authenticated;

create function public.weekly_stats(week_start date)
returns table (kind text, sessions int, minutes int)
language sql stable security invoker set search_path = '' as $$
  select s.kind, count(*)::int,
         coalesce(sum(extract(epoch from (s.ends_at - s.starts_at)) / 60), 0)::int
  from public.schedules s
  where s.starts_at >= (week_start::timestamp at time zone 'Asia/Ho_Chi_Minh')
    and s.starts_at <  ((week_start + 7)::timestamp at time zone 'Asia/Ho_Chi_Minh')
  group by s.kind
  order by s.kind;
$$;

create function public.attendance_summary()
returns table (title text, total int, present int, late int, absent int, unmarked int, absent_rate numeric)
language sql stable security invoker set search_path = '' as $$
  select s.title,
         count(*)::int,
         count(*) filter (where a.status = 'present')::int,
         count(*) filter (where a.status = 'late')::int,
         count(*) filter (where a.status = 'absent')::int,
         count(*) filter (where a.id is null)::int,
         round(100.0 * count(*) filter (where a.status = 'absent') / count(*), 1)
  from public.schedules s
  left join public.attendance a on a.schedule_id = s.id
  where s.kind = 'study' and s.starts_at < now()
  group by s.title
  order by s.title;
$$;
revoke execute on function public.weekly_stats(date), public.attendance_summary() from public, anon;
grant execute on function public.weekly_stats(date), public.attendance_summary() to authenticated;
