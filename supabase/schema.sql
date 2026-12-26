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
