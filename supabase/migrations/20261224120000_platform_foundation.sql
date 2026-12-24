revoke truncate, references, trigger on all tables in schema public
  from anon, authenticated;

alter default privileges in schema public
  revoke truncate, references, trigger on tables from anon, authenticated;

alter table public.profiles
  add column if not exists starts_at timestamptz;

alter table public.exam_sets
  add column if not exists verification_status text not null default 'unverified',
  add column if not exists source_url text,
  add column if not exists source_checked_at date,
  add column if not exists difficulty text;

alter table public.questions
  add column if not exists category text;

alter table public.user_exam_permissions
  add column if not exists starts_at timestamptz,
  add column if not exists expires_at timestamptz,
  add column if not exists max_attempts integer;

alter table public.exam_sets
  drop constraint if exists exam_sets_verification_status_check,
  add constraint exam_sets_verification_status_check
    check (verification_status in ('unverified', 'verified')),
  drop constraint if exists exam_sets_difficulty_check,
  add constraint exam_sets_difficulty_check
    check (difficulty is null or difficulty in ('easy', 'medium', 'hard'));

alter table public.user_exam_permissions
  drop constraint if exists user_exam_permissions_max_attempts_check,
  add constraint user_exam_permissions_max_attempts_check
    check (max_attempts is null or max_attempts > 0),
  drop constraint if exists user_exam_permissions_date_range_check,
  add constraint user_exam_permissions_date_range_check
    check (starts_at is null or expires_at is null or starts_at < expires_at);

create table if not exists public.roles (
  role_key text primary key
    check (role_key in ('super_admin', 'admin', 'member')),
  display_name text not null,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.permissions (
  permission_key text primary key,
  description text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.role_permissions (
  role_key text not null references public.roles(role_key) on delete cascade,
  permission_key text not null references public.permissions(permission_key) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (role_key, permission_key)
);

create table if not exists public.user_permissions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  permission_key text not null references public.permissions(permission_key) on delete cascade,
  effect text not null default 'grant' check (effect in ('grant', 'deny')),
  assigned_by uuid references public.profiles(id) on delete set null,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, permission_key)
);

create table if not exists public.permission_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.permission_group_members (
  group_id uuid not null references public.permission_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  assigned_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.permission_group_permissions (
  group_id uuid not null references public.permission_groups(id) on delete cascade,
  permission_key text not null references public.permissions(permission_key) on delete cascade,
  effect text not null default 'grant' check (effect in ('grant', 'deny')),
  created_at timestamptz not null default now(),
  primary key (group_id, permission_key)
);

create table if not exists public.permission_group_exam_permissions (
  group_id uuid not null references public.permission_groups(id) on delete cascade,
  exam_set_id uuid not null references public.exam_sets(id) on delete cascade,
  starts_at timestamptz,
  expires_at timestamptz,
  max_attempts integer,
  created_at timestamptz not null default now(),
  primary key (group_id, exam_set_id),
  check (max_attempts is null or max_attempts > 0),
  check (starts_at is null or expires_at is null or starts_at < expires_at)
);

create table if not exists public.exam_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  exam_set_id uuid not null references public.exam_sets(id) on delete restrict,
  status text not null default 'in_progress'
    check (status in ('in_progress', 'submitted', 'timed_out', 'cancelled')),
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  duration_seconds integer,
  created_at timestamptz not null default now(),
  check (duration_seconds is null or duration_seconds >= 0),
  check (submitted_at is null or submitted_at >= started_at)
);

create table if not exists public.user_answers (
  id uuid primary key default gen_random_uuid(),
  attempt_id uuid not null references public.exam_attempts(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete restrict,
  selected_choice_id uuid references public.choices(id) on delete set null,
  is_flagged boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (attempt_id, question_id)
);

create table if not exists public.exam_results (
  id uuid primary key default gen_random_uuid(),
  attempt_id uuid not null unique references public.exam_attempts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  exam_set_id uuid not null references public.exam_sets(id) on delete restrict,
  score numeric(8, 2) not null default 0 check (score >= 0),
  max_score numeric(8, 2) not null check (max_score >= 0),
  correct_count integer not null default 0 check (correct_count >= 0),
  incorrect_count integer not null default 0 check (incorrect_count >= 0),
  unanswered_count integer not null default 0 check (unanswered_count >= 0),
  percentage numeric(5, 2) not null default 0 check (percentage between 0 and 100),
  duration_seconds integer not null default 0 check (duration_seconds >= 0),
  subject_breakdown jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.question_references (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions(id) on delete cascade,
  source_title text not null,
  source_url text,
  published_date date,
  checked_at date not null,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action_key text not null,
  target_type text not null,
  target_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists questions_exam_set_order_idx
  on public.questions (exam_set_id, question_order);

create index if not exists choices_question_id_idx
  on public.choices (question_id);

create index if not exists permission_group_members_user_id_idx
  on public.permission_group_members (user_id, group_id);

create index if not exists permission_group_exam_permissions_exam_id_idx
  on public.permission_group_exam_permissions (exam_set_id, group_id);

create index if not exists exam_attempts_user_created_at_idx
  on public.exam_attempts (user_id, created_at desc);

create index if not exists exam_results_user_created_at_idx
  on public.exam_results (user_id, created_at desc);

create index if not exists question_references_question_id_idx
  on public.question_references (question_id);

insert into public.roles (role_key, display_name, description)
values
  ('super_admin', 'Super Admin', 'เจ้าของระบบและผู้มีสิทธิ์สูงสุด'),
  ('admin', 'Admin', 'ผู้ดูแลระบบตามสิทธิ์ที่ได้รับ'),
  ('member', 'Member', 'สมาชิกผู้เข้าสอบ')
on conflict (role_key) do nothing;

insert into public.permissions (permission_key, description)
values
  ('members.read', 'ดูข้อมูลสมาชิก'),
  ('members.approve', 'อนุมัติสมาชิก'),
  ('members.manage', 'จัดการสถานะและสิทธิ์สมาชิก'),
  ('admins.manage', 'จัดการบัญชีผู้ดูแลระบบ'),
  ('exams.read', 'ดูชุดข้อสอบที่ได้รับอนุญาต'),
  ('exams.manage', 'จัดการชุดข้อสอบและคลังคำถาม'),
  ('exams.publish', 'เผยแพร่ชุดข้อสอบที่ผ่านการตรวจสอบ'),
  ('results.read_own', 'ดูผลสอบของตนเอง'),
  ('results.read_all', 'ดูผลสอบของสมาชิกทั้งหมด'),
  ('reports.read', 'ดูรายงานและสถิติ'),
  ('audit.read', 'ดูประวัติการดำเนินการ'),
  ('system.manage', 'จัดการการตั้งค่าระบบ')
on conflict (permission_key) do nothing;

insert into public.role_permissions (role_key, permission_key)
select 'super_admin', permission_key
from public.permissions
on conflict (role_key, permission_key) do nothing;

create or replace function public.can_access_exam(p_exam_set_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select
    (select public.is_super_admin())
    or (
      exists (
        select 1
        from public.profiles p
        where p.id = (select auth.uid())
          and p.status = 'approved'
          and (p.starts_at is null or p.starts_at <= now())
          and (p.expires_at is null or p.expires_at > now())
      )
      and (
        exists (
          select 1
          from public.user_exam_permissions up
          where up.user_id = (select auth.uid())
            and up.exam_set_id = p_exam_set_id
            and (up.starts_at is null or up.starts_at <= now())
            and (up.expires_at is null or up.expires_at > now())
        )
        or exists (
          select 1
          from public.permission_group_members gm
          join public.permission_group_exam_permissions gp
            on gp.group_id = gm.group_id
          where gm.user_id = (select auth.uid())
            and gp.exam_set_id = p_exam_set_id
            and (gp.starts_at is null or gp.starts_at <= now())
            and (gp.expires_at is null or gp.expires_at > now())
        )
      )
    );
$function$;

revoke all on function public.is_super_admin() from public;
grant execute on function public.is_super_admin() to authenticated;
revoke all on function public.can_access_exam(uuid) from public;
grant execute on function public.can_access_exam(uuid) to authenticated;

alter table public.roles enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.user_permissions enable row level security;
alter table public.permission_groups enable row level security;
alter table public.permission_group_members enable row level security;
alter table public.permission_group_permissions enable row level security;
alter table public.permission_group_exam_permissions enable row level security;
alter table public.exam_attempts enable row level security;
alter table public.user_answers enable row level security;
alter table public.exam_results enable row level security;
alter table public.question_references enable row level security;
alter table public.audit_logs enable row level security;

drop policy if exists roles_read_authenticated on public.roles;
create policy roles_read_authenticated
  on public.roles for select to authenticated
  using (true);

drop policy if exists roles_manage_super_admin on public.roles;
create policy roles_manage_super_admin
  on public.roles for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists permissions_read_authenticated on public.permissions;
create policy permissions_read_authenticated
  on public.permissions for select to authenticated
  using (true);

drop policy if exists permissions_manage_super_admin on public.permissions;
create policy permissions_manage_super_admin
  on public.permissions for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists role_permissions_read_authenticated on public.role_permissions;
create policy role_permissions_read_authenticated
  on public.role_permissions for select to authenticated
  using (true);

drop policy if exists role_permissions_manage_super_admin on public.role_permissions;
create policy role_permissions_manage_super_admin
  on public.role_permissions for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists user_permissions_read_own on public.user_permissions;
create policy user_permissions_read_own
  on public.user_permissions for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_super_admin()));

drop policy if exists user_permissions_manage_super_admin on public.user_permissions;
create policy user_permissions_manage_super_admin
  on public.user_permissions for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists permission_groups_read_member on public.permission_groups;
create policy permission_groups_read_member
  on public.permission_groups for select to authenticated
  using (
    (select public.is_super_admin())
    or exists (
      select 1 from public.permission_group_members gm
      where gm.group_id = id and gm.user_id = (select auth.uid())
    )
  );

drop policy if exists permission_groups_manage_super_admin on public.permission_groups;
create policy permission_groups_manage_super_admin
  on public.permission_groups for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists permission_group_members_read_own on public.permission_group_members;
create policy permission_group_members_read_own
  on public.permission_group_members for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_super_admin()));

drop policy if exists permission_group_members_manage_super_admin on public.permission_group_members;
create policy permission_group_members_manage_super_admin
  on public.permission_group_members for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists permission_group_permissions_read_member on public.permission_group_permissions;
create policy permission_group_permissions_read_member
  on public.permission_group_permissions for select to authenticated
  using (
    (select public.is_super_admin())
    or exists (
      select 1 from public.permission_group_members gm
      where gm.group_id = permission_group_permissions.group_id
        and gm.user_id = (select auth.uid())
    )
  );

drop policy if exists permission_group_permissions_manage_super_admin on public.permission_group_permissions;
create policy permission_group_permissions_manage_super_admin
  on public.permission_group_permissions for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists permission_group_exam_permissions_read_member on public.permission_group_exam_permissions;
create policy permission_group_exam_permissions_read_member
  on public.permission_group_exam_permissions for select to authenticated
  using (
    (select public.is_super_admin())
    or exists (
      select 1 from public.permission_group_members gm
      where gm.group_id = permission_group_exam_permissions.group_id
        and gm.user_id = (select auth.uid())
    )
  );

drop policy if exists permission_group_exam_permissions_manage_super_admin on public.permission_group_exam_permissions;
create policy permission_group_exam_permissions_manage_super_admin
  on public.permission_group_exam_permissions for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists exam_sets_read_permitted on public.exam_sets;
create policy exam_sets_read_permitted
  on public.exam_sets for select to authenticated
  using (is_published is true and (select public.can_access_exam(id)));

drop policy if exists questions_read_permitted on public.questions;
create policy questions_read_permitted
  on public.questions for select to authenticated
  using (
    exists (
      select 1
      from public.exam_sets es
      where es.id = exam_set_id
        and es.is_published is true
        and (select public.can_access_exam(es.id))
    )
  );

drop policy if exists choices_read_permitted on public.choices;
create policy choices_read_permitted
  on public.choices for select to authenticated
  using (
    exists (
      select 1
      from public.questions q
      join public.exam_sets es on es.id = q.exam_set_id
      where q.id = question_id
        and es.is_published is true
        and (select public.can_access_exam(es.id))
    )
  );

drop policy if exists profiles_update_super_admin on public.profiles;
create policy profiles_update_super_admin
  on public.profiles for update to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists exam_attempts_read_own on public.exam_attempts;
create policy exam_attempts_read_own
  on public.exam_attempts for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_super_admin()));

drop policy if exists exam_attempts_manage_super_admin on public.exam_attempts;
create policy exam_attempts_manage_super_admin
  on public.exam_attempts for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists user_answers_read_own on public.user_answers;
create policy user_answers_read_own
  on public.user_answers for select to authenticated
  using (
    exists (
      select 1 from public.exam_attempts ea
      where ea.id = attempt_id
        and (ea.user_id = (select auth.uid()) or (select public.is_super_admin()))
    )
  );

drop policy if exists user_answers_manage_super_admin on public.user_answers;
create policy user_answers_manage_super_admin
  on public.user_answers for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists exam_results_read_own on public.exam_results;
create policy exam_results_read_own
  on public.exam_results for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_super_admin()));

drop policy if exists exam_results_manage_super_admin on public.exam_results;
create policy exam_results_manage_super_admin
  on public.exam_results for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists question_references_manage_super_admin on public.question_references;
create policy question_references_manage_super_admin
  on public.question_references for all to authenticated
  using ((select public.is_super_admin()))
  with check ((select public.is_super_admin()));

drop policy if exists audit_logs_read_super_admin on public.audit_logs;
create policy audit_logs_read_super_admin
  on public.audit_logs for select to authenticated
  using ((select public.is_super_admin()));

revoke all on table
  public.roles,
  public.permissions,
  public.role_permissions,
  public.user_permissions,
  public.permission_groups,
  public.permission_group_members,
  public.permission_group_permissions,
  public.permission_group_exam_permissions,
  public.exam_attempts,
  public.user_answers,
  public.exam_results,
  public.question_references,
  public.audit_logs
from public, anon, authenticated;

grant select on table
  public.roles,
  public.permissions,
  public.role_permissions,
  public.user_permissions,
  public.permission_groups,
  public.permission_group_members,
  public.permission_group_permissions,
  public.permission_group_exam_permissions,
  public.exam_attempts,
  public.user_answers,
  public.exam_results
to authenticated;

grant insert, update, delete on table
  public.roles,
  public.permissions,
  public.role_permissions,
  public.user_permissions,
  public.permission_groups,
  public.permission_group_members,
  public.permission_group_permissions,
  public.permission_group_exam_permissions,
  public.question_references
to authenticated;

grant select on table public.audit_logs to authenticated;

grant select on table public.exam_sets to authenticated;
grant insert, update, delete on table public.exam_sets to authenticated;

grant select (id, exam_set_id, question_text, difficulty, question_order, category)
  on table public.questions to authenticated;
grant insert, update, delete on table public.questions to authenticated;

grant select (id, question_id, choice_label, choice_text)
  on table public.choices to authenticated;
grant insert, update, delete on table public.choices to authenticated;

grant select on table public.user_exam_permissions to authenticated;
grant insert, update, delete on table public.user_exam_permissions to authenticated;
grant update (status, starts_at, expires_at) on table public.profiles to authenticated;
