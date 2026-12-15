-- Abu Huraira School: results management foundation
-- Apply in Supabase SQL Editor after reviewing the policies below.
-- Uses the existing profiles, staff, teacher_assignments, and scores tables.

-- A computed total keeps CA + examination consistent in every client.
alter table public.scores
  add column if not exists total_score numeric
  generated always as (coalesce(ca_score, 0) + coalesce(exam_score, 0)) stored;

-- Enforce the agreed score ranges for new/updated rows.
-- NOT VALID avoids blocking deployment if historical rows need cleanup;
-- PostgreSQL still enforces these checks for new and updated rows.
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.scores'::regclass
      and conname = 'scores_ca_score_range'
  ) then
    alter table public.scores
      add constraint scores_ca_score_range
      check (ca_score is null or (ca_score >= 0 and ca_score <= 40)) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.scores'::regclass
      and conname = 'scores_exam_score_range'
  ) then
    alter table public.scores
      add constraint scores_exam_score_range
      check (exam_score is null or (exam_score >= 0 and exam_score <= 60)) not valid;
  end if;
end $$;

alter table public.scores enable row level security;

-- Admins retain full control over scores.
drop policy if exists "scores_admin_all" on public.scores;
create policy "scores_admin_all"
on public.scores
for all
to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid()
      and p.role = 'admin'
      and p.status = 'active'
  )
)
with check (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid()
      and p.role = 'admin'
      and p.status = 'active'
  )
);

-- Teachers can view only scores for students in a class/subject assigned to them.
drop policy if exists "scores_teacher_select_assigned" on public.scores;
create policy "scores_teacher_select_assigned"
on public.scores
for select
to authenticated
using (
  exists (
    select 1
    from public.students st
    join public.teacher_assignments ta on ta.class_id = st.class_id
    join public.staff sf on sf.id = ta.staff_id
    join public.profiles p on p.id = sf.profile_id
    where st.id = scores.student_id
      and ta.subject_id = scores.subject_id
      and sf.status = 'active'
      and p.id = auth.uid()
      and p.role = 'teacher'
      and p.status = 'active'
  )
);

-- Teachers can enter scores only for their own assigned class/subject.
drop policy if exists "scores_teacher_insert_assigned" on public.scores;
create policy "scores_teacher_insert_assigned"
on public.scores
for insert
to authenticated
with check (
  exists (
    select 1
    from public.students st
    join public.teacher_assignments ta on ta.class_id = st.class_id
    join public.staff sf on sf.id = ta.staff_id
    join public.profiles p on p.id = sf.profile_id
    where st.id = scores.student_id
      and ta.subject_id = scores.subject_id
      and sf.status = 'active'
      and p.id = auth.uid()
      and p.role = 'teacher'
      and p.status = 'active'
  )
);

drop policy if exists "scores_teacher_update_assigned" on public.scores;
create policy "scores_teacher_update_assigned"
on public.scores
for update
to authenticated
using (
  exists (
    select 1
    from public.students st
    join public.teacher_assignments ta on ta.class_id = st.class_id
    join public.staff sf on sf.id = ta.staff_id
    join public.profiles p on p.id = sf.profile_id
    where st.id = scores.student_id
      and ta.subject_id = scores.subject_id
      and sf.status = 'active'
      and p.id = auth.uid()
      and p.role = 'teacher'
      and p.status = 'active'
  )
)
with check (
  exists (
    select 1
    from public.students st
    join public.teacher_assignments ta on ta.class_id = st.class_id
    join public.staff sf on sf.id = ta.staff_id
    join public.profiles p on p.id = sf.profile_id
    where st.id = scores.student_id
      and ta.subject_id = scores.subject_id
      and sf.status = 'active'
      and p.id = auth.uid()
      and p.role = 'teacher'
      and p.status = 'active'
  )
);

-- Deliberately no teacher DELETE policy: teachers cannot erase submitted records.
