-- Abu Huraira School: results management foundation
-- Uses the existing teacher/admin RLS policies and helper functions.
-- Do not add duplicate score policies here.

-- A generated total keeps CA + exam consistent in every client.
alter table public.scores
  add column if not exists total_score numeric
  generated always as (coalesce(ca_score, 0) + coalesce(exam_score, 0)) stored;

-- Enforce agreed score ranges for new/updated rows.
-- NOT VALID allows existing historical rows to be reviewed before validation;
-- PostgreSQL still checks new and updated rows.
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

-- Existing policies retained:
-- admin_full_access
-- teacher_scores_assigned_insert / read / update
-- These policies use is_school_admin() and teacher_can_access_score(...).
-- No replacement policies are created by this migration.
