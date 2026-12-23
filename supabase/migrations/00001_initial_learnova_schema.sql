-- ============================================================================
-- LEARNOVA: INITIAL PRODUCTION SCHEMA, STORAGE & ROW LEVEL SECURITY
-- Migration: 00001_initial_learnova_schema.sql
-- ============================================================================

create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1. ENUM TYPES
-- ----------------------------------------------------------------------------
do $$ begin
  create type public.user_role_enum as enum ('student', 'recruiter', 'admin');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.recruiter_verification_enum as enum ('pending', 'verified', 'rejected', 'suspended');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.skill_level_enum as enum ('beginner', 'elementary', 'intermediate', 'advanced', 'professional');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.difficulty_level_enum as enum ('beginner', 'intermediate', 'advanced', 'professional');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.ocr_status_enum as enum ('queued', 'processing', 'needs_review', 'verified', 'failed');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.work_mode_enum as enum ('remote', 'onsite', 'hybrid');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.employment_type_enum as enum ('full_time', 'part_time', 'internship', 'contract', 'freelance');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.job_status_enum as enum ('draft', 'pending_approval', 'published', 'closed', 'rejected');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.application_status_enum as enum (
    'submitted',
    'under_review',
    'shortlisted',
    'interview_scheduled',
    'offered',
    'hired',
    'rejected',
    'withdrawn'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.notification_category_enum as enum (
    'career_recommendation',
    'semester_reminder',
    'ocr_completed',
    'new_learning_module',
    'learning_milestone',
    'assessment_result',
    'job_match',
    'application_update',
    'interview_invitation'
  );
exception when duplicate_object then null; end $$;

-- ----------------------------------------------------------------------------
-- 2. UNIVERSITIES & DEPARTMENTS
-- ----------------------------------------------------------------------------
create table if not exists public.universities (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  short_name text,
  country text not null default 'Bangladesh',
  website_url text,
  max_gpa numeric(4,2) not null default 4.00 check (max_gpa > 0 and max_gpa <= 10.00),
  grading_scale jsonb not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.departments (
  id uuid primary key default gen_random_uuid(),
  university_id uuid references public.universities(id) on delete cascade,
  code text not null,
  name text not null,
  degree_offered text not null default 'B.Sc. in Computer Science & Engineering',
  default_total_semesters int not null default 8 check (default_total_semesters between 1 and 16),
  created_at timestamptz not null default now(),
  unique (university_id, code)
);

-- ----------------------------------------------------------------------------
-- 3. AUTHENTICATION, PROFILES & COMPANIES
-- ----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null default '',
  full_name text not null default '',
  avatar_url text,
  role text not null default 'student',
  country text not null default 'Bangladesh',
  preferred_language text not null default 'en',
  onboarding_completed boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Safely upgrade pre-existing `public.profiles` tables (e.g. from starter templates)
alter table public.profiles add column if not exists email text default '';
alter table public.profiles add column if not exists full_name text default '';
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles add column if not exists role text default 'student';
alter table public.profiles add column if not exists country text not null default 'Bangladesh';
alter table public.profiles add column if not exists preferred_language text not null default 'en';
alter table public.profiles add column if not exists onboarding_completed boolean not null default false;
alter table public.profiles add column if not exists is_active boolean not null default true;
alter table public.profiles add column if not exists created_at timestamptz not null default now();
alter table public.profiles add column if not exists updated_at timestamptz not null default now();

-- Backfill email from auth.users and remove incompatible legacy role CHECK constraints
do $$
declare
  rec record;
begin
  update public.profiles p
  set email = coalesce(u.email, '')
  from auth.users u
  where p.id = u.id
    and (p.email is null or p.email = '');

  -- Normalize legacy template roles (such as 'customer') to 'student'
  for rec in
    select con.conname
    from pg_constraint con
    join pg_class rel on rel.oid = con.conrelid
    join pg_namespace nsp on nsp.oid = rel.relnamespace
    where nsp.nspname = 'public'
      and rel.relname = 'profiles'
      and con.contype = 'c'
      and pg_get_constraintdef(con.oid) ilike '%role%'
  loop
    execute format('alter table public.profiles drop constraint if exists %I;', rec.conname);
  end loop;

  update public.profiles
  set role = 'student'
  where role is null or role::text not in ('student', 'recruiter', 'admin');
end $$;

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  logo_url text,
  website_url text,
  industry text not null default 'Technology',
  company_size text,
  headquarters text,
  description text,
  is_verified boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.student_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  university_id uuid references public.universities(id) on delete set null,
  university_name_custom text,
  department_id uuid references public.departments(id) on delete set null,
  department_name_custom text,
  student_id_number text,
  degree_name text not null default 'B.Sc.',
  academic_session text,
  total_semesters int not null default 8 check (total_semesters between 1 and 16),
  completed_semesters int not null default 0 check (completed_semesters >= 0),
  current_semester int not null default 1 check (current_semester >= 1),
  expected_graduation_year int check (expected_graduation_year between 2020 and 2045),
  current_cgpa numeric(4,2) check (current_cgpa >= 0 and current_cgpa <= 10.00),
  normalized_cgpa numeric(5,4) check (normalized_cgpa >= 0 and normalized_cgpa <= 1.0000),
  grading_scale_override jsonb,
  work_environment_pref text,
  collaboration_pref text check (collaboration_pref in ('individual', 'collaborative', 'balanced')),
  research_vs_practical_pref text check (research_vs_practical_pref in ('research', 'practical', 'balanced')),
  employment_vs_freelance_pref text check (employment_vs_freelance_pref in ('employment', 'freelancing', 'both')),
  work_mode_pref public.work_mode_enum default 'hybrid',
  preferred_industries text[] not null default '{}',
  learning_streak_days int not null default 0 check (learning_streak_days >= 0),
  last_learning_activity_at timestamptz,
  total_learning_minutes int not null default 0 check (total_learning_minutes >= 0),
  career_readiness_score numeric(5,2) not null default 0 check (career_readiness_score between 0 and 100),
  is_discoverable_by_recruiters boolean not null default true,
  cv_storage_path text,
  portfolio_url text,
  github_url text,
  linkedin_url text,
  bio text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint completed_lte_total check (completed_semesters <= total_semesters)
);

create table if not exists public.recruiter_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  company_id uuid references public.companies(id) on delete set null,
  job_title text,
  work_email text,
  phone text,
  verification_status public.recruiter_verification_enum not null default 'pending',
  verification_notes text,
  verified_by uuid references public.profiles(id) on delete set null,
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 4. ACADEMICS, DOCUMENTS & OCR
-- ----------------------------------------------------------------------------
create table if not exists public.academic_courses (
  id uuid primary key default gen_random_uuid(),
  department_id uuid references public.departments(id) on delete cascade,
  course_code text not null,
  course_title text not null,
  subject_domain text not null check (
    subject_domain in (
      'mathematics',
      'programming',
      'data_structures',
      'algorithms',
      'databases',
      'software_engineering',
      'computer_networks',
      'statistics',
      'ai_ml',
      'design',
      'security',
      'cloud_devops',
      'elective',
      'general'
    )
  ),
  default_credits numeric(3,1) not null default 3.0 check (default_credits > 0),
  created_at timestamptz not null default now()
);

create table if not exists public.uploaded_documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  document_type text not null check (document_type in ('transcript', 'grade_sheet', 'cv', 'portfolio', 'verification')),
  storage_bucket text not null,
  storage_path text not null,
  original_filename text not null,
  mime_type text not null,
  file_size_bytes bigint not null check (file_size_bytes > 0 and file_size_bytes <= 15728640),
  sha256_hash text,
  created_at timestamptz not null default now(),
  unique (storage_bucket, storage_path)
);

create table if not exists public.ocr_extractions (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.uploaded_documents(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status public.ocr_status_enum not null default 'queued',
  raw_text text,
  extracted_json jsonb not null default '{}',
  overall_confidence numeric(4,3) check (overall_confidence between 0 and 1),
  uncertain_fields jsonb not null default '[]',
  detected_university text,
  detected_semester text,
  detected_gpa numeric(4,2),
  error_message text,
  reviewed_by_user boolean not null default false,
  verified_at timestamptz,
  processing_time_ms int,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.academic_semesters (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  semester_number int not null check (semester_number between 1 and 16),
  semester_label text not null,
  academic_year text,
  semester_gpa numeric(4,2) not null check (semester_gpa >= 0 and semester_gpa <= 10.00),
  normalized_gpa numeric(5,4) not null check (normalized_gpa between 0 and 1),
  total_credits numeric(4,1) not null default 0 check (total_credits >= 0),
  earned_credits numeric(4,1) not null default 0 check (earned_credits >= 0),
  source_document_id uuid references public.uploaded_documents(id) on delete set null,
  source_ocr_id uuid references public.ocr_extractions(id) on delete set null,
  is_verified boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (student_id, semester_number),
  unique (student_id, semester_label)
);

create table if not exists public.academic_results (
  id uuid primary key default gen_random_uuid(),
  semester_id uuid not null references public.academic_semesters(id) on delete cascade,
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  catalog_course_id uuid references public.academic_courses(id) on delete set null,
  course_code text not null,
  course_title text not null,
  subject_domain text not null default 'general',
  credits numeric(3,1) not null check (credits > 0 and credits <= 12),
  letter_grade text not null,
  grade_point numeric(4,2) not null check (grade_point >= 0 and grade_point <= 10.00),
  normalized_grade numeric(5,4) not null check (normalized_grade between 0 and 1),
  marks_obtained numeric(5,2) check (marks_obtained between 0 and 100),
  ocr_confidence numeric(4,3) check (ocr_confidence between 0 and 1),
  is_manually_edited boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (semester_id, course_code)
);

-- ----------------------------------------------------------------------------
-- 5. INTERESTS, SKILLS, CAREER TAXONOMY & STUDENT PROJECTS
-- ----------------------------------------------------------------------------
create table if not exists public.interest_categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null unique,
  description text,
  display_order int not null default 0,
  sample_questions jsonb not null default '[]',
  created_at timestamptz not null default now()
);

create table if not exists public.student_interests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  category_id uuid not null references public.interest_categories(id) on delete cascade,
  likert_score int not null check (likert_score between 1 and 5),
  normalized_score numeric(5,4) not null check (normalized_score between 0 and 1),
  question_responses jsonb not null default '{}',
  updated_at timestamptz not null default now(),
  unique (student_id, category_id)
);

create table if not exists public.skills (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null unique,
  category text not null,
  is_custom boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.career_tracks (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null unique,
  category text not null,
  short_description text not null,
  full_description text not null,
  icon_key text not null default 'code',
  market_demand text not null default 'High',
  relevant_subjects text[] not null default '{}',
  sample_projects jsonb not null default '[]',
  career_opportunities jsonb not null default '[]',
  assessment_criteria jsonb not null default '{}',
  is_active boolean not null default true,
  display_order int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.career_track_skills (
  id uuid primary key default gen_random_uuid(),
  career_track_id uuid not null references public.career_tracks(id) on delete cascade,
  skill_id uuid not null references public.skills(id) on delete cascade,
  importance_weight numeric(4,3) not null default 1.000 check (importance_weight > 0 and importance_weight <= 2.000),
  target_proficiency_level public.skill_level_enum not null default 'intermediate',
  target_proficiency_score int not null default 75 check (target_proficiency_score between 10 and 100),
  is_core boolean not null default true,
  unique (career_track_id, skill_id)
);

create table if not exists public.student_skills (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  skill_id uuid not null references public.skills(id) on delete cascade,
  proficiency_level public.skill_level_enum not null default 'beginner',
  proficiency_score int not null default 20 check (proficiency_score between 0 and 100),
  self_rated_score int check (self_rated_score between 0 and 100),
  verified_assessment_score int check (verified_assessment_score between 0 and 100),
  is_assessment_verified boolean not null default false,
  source text not null default 'self_reported' check (source in ('self_reported', 'assessment', 'project_verified')),
  updated_at timestamptz not null default now(),
  unique (student_id, skill_id),
  -- Enforce Section 9: Professional proficiency cannot exist without verified assessment or project evaluation
  constraint professional_requires_verification check (
    proficiency_level <> 'professional' or is_assessment_verified = true
  )
);

create table if not exists public.student_projects (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  career_track_id uuid references public.career_tracks(id) on delete set null,
  title text not null,
  description text not null,
  role text,
  tech_stack text[] not null default '{}',
  repository_url text,
  live_demo_url text,
  status text not null default 'completed' check (status in ('in_progress', 'completed')),
  started_at date,
  completed_at date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 6. ML RECOMMENDATION ENGINE & HISTORY
-- ----------------------------------------------------------------------------
create table if not exists public.ml_model_versions (
  id uuid primary key default gen_random_uuid(),
  version_tag text not null unique,
  model_type text not null,
  metrics jsonb not null default '{}',
  feature_schema jsonb not null default '{}',
  is_active boolean not null default false,
  trained_by uuid references public.profiles(id) on delete set null,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.recommendation_features (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  trigger_event text not null check (
    trigger_event in ('onboarding', 'semester_update', 'skill_assessment', 'manual_refresh', 'final_semester')
  ),
  semester_number int,
  academic_features jsonb not null default '{}',
  interest_features jsonb not null default '{}',
  skill_features jsonb not null default '{}',
  preference_features jsonb not null default '{}',
  trend_features jsonb not null default '{}',
  model_version text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.recommendation_history (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  feature_snapshot_id uuid references public.recommendation_features(id) on delete set null,
  semester_number int,
  is_final_semester_report boolean not null default false,
  trigger_source text not null,
  model_version text not null,
  top_tracks_snapshot jsonb not null,
  change_summary text,
  delta_analysis jsonb not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.career_recommendations (
  id uuid primary key default gen_random_uuid(),
  history_id uuid not null references public.recommendation_history(id) on delete cascade,
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  career_track_id uuid not null references public.career_tracks(id) on delete restrict,
  rank_position int not null check (rank_position between 1 and 3),
  compatibility_score numeric(5,2) not null check (compatibility_score between 0 and 100),
  academic_compatibility numeric(5,2) not null check (academic_compatibility between 0 and 100),
  interest_compatibility numeric(5,2) not null check (interest_compatibility between 0 and 100),
  skill_compatibility numeric(5,2) not null check (skill_compatibility between 0 and 100),
  strengths text[] not null default '{}',
  weaknesses text[] not null default '{}',
  skill_gaps text[] not null default '{}',
  explanation text not null,
  feature_contributions jsonb not null default '{}',
  is_current boolean not null default true,
  created_at timestamptz not null default now(),
  unique (history_id, rank_position),
  unique (history_id, career_track_id)
);

create table if not exists public.student_selected_tracks (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  career_track_id uuid not null references public.career_tracks(id) on delete restrict,
  is_primary boolean not null default true,
  selected_from_recommendation_id uuid references public.career_recommendations(id) on delete set null,
  selection_reason text,
  selected_at timestamptz not null default now(),
  deselected_at timestamptz
);

create unique index if not exists idx_student_active_primary_track
  on public.student_selected_tracks (student_id)
  where is_primary = true and deselected_at is null;

-- ----------------------------------------------------------------------------
-- 7. LEARNING MANAGEMENT, YOUTUBE & ASSESSMENTS
-- ----------------------------------------------------------------------------
create table if not exists public.learning_paths (
  id uuid primary key default gen_random_uuid(),
  career_track_id uuid not null references public.career_tracks(id) on delete cascade,
  title text not null,
  description text not null,
  estimated_hours int not null default 40 check (estimated_hours > 0),
  version int not null default 1,
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.learning_modules (
  id uuid primary key default gen_random_uuid(),
  learning_path_id uuid not null references public.learning_paths(id) on delete cascade,
  career_track_id uuid not null references public.career_tracks(id) on delete cascade,
  title text not null,
  description text not null,
  difficulty public.difficulty_level_enum not null,
  module_order int not null check (module_order >= 1),
  learning_objectives text[] not null default '{}',
  prerequisite_module_ids uuid[] not null default '{}',
  practical_exercises jsonb not null default '[]',
  capstone_project_prompt jsonb not null default '{}',
  estimated_minutes int not null default 120 check (estimated_minutes > 0),
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (learning_path_id, module_order)
);

create table if not exists public.learning_resources (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null references public.learning_modules(id) on delete cascade,
  resource_type text not null check (resource_type in ('article', 'documentation', 'exercise', 'project_guide', 'cheatsheet')),
  title text not null,
  description text,
  url text,
  content_markdown text,
  estimated_minutes int not null default 20 check (estimated_minutes > 0),
  resource_order int not null default 1,
  is_approved boolean not null default true,
  approved_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.youtube_videos (
  id uuid primary key default gen_random_uuid(),
  youtube_video_id text not null,
  playlist_id text,
  career_track_id uuid not null references public.career_tracks(id) on delete cascade,
  module_id uuid references public.learning_modules(id) on delete set null,
  title text not null,
  description text,
  thumbnail_url text,
  channel_title text not null,
  channel_id text,
  duration_seconds int check (duration_seconds >= 0),
  difficulty public.difficulty_level_enum not null default 'beginner',
  playlist_position int not null default 0,
  is_approved boolean not null default true,
  curated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (youtube_video_id, career_track_id)
);

create table if not exists public.student_learning_progress (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  career_track_id uuid not null references public.career_tracks(id) on delete cascade,
  module_id uuid references public.learning_modules(id) on delete cascade,
  resource_id uuid references public.learning_resources(id) on delete cascade,
  youtube_video_id uuid references public.youtube_videos(id) on delete cascade,
  status text not null default 'in_progress' check (status in ('not_started', 'in_progress', 'completed')),
  watch_seconds int not null default 0 check (watch_seconds >= 0),
  completion_percentage numeric(5,2) not null default 0 check (completion_percentage between 0 and 100),
  is_bookmarked boolean not null default false,
  completed_at timestamptz,
  last_accessed_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.assessments (
  id uuid primary key default gen_random_uuid(),
  career_track_id uuid not null references public.career_tracks(id) on delete cascade,
  module_id uuid references public.learning_modules(id) on delete set null,
  skill_id uuid references public.skills(id) on delete set null,
  title text not null,
  description text not null,
  assessment_type text not null check (assessment_type in ('mcq', 'practical', 'project')),
  difficulty public.difficulty_level_enum not null,
  passing_score numeric(5,2) not null default 70.00 check (passing_score between 1 and 100),
  time_limit_minutes int check (time_limit_minutes > 0),
  max_attempts int check (max_attempts > 0),
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.assessment_questions (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.assessments(id) on delete cascade,
  question_order int not null check (question_order >= 1),
  question_type text not null default 'mcq' check (question_type in ('mcq', 'practical_prompt')),
  prompt text not null,
  code_snippet text,
  options jsonb not null default '[]',
  correct_option_index int,
  rubric jsonb not null default '{}',
  explanation text,
  points int not null default 1 check (points > 0),
  skill_id uuid references public.skills(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (assessment_id, question_order)
);

create table if not exists public.assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.assessments(id) on delete cascade,
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  answers jsonb not null default '{}',
  score_percentage numeric(5,2) check (score_percentage between 0 and 100),
  earned_points int check (earned_points >= 0),
  total_points int check (total_points >= 0),
  passed boolean,
  awarded_skill_level public.skill_level_enum,
  feedback jsonb not null default '{}'
);

create table if not exists public.project_submissions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  module_id uuid references public.learning_modules(id) on delete set null,
  assessment_id uuid references public.assessments(id) on delete set null,
  title text not null,
  description text not null,
  repository_url text not null,
  live_url text,
  attachment_storage_path text,
  evaluation_status text not null default 'submitted' check (
    evaluation_status in ('submitted', 'under_review', 'approved', 'changes_requested')
  ),
  score_percentage numeric(5,2) check (score_percentage between 0 and 100),
  reviewer_feedback text,
  evaluated_by uuid references public.profiles(id) on delete set null,
  submitted_at timestamptz not null default now(),
  evaluated_at timestamptz
);

-- ----------------------------------------------------------------------------
-- 8. RECRUITMENT & JOB MARKETPLACE
-- ----------------------------------------------------------------------------
create table if not exists public.job_posts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  recruiter_id uuid not null references public.recruiter_profiles(user_id) on delete cascade,
  career_track_id uuid references public.career_tracks(id) on delete set null,
  title text not null,
  description text not null,
  responsibilities text[] not null default '{}',
  experience_min_years numeric(3,1) not null default 0 check (experience_min_years >= 0),
  experience_max_years numeric(3,1) check (experience_max_years >= 0),
  education_requirement text,
  min_cgpa numeric(4,2) check (min_cgpa >= 0 and min_cgpa <= 10.00),
  salary_min numeric(12,2) check (salary_min >= 0),
  salary_max numeric(12,2) check (salary_max >= 0),
  salary_currency text not null default 'BDT',
  employment_type public.employment_type_enum not null default 'full_time',
  work_mode public.work_mode_enum not null default 'hybrid',
  location text not null,
  application_deadline timestamptz not null,
  status public.job_status_enum not null default 'draft',
  approved_by uuid references public.profiles(id) on delete set null,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint valid_salary_range check (salary_max is null or salary_min is null or salary_max >= salary_min)
);

create table if not exists public.job_required_skills (
  id uuid primary key default gen_random_uuid(),
  job_post_id uuid not null references public.job_posts(id) on delete cascade,
  skill_id uuid not null references public.skills(id) on delete cascade,
  is_required boolean not null default true,
  min_proficiency_level public.skill_level_enum not null default 'intermediate',
  min_proficiency_score int not null default 60 check (min_proficiency_score between 0 and 100),
  weight numeric(4,3) not null default 1.000 check (weight > 0 and weight <= 2.000),
  unique (job_post_id, skill_id)
);

create table if not exists public.job_applications (
  id uuid primary key default gen_random_uuid(),
  job_post_id uuid not null references public.job_posts(id) on delete cascade,
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  cv_storage_path text not null,
  portfolio_url text,
  cover_letter text,
  compatibility_score numeric(5,2) not null check (compatibility_score between 0 and 100),
  matching_breakdown jsonb not null default '{}',
  status public.application_status_enum not null default 'submitted',
  interview_scheduled_at timestamptz,
  interview_notes text,
  recruiter_feedback text,
  applied_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (job_post_id, student_id)
);

create table if not exists public.saved_jobs (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  job_post_id uuid not null references public.job_posts(id) on delete cascade,
  saved_at timestamptz not null default now(),
  unique (student_id, job_post_id)
);

create table if not exists public.recruiter_shortlists (
  id uuid primary key default gen_random_uuid(),
  recruiter_id uuid not null references public.recruiter_profiles(user_id) on delete cascade,
  job_post_id uuid not null references public.job_posts(id) on delete cascade,
  student_id uuid not null references public.student_profiles(user_id) on delete cascade,
  notes text,
  match_score numeric(5,2) check (match_score between 0 and 100),
  created_at timestamptz not null default now(),
  unique (job_post_id, student_id)
);

-- ----------------------------------------------------------------------------
-- 9. PLATFORM NOTIFICATIONS, ACTIVITY & AUDIT LOGS
-- ----------------------------------------------------------------------------
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  category public.notification_category_enum not null,
  title text not null,
  body text not null,
  action_route text,
  payload jsonb not null default '{}',
  is_read boolean not null default false,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.user_activity (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  activity_type text not null,
  entity_type text,
  entity_id uuid,
  duration_seconds int not null default 0 check (duration_seconds >= 0),
  metadata jsonb not null default '{}',
  activity_date date not null default current_date,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  actor_role public.user_role_enum,
  action text not null,
  target_table text not null,
  target_id uuid,
  old_values jsonb,
  new_values jsonb,
  ip_address text,
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- 10. PERFORMANCE INDEXES
-- ----------------------------------------------------------------------------
create index if not exists idx_academic_semesters_student on public.academic_semesters(student_id, semester_number);
create index if not exists idx_academic_results_student on public.academic_results(student_id, subject_domain);
create index if not exists idx_student_skills_student on public.student_skills(student_id);
create index if not exists idx_career_recommendations_current on public.career_recommendations(student_id, is_current);
create index if not exists idx_recommendation_history_student on public.recommendation_history(student_id, created_at desc);
create index if not exists idx_learning_modules_track on public.learning_modules(career_track_id, difficulty, module_order);
create index if not exists idx_youtube_videos_track on public.youtube_videos(career_track_id, module_id, playlist_position);
create index if not exists idx_learning_progress_student on public.student_learning_progress(student_id, career_track_id);
create index if not exists idx_job_posts_published on public.job_posts(status, application_deadline, career_track_id);
create index if not exists idx_job_applications_student on public.job_applications(student_id, applied_at desc);
create index if not exists idx_job_applications_job on public.job_applications(job_post_id, status);
create index if not exists idx_notifications_user_unread on public.notifications(user_id, is_read, created_at desc);
create index if not exists idx_user_activity_user_date on public.user_activity(user_id, activity_date desc);

-- ----------------------------------------------------------------------------
-- 11. TRIGGERS & SERVER-SIDE AUTHORIZATION FUNCTIONS
-- ----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

do $$ declare
  t text;
begin
  foreach t in array array[
    'universities',
    'profiles',
    'companies',
    'student_profiles',
    'recruiter_profiles',
    'ocr_extractions',
    'academic_semesters',
    'academic_results',
    'student_projects',
    'career_tracks',
    'learning_paths',
    'learning_modules',
    'youtube_videos',
    'assessments',
    'job_posts',
    'job_applications'
  ] loop
    execute format('drop trigger if exists trg_%I_updated_at on public.%I;', t, t);
    execute format(
      'create trigger trg_%I_updated_at before update on public.%I for each row execute function public.set_updated_at();',
      t, t
    );
  end loop;
end $$;

-- Authoritative role lookup (handles both text and user_role_enum columns safely)
create or replace function public.current_user_role()
returns public.user_role_enum
language sql
stable
security definer
set search_path = public
as $$
  select case (select role::text from public.profiles where id = auth.uid())
    when 'admin' then 'admin'::public.user_role_enum
    when 'recruiter' then 'recruiter'::public.user_role_enum
    else 'student'::public.user_role_enum
  end;
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (
      select role::text = 'admin' and coalesce(is_active, true) = true
      from public.profiles
      where id = auth.uid()
    ),
    false
  );
$$;

create or replace function public.is_verified_recruiter()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    join public.recruiter_profiles rp on rp.user_id = p.id
    where p.id = auth.uid()
      and p.role::text = 'recruiter'
      and coalesce(p.is_active, true) = true
      and rp.verification_status = 'verified'
  );
$$;

-- Prevent non-admin users from escalating their own role or active status
create or replace function public.prevent_profile_privilege_escalation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    if new.role::text is distinct from old.role::text then
      raise exception 'Unauthorized: cannot change account role.';
    end if;
    if new.is_active is distinct from old.is_active then
      raise exception 'Unauthorized: cannot change account active status.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_profile_escalation on public.profiles;
create trigger trg_prevent_profile_escalation
  before update on public.profiles
  for each row
  execute function public.prevent_profile_privilege_escalation();

-- Automatically provision profile & role sub-profile upon Supabase Auth registration
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_role text;
  safe_role public.user_role_enum;
  display_name text;
begin
  requested_role := coalesce(new.raw_user_meta_data->>'role', 'student');
  -- Self-registration can ONLY create student or recruiter accounts, never admin
  if requested_role = 'recruiter' then
    safe_role := 'recruiter';
  else
    safe_role := 'student';
  end if;

  display_name := coalesce(
    nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
    split_part(coalesce(new.email, 'user'), '@', 1)
  );

  insert into public.profiles (id, email, full_name, role)
  values (new.id, coalesce(new.email, ''), display_name, safe_role::text)
  on conflict (id) do update set
    email = excluded.email,
    full_name = coalesce(nullif(public.profiles.full_name, ''), excluded.full_name),
    role = excluded.role;

  if safe_role = 'student' then
    insert into public.student_profiles (user_id)
    values (new.id)
    on conflict (user_id) do nothing;
  elsif safe_role = 'recruiter' then
    insert into public.recruiter_profiles (user_id, work_email)
    values (new.id, new.email)
    on conflict (user_id) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function public.handle_new_auth_user();

-- Ensure any pre-existing auth/profile accounts have a matching student_profiles row
insert into public.student_profiles (user_id)
select p.id
from public.profiles p
where coalesce(p.role::text, 'student') = 'student'
on conflict (user_id) do nothing;

-- Safe RPC for students to load MCQ assessment questions WITHOUT answer keys
create or replace function public.get_assessment_questions_safe(p_assessment_id uuid)
returns table (
  id uuid,
  assessment_id uuid,
  question_order int,
  question_type text,
  prompt text,
  code_snippet text,
  options jsonb,
  points int,
  skill_id uuid
)
language sql
stable
security definer
set search_path = public
as $$
  select
    q.id,
    q.assessment_id,
    q.question_order,
    q.question_type,
    q.prompt,
    q.code_snippet,
    q.options,
    q.points,
    q.skill_id
  from public.assessment_questions q
  join public.assessments a on a.id = q.assessment_id
  where q.assessment_id = p_assessment_id
    and a.is_published = true
    and auth.uid() is not null
  order by q.question_order asc;
$$;

-- Server-side MCQ grading & verified skill proficiency progression (Section 9)
create or replace function public.submit_assessment_attempt(
  p_assessment_id uuid,
  p_answers jsonb
)
returns public.assessment_attempts
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_assessment public.assessments%rowtype;
  v_question record;
  v_total_points int := 0;
  v_earned_points int := 0;
  v_selected int;
  v_score numeric(5,2);
  v_passed boolean;
  v_awarded_level public.skill_level_enum;
  v_attempt public.assessment_attempts%rowtype;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  select * into v_assessment
  from public.assessments
  where id = p_assessment_id and is_published = true;

  if not found then
    raise exception 'Assessment not found or unpublished';
  end if;

  for v_question in
    select id, correct_option_index, points
    from public.assessment_questions
    where assessment_id = p_assessment_id
  loop
    v_total_points := v_total_points + v_question.points;
    if p_answers ? (v_question.id::text) then
      v_selected := (p_answers->>(v_question.id::text))::int;
      if v_question.correct_option_index is not null and v_selected = v_question.correct_option_index then
        v_earned_points := v_earned_points + v_question.points;
      end if;
    end if;
  end loop;

  if v_total_points = 0 then
    v_score := 0;
  else
    v_score := round((v_earned_points::numeric / v_total_points::numeric) * 100.0, 2);
  end if;

  v_passed := v_score >= v_assessment.passing_score;

  if v_passed then
    v_awarded_level := case
      when v_score >= 90 and v_assessment.difficulty in ('advanced', 'professional') then 'professional'::public.skill_level_enum
      when v_score >= 75 then 'advanced'::public.skill_level_enum
      when v_score >= 55 then 'intermediate'::public.skill_level_enum
      else 'elementary'::public.skill_level_enum
    end;
  else
    v_awarded_level := null;
  end if;

  insert into public.assessment_attempts (
    assessment_id,
    student_id,
    submitted_at,
    answers,
    score_percentage,
    earned_points,
    total_points,
    passed,
    awarded_skill_level
  ) values (
    p_assessment_id,
    v_user_id,
    now(),
    p_answers,
    v_score,
    v_earned_points,
    v_total_points,
    v_passed,
    v_awarded_level
  )
  returning * into v_attempt;

  -- Update verified student skill record when passed and linked to a skill
  if v_passed and v_assessment.skill_id is not null and v_awarded_level is not null then
    insert into public.student_skills (
      student_id,
      skill_id,
      proficiency_level,
      proficiency_score,
      verified_assessment_score,
      is_assessment_verified,
      source
    ) values (
      v_user_id,
      v_assessment.skill_id,
      v_awarded_level,
      round(v_score)::int,
      round(v_score)::int,
      true,
      'assessment'
    )
    on conflict (student_id, skill_id) do update set
      proficiency_score = greatest(public.student_skills.proficiency_score, excluded.proficiency_score),
      verified_assessment_score = greatest(coalesce(public.student_skills.verified_assessment_score, 0), excluded.verified_assessment_score),
      proficiency_level = case
        when excluded.proficiency_score >= public.student_skills.proficiency_score then excluded.proficiency_level
        else public.student_skills.proficiency_level
      end,
      is_assessment_verified = true,
      source = 'assessment',
      updated_at = now();
  end if;

  insert into public.notifications (user_id, category, title, body, payload)
  values (
    v_user_id,
    'assessment_result',
    case when v_passed then 'Assessment Passed!' else 'Assessment Completed' end,
    format('You scored %s%% on %s.', v_score, v_assessment.title),
    jsonb_build_object('assessment_id', p_assessment_id, 'attempt_id', v_attempt.id, 'score', v_score, 'passed', v_passed)
  );

  return v_attempt;
end;
$$;

-- ----------------------------------------------------------------------------
-- 12. ROW LEVEL SECURITY (RLS) ENABLEMENT & POLICIES
-- ----------------------------------------------------------------------------
do $$ declare
  tbl text;
begin
  foreach tbl in array array[
    'universities', 'departments', 'profiles', 'companies', 'student_profiles',
    'recruiter_profiles', 'academic_courses', 'uploaded_documents', 'ocr_extractions',
    'academic_semesters', 'academic_results', 'interest_categories', 'student_interests',
    'skills', 'career_tracks', 'career_track_skills', 'student_skills', 'student_projects',
    'ml_model_versions', 'recommendation_features', 'recommendation_history',
    'career_recommendations', 'student_selected_tracks', 'learning_paths',
    'learning_modules', 'learning_resources', 'youtube_videos', 'student_learning_progress',
    'assessments', 'assessment_questions', 'assessment_attempts', 'project_submissions',
    'job_posts', 'job_required_skills', 'job_applications', 'saved_jobs',
    'recruiter_shortlists', 'notifications', 'user_activity', 'audit_logs'
  ] loop
    execute format('alter table public.%I enable row level security;', tbl);
  end loop;
end $$;

-- Catalog / Reference Tables (Read by authenticated users; managed by Admin)
drop policy if exists "Catalog read: universities" on public.universities;
create policy "Catalog read: universities" on public.universities for select to authenticated using (is_active = true or public.is_admin());
drop policy if exists "Admin manage: universities" on public.universities;
create policy "Admin manage: universities" on public.universities for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Catalog read: departments" on public.departments;
create policy "Catalog read: departments" on public.departments for select to authenticated using (true);
drop policy if exists "Admin manage: departments" on public.departments;
create policy "Admin manage: departments" on public.departments for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Catalog read: academic_courses" on public.academic_courses;
create policy "Catalog read: academic_courses" on public.academic_courses for select to authenticated using (true);
drop policy if exists "Admin manage: academic_courses" on public.academic_courses;
create policy "Admin manage: academic_courses" on public.academic_courses for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Catalog read: interest_categories" on public.interest_categories;
create policy "Catalog read: interest_categories" on public.interest_categories for select to authenticated using (true);
drop policy if exists "Admin manage: interest_categories" on public.interest_categories;
create policy "Admin manage: interest_categories" on public.interest_categories for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Catalog read: skills" on public.skills;
create policy "Catalog read: skills" on public.skills for select to authenticated using (true);
drop policy if exists "Custom skill insert: authenticated" on public.skills;
create policy "Custom skill insert: authenticated" on public.skills for insert to authenticated
  with check (is_custom = true and created_by = auth.uid() or public.is_admin());
drop policy if exists "Admin manage: skills" on public.skills;
create policy "Admin manage: skills" on public.skills for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Catalog read: career_tracks" on public.career_tracks;
create policy "Catalog read: career_tracks" on public.career_tracks for select to authenticated using (is_active = true or public.is_admin());
drop policy if exists "Admin manage: career_tracks" on public.career_tracks;
create policy "Admin manage: career_tracks" on public.career_tracks for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Catalog read: career_track_skills" on public.career_track_skills;
create policy "Catalog read: career_track_skills" on public.career_track_skills for select to authenticated using (true);
drop policy if exists "Admin manage: career_track_skills" on public.career_track_skills;
create policy "Admin manage: career_track_skills" on public.career_track_skills for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Profiles
drop policy if exists "Profiles: self or verified recruiter candidate lookup or admin" on public.profiles;
create policy "Profiles: self or verified recruiter candidate lookup or admin" on public.profiles
  for select to authenticated
  using (
    id = auth.uid()
    or public.is_admin()
    or (
      role::text = 'student'
      and public.is_verified_recruiter()
      and exists (
        select 1 from public.student_profiles sp
        where sp.user_id = profiles.id and sp.is_discoverable_by_recruiters = true
      )
    )
    or (
      role::text = 'recruiter'
      and exists (
        select 1 from public.job_posts jp
        where jp.recruiter_id = profiles.id and jp.status = 'published'
      )
    )
  );

drop policy if exists "Profiles: update own" on public.profiles;
create policy "Profiles: update own" on public.profiles
  for update to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- Student Profiles (Private academic details protected; verified recruiters see discoverable/applicant profiles)
drop policy if exists "Student profiles: select own, verified recruiter, or admin" on public.student_profiles;
create policy "Student profiles: select own, verified recruiter, or admin" on public.student_profiles
  for select to authenticated
  using (
    user_id = auth.uid()
    or public.is_admin()
    or (
      public.is_verified_recruiter()
      and (
        is_discoverable_by_recruiters = true
        or exists (
          select 1 from public.job_applications ja
          join public.job_posts jp on jp.id = ja.job_post_id
          where ja.student_id = student_profiles.user_id and jp.recruiter_id = auth.uid()
        )
      )
    )
  );

drop policy if exists "Student profiles: insert own" on public.student_profiles;
create policy "Student profiles: insert own" on public.student_profiles
  for insert to authenticated
  with check (user_id = auth.uid() or public.is_admin());

drop policy if exists "Student profiles: update own" on public.student_profiles;
create policy "Student profiles: update own" on public.student_profiles
  for update to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

-- Companies & Recruiter Profiles
drop policy if exists "Companies: read verified or own" on public.companies;
create policy "Companies: read verified or own" on public.companies
  for select to authenticated
  using (is_verified = true or created_by = auth.uid() or public.is_admin());

drop policy if exists "Companies: recruiter create" on public.companies;
create policy "Companies: recruiter create" on public.companies
  for insert to authenticated
  with check ((public.current_user_role() = 'recruiter' and created_by = auth.uid()) or public.is_admin());

drop policy if exists "Companies: owner update" on public.companies;
create policy "Companies: owner update" on public.companies
  for update to authenticated
  using (created_by = auth.uid() or public.is_admin())
  with check (created_by = auth.uid() or public.is_admin());

drop policy if exists "Recruiter profiles: own or admin" on public.recruiter_profiles;
create policy "Recruiter profiles: own or admin" on public.recruiter_profiles
  for select to authenticated
  using (user_id = auth.uid() or public.is_admin());

drop policy if exists "Recruiter profiles: update own non-verification fields or admin" on public.recruiter_profiles;
create policy "Recruiter profiles: update own non-verification fields or admin" on public.recruiter_profiles
  for update to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (
    public.is_admin()
    or (
      user_id = auth.uid()
      and verification_status = (select rp.verification_status from public.recruiter_profiles rp where rp.user_id = auth.uid())
    )
  );

-- Strictly Private Student Academic & OCR Records (NEVER exposed to recruiters)
drop policy if exists "Uploaded documents: owner or admin" on public.uploaded_documents;
create policy "Uploaded documents: owner or admin" on public.uploaded_documents
  for all to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

drop policy if exists "OCR extractions: owner or admin" on public.ocr_extractions;
create policy "OCR extractions: owner or admin" on public.ocr_extractions
  for all to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

drop policy if exists "Academic semesters: owner or admin" on public.academic_semesters;
create policy "Academic semesters: owner or admin" on public.academic_semesters
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Academic results: owner or admin" on public.academic_results;
create policy "Academic results: owner or admin" on public.academic_results
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Student interests: owner or admin" on public.student_interests;
create policy "Student interests: owner or admin" on public.student_interests
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Student Skills & Projects (Owner write; Verified recruiter read for matching/applicants)
drop policy if exists "Student skills: select own, verified recruiter, or admin" on public.student_skills;
create policy "Student skills: select own, verified recruiter, or admin" on public.student_skills
  for select to authenticated
  using (
    student_id = auth.uid()
    or public.is_admin()
    or (
      public.is_verified_recruiter()
      and exists (
        select 1 from public.student_profiles sp
        where sp.user_id = student_skills.student_id
          and (
            sp.is_discoverable_by_recruiters = true
            or exists (
              select 1 from public.job_applications ja
              join public.job_posts jp on jp.id = ja.job_post_id
              where ja.student_id = sp.user_id and jp.recruiter_id = auth.uid()
            )
          )
      )
    )
  );

drop policy if exists "Student skills: modify own" on public.student_skills;
create policy "Student skills: modify own" on public.student_skills
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Student projects: select own, verified recruiter, or admin" on public.student_projects;
create policy "Student projects: select own, verified recruiter, or admin" on public.student_projects
  for select to authenticated
  using (
    student_id = auth.uid()
    or public.is_admin()
    or (
      public.is_verified_recruiter()
      and exists (
        select 1 from public.student_profiles sp
        where sp.user_id = student_projects.student_id
          and (
            sp.is_discoverable_by_recruiters = true
            or exists (
              select 1 from public.job_applications ja
              join public.job_posts jp on jp.id = ja.job_post_id
              where ja.student_id = sp.user_id and jp.recruiter_id = auth.uid()
            )
          )
      )
    )
  );

drop policy if exists "Student projects: modify own" on public.student_projects;
create policy "Student projects: modify own" on public.student_projects
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Career Recommendations & ML Registry
drop policy if exists "ML model versions: read active" on public.ml_model_versions;
create policy "ML model versions: read active" on public.ml_model_versions
  for select to authenticated using (is_active = true or public.is_admin());
drop policy if exists "ML model versions: admin manage" on public.ml_model_versions;
create policy "ML model versions: admin manage" on public.ml_model_versions
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Recommendation features: owner or admin" on public.recommendation_features;
create policy "Recommendation features: owner or admin" on public.recommendation_features
  for select to authenticated using (student_id = auth.uid() or public.is_admin());
drop policy if exists "Recommendation features: admin write" on public.recommendation_features;
create policy "Recommendation features: admin write" on public.recommendation_features
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Recommendation history: owner or admin" on public.recommendation_history;
create policy "Recommendation history: owner or admin" on public.recommendation_history
  for select to authenticated using (student_id = auth.uid() or public.is_admin());
drop policy if exists "Recommendation history: admin write" on public.recommendation_history;
create policy "Recommendation history: admin write" on public.recommendation_history
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Career recommendations: owner or admin" on public.career_recommendations;
create policy "Career recommendations: owner or admin" on public.career_recommendations
  for select to authenticated using (student_id = auth.uid() or public.is_admin());
drop policy if exists "Career recommendations: admin write" on public.career_recommendations;
create policy "Career recommendations: admin write" on public.career_recommendations
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Student selected tracks: select own, verified recruiter, or admin" on public.student_selected_tracks;
create policy "Student selected tracks: select own, verified recruiter, or admin" on public.student_selected_tracks
  for select to authenticated
  using (
    student_id = auth.uid()
    or public.is_admin()
    or (public.is_verified_recruiter() and is_primary = true and deselected_at is null)
  );

drop policy if exists "Student selected tracks: modify own" on public.student_selected_tracks;
create policy "Student selected tracks: modify own" on public.student_selected_tracks
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Learning Management & Assessments
drop policy if exists "Learning paths: read published" on public.learning_paths;
create policy "Learning paths: read published" on public.learning_paths
  for select to authenticated using (is_published = true or public.is_admin());
drop policy if exists "Learning paths: admin manage" on public.learning_paths;
create policy "Learning paths: admin manage" on public.learning_paths
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Learning modules: read published" on public.learning_modules;
create policy "Learning modules: read published" on public.learning_modules
  for select to authenticated using (is_published = true or public.is_admin());
drop policy if exists "Learning modules: admin manage" on public.learning_modules;
create policy "Learning modules: admin manage" on public.learning_modules
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Learning resources: read approved" on public.learning_resources;
create policy "Learning resources: read approved" on public.learning_resources
  for select to authenticated using (is_approved = true or public.is_admin());
drop policy if exists "Learning resources: admin manage" on public.learning_resources;
create policy "Learning resources: admin manage" on public.learning_resources
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "YouTube videos: read approved" on public.youtube_videos;
create policy "YouTube videos: read approved" on public.youtube_videos
  for select to authenticated using (is_approved = true or public.is_admin());
drop policy if exists "YouTube videos: admin manage" on public.youtube_videos;
create policy "YouTube videos: admin manage" on public.youtube_videos
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Student learning progress: owner or admin" on public.student_learning_progress;
create policy "Student learning progress: owner or admin" on public.student_learning_progress
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Assessments: read published" on public.assessments;
create policy "Assessments: read published" on public.assessments
  for select to authenticated using (is_published = true or public.is_admin());
drop policy if exists "Assessments: admin manage" on public.assessments;
create policy "Assessments: admin manage" on public.assessments
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Direct SELECT on assessment_questions is admin-only so answer keys stay hidden;
-- students query via public.get_assessment_questions_safe() and grade via public.submit_assessment_attempt().
drop policy if exists "Assessment questions: admin only direct access" on public.assessment_questions;
create policy "Assessment questions: admin only direct access" on public.assessment_questions
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Assessment attempts: owner or admin read" on public.assessment_attempts;
create policy "Assessment attempts: owner or admin read" on public.assessment_attempts
  for select to authenticated using (student_id = auth.uid() or public.is_admin());

drop policy if exists "Project submissions: owner or admin" on public.project_submissions;
create policy "Project submissions: owner or admin" on public.project_submissions
  for select to authenticated using (student_id = auth.uid() or public.is_admin());
drop policy if exists "Project submissions: student insert" on public.project_submissions;
create policy "Project submissions: student insert" on public.project_submissions
  for insert to authenticated with check (student_id = auth.uid());
drop policy if exists "Project submissions: admin evaluate" on public.project_submissions;
create policy "Project submissions: admin evaluate" on public.project_submissions
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- Job Marketplace (Section 4B, 10, 11: Public discovery exposes ONLY approved/published jobs;
-- recruiters must be verified to publish jobs or access applicants)
drop policy if exists "Job posts: published read or owner recruiter or admin" on public.job_posts;
create policy "Job posts: published read or owner recruiter or admin" on public.job_posts
  for select to authenticated
  using (
    status = 'published'
    or recruiter_id = auth.uid()
    or public.is_admin()
  );

drop policy if exists "Job posts: recruiter insert draft or verified publish" on public.job_posts;
create policy "Job posts: recruiter insert draft or verified publish" on public.job_posts
  for insert to authenticated
  with check (
    public.is_admin()
    or (
      recruiter_id = auth.uid()
      and public.current_user_role() = 'recruiter'
      and (status in ('draft', 'pending_approval') or public.is_verified_recruiter())
    )
  );

drop policy if exists "Job posts: recruiter update own" on public.job_posts;
create policy "Job posts: recruiter update own" on public.job_posts
  for update to authenticated
  using (recruiter_id = auth.uid() or public.is_admin())
  with check (
    public.is_admin()
    or (
      recruiter_id = auth.uid()
      and (status <> 'published' or public.is_verified_recruiter())
    )
  );

drop policy if exists "Job posts: recruiter delete draft or admin" on public.job_posts;
create policy "Job posts: recruiter delete draft or admin" on public.job_posts
  for delete to authenticated
  using ((recruiter_id = auth.uid() and status = 'draft') or public.is_admin());

drop policy if exists "Job required skills: read for visible jobs" on public.job_required_skills;
create policy "Job required skills: read for visible jobs" on public.job_required_skills
  for select to authenticated
  using (
    exists (
      select 1 from public.job_posts jp
      where jp.id = job_required_skills.job_post_id
        and (jp.status = 'published' or jp.recruiter_id = auth.uid() or public.is_admin())
    )
  );

drop policy if exists "Job required skills: recruiter manage own job" on public.job_required_skills;
create policy "Job required skills: recruiter manage own job" on public.job_required_skills
  for all to authenticated
  using (
    public.is_admin()
    or exists (
      select 1 from public.job_posts jp
      where jp.id = job_required_skills.job_post_id and jp.recruiter_id = auth.uid()
    )
  )
  with check (
    public.is_admin()
    or exists (
      select 1 from public.job_posts jp
      where jp.id = job_required_skills.job_post_id and jp.recruiter_id = auth.uid()
    )
  );

drop policy if exists "Job applications: student own or verified owning recruiter or admin" on public.job_applications;
create policy "Job applications: student own or verified owning recruiter or admin" on public.job_applications
  for select to authenticated
  using (
    student_id = auth.uid()
    or public.is_admin()
    or (
      public.is_verified_recruiter()
      and exists (
        select 1 from public.job_posts jp
        where jp.id = job_applications.job_post_id and jp.recruiter_id = auth.uid()
      )
    )
  );

drop policy if exists "Job applications: student apply to published open jobs" on public.job_applications;
create policy "Job applications: student apply to published open jobs" on public.job_applications
  for insert to authenticated
  with check (
    student_id = auth.uid()
    and public.current_user_role() = 'student'
    and exists (
      select 1 from public.job_posts jp
      where jp.id = job_applications.job_post_id
        and jp.status = 'published'
        and jp.application_deadline >= now()
    )
  );

drop policy if exists "Job applications: verified recruiter update status or student withdraw" on public.job_applications;
create policy "Job applications: verified recruiter update status or student withdraw" on public.job_applications
  for update to authenticated
  using (
    public.is_admin()
    or (student_id = auth.uid() and status in ('submitted', 'under_review'))
    or (
      public.is_verified_recruiter()
      and exists (
        select 1 from public.job_posts jp
        where jp.id = job_applications.job_post_id and jp.recruiter_id = auth.uid()
      )
    )
  )
  with check (
    public.is_admin()
    or (student_id = auth.uid() and status = 'withdrawn')
    or (
      public.is_verified_recruiter()
      and exists (
        select 1 from public.job_posts jp
        where jp.id = job_applications.job_post_id and jp.recruiter_id = auth.uid()
      )
    )
  );

drop policy if exists "Saved jobs: student own" on public.saved_jobs;
create policy "Saved jobs: student own" on public.saved_jobs
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Recruiter shortlists: verified recruiter own or admin" on public.recruiter_shortlists;
create policy "Recruiter shortlists: verified recruiter own or admin" on public.recruiter_shortlists
  for all to authenticated
  using ((recruiter_id = auth.uid() and public.is_verified_recruiter()) or public.is_admin())
  with check ((recruiter_id = auth.uid() and public.is_verified_recruiter()) or public.is_admin());

-- Notifications, User Activity & Audit Logs
drop policy if exists "Notifications: recipient read/update" on public.notifications;
create policy "Notifications: recipient read/update" on public.notifications
  for select to authenticated using (user_id = auth.uid() or public.is_admin());
drop policy if exists "Notifications: recipient mark read" on public.notifications;
create policy "Notifications: recipient mark read" on public.notifications
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "User activity: owner insert/read or admin" on public.user_activity;
create policy "User activity: owner insert/read or admin" on public.user_activity
  for select to authenticated using (user_id = auth.uid() or public.is_admin());
drop policy if exists "User activity: owner insert" on public.user_activity;
create policy "User activity: owner insert" on public.user_activity
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "Audit logs: admin read only" on public.audit_logs;
create policy "Audit logs: admin read only" on public.audit_logs
  for select to authenticated using (public.is_admin());

-- ----------------------------------------------------------------------------
-- 13. PRIVATE & PUBLIC STORAGE BUCKETS + STORAGE RLS
-- ----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('academic-documents', 'academic-documents', false, 15728640, array['application/pdf', 'image/jpeg', 'image/png']),
  ('resumes-portfolios', 'resumes-portfolios', false, 10485760, array['application/pdf']),
  ('avatars', 'avatars', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('company-logos', 'company-logos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Academic docs: strictly student owner or admin" on storage.objects;
create policy "Academic docs: strictly student owner or admin"
  on storage.objects for all to authenticated
  using (
    bucket_id = 'academic-documents'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  )
  with check (
    bucket_id = 'academic-documents'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );

drop policy if exists "Resumes: student owner manage" on storage.objects;
create policy "Resumes: student owner manage"
  on storage.objects for all to authenticated
  using (
    bucket_id = 'resumes-portfolios'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  )
  with check (
    bucket_id = 'resumes-portfolios'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );

drop policy if exists "Resumes: verified recruiter read applied CV only" on storage.objects;
create policy "Resumes: verified recruiter read applied CV only"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'resumes-portfolios'
    and public.is_verified_recruiter()
    and exists (
      select 1 from public.job_applications ja
      join public.job_posts jp on jp.id = ja.job_post_id
      where ja.cv_storage_path = storage.objects.name
        and jp.recruiter_id = auth.uid()
    )
  );

drop policy if exists "Avatars: public read" on storage.objects;
create policy "Avatars: public read"
  on storage.objects for select to public
  using (bucket_id in ('avatars', 'company-logos'));

drop policy if exists "Avatars: owner upload/update" on storage.objects;
create policy "Avatars: owner upload/update"
  on storage.objects for all to authenticated
  using (
    bucket_id in ('avatars', 'company-logos')
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  )
  with check (
    bucket_id in ('avatars', 'company-logos')
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );
