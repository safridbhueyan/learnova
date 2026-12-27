-- ============================================================================
-- LEARNOVA ECOSYSTEM EXPANSION MIGRATION (00002)
-- Adds full PostgreSQL + RLS support for:
--   1. Enhanced Job Marketplace & Recruiter ATS Pipeline + Talent Invitations
--   2. Stack-Exclusive Curated YouTube Roadmap Videos & Sequential Unlocks
--   3. Mobile Code Compiler & Basic-to-Advanced Coding Lab Submissions
--   4. AI Mock Interview Simulator Attempts
--   5. Student Hub Peer Micro-Gigs & Bidding Marketplace
--   6. Learnova Student Wallet, Escrow Holds & Transaction Ledger
--   7. Study Help: OCR Retake Advisor, Course Outlines, Daily Notes & Peer Q&A
--   8. Recruiter Media Uploads (Company Logos & Job Banner Images)
--   9. Snap-a-Slide AI Vision Flashcards, Pomodoro Analytics, Class Routine & CV Studio
--
-- Safe to run repeatedly (idempotent DDL + DROP POLICY IF EXISTS).
-- Prerequisite: 00001_initial_learnova_schema.sql
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 1. ENHANCED JOB MARKETPLACE & RECRUITER ATS EXTENSIONS
-- ----------------------------------------------------------------------------
-- Auto-verify all recruiters immediately without admin gate
alter table if exists public.recruiter_profiles
  alter column verification_status set default 'verified';

update public.recruiter_profiles
  set verification_status = 'verified'
  where verification_status is distinct from 'verified';

alter table if exists public.companies
  add column if not exists logo_url text;

alter table if exists public.job_posts
  add column if not exists career_stack text not null default 'Flutter',
  add column if not exists work_mode text not null default 'Hybrid',
  add column if not exists experience_level text not null default 'Entry / Junior',
  add column if not exists company_logo_url text,
  add column if not exists banner_image_url text,
  add column if not exists is_active boolean not null default true;

alter table if exists public.job_applications
  add column if not exists ai_match_score integer not null default 0 check (ai_match_score between 0 and 100),
  add column if not exists cv_file_name text,
  add column if not exists portfolio_url text,
  add column if not exists interview_schedule text,
  add column if not exists interview_link text,
  add column if not exists recruiter_note text;

create table if not exists public.recruiter_talent_invitations (
  id uuid primary key default gen_random_uuid(),
  recruiter_id uuid not null references public.profiles(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  job_post_id uuid references public.job_posts(id) on delete set null,
  message text not null default 'We were impressed by your Learnova profile and would love for you to apply.',
  status text not null default 'sent' check (status in ('sent', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  unique (recruiter_id, student_id, job_post_id)
);

create index if not exists idx_talent_invites_student on public.recruiter_talent_invitations(student_id);
create index if not exists idx_talent_invites_recruiter on public.recruiter_talent_invitations(recruiter_id);

-- ----------------------------------------------------------------------------
-- 2. STACK-EXCLUSIVE CURATED YOUTUBE ROADMAP VIDEOS & SEQUENTIAL UNLOCKS
-- ----------------------------------------------------------------------------
create table if not exists public.stack_playlist_videos (
  id uuid primary key default gen_random_uuid(),
  stack_slug text not null, -- Flutter, Backend, Frontend, Machine Learning, Data Science, Algorithms, CP, UI/UX
  step_order integer not null check (step_order > 0),
  youtube_video_id text not null,
  title text not null,
  channel_name text not null,
  difficulty text not null default 'Beginner',
  youtube_url text not null,
  playlist_id text,
  playlist_url text,
  summary text not null default '',
  key_topics text[] not null default '{}',
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  unique (stack_slug, step_order)
);

create index if not exists idx_stack_videos_slug on public.stack_playlist_videos(stack_slug, step_order);

create table if not exists public.student_roadmap_video_completions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  stack_slug text not null,
  video_id uuid not null references public.stack_playlist_videos(id) on delete cascade,
  completed_at timestamptz not null default now(),
  unique (student_id, video_id)
);

create index if not exists idx_roadmap_completions_student on public.student_roadmap_video_completions(student_id, stack_slug);

-- ----------------------------------------------------------------------------
-- 3. MOBILE CODE COMPILER & BASIC-TO-ADVANCED CODING LAB
-- ----------------------------------------------------------------------------
create table if not exists public.coding_challenges (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  stack_slug text not null,
  tier text not null check (tier in ('Basic', 'Intermediate', 'Advanced')),
  language text not null check (language in ('dart', 'python', 'javascript', 'cpp', 'go', 'java')),
  title text not null,
  description text not null,
  starter_code text not null,
  solution_code text not null,
  sample_stdin text not null default '',
  expected_stdout text not null,
  hint text not null default '',
  xp_reward integer not null default 50 check (xp_reward >= 0),
  created_at timestamptz not null default now()
);

create index if not exists idx_coding_challenges_stack on public.coding_challenges(stack_slug, tier);

create table if not exists public.student_code_submissions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  challenge_id uuid references public.coding_challenges(id) on delete set null,
  language text not null,
  source_code text not null,
  stdin_text text not null default '',
  stdout_text text not null default '',
  stderr_text text not null default '',
  exit_code integer not null default 0,
  elapsed_ms integer not null default 0,
  test_passed boolean not null default false,
  xp_awarded integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_code_submissions_student on public.student_code_submissions(student_id, created_at desc);

-- ----------------------------------------------------------------------------
-- 4. AI TECHNICAL MOCK INTERVIEW ATTEMPTS
-- ----------------------------------------------------------------------------
create table if not exists public.mock_interview_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  stack_slug text not null,
  prompt_text text not null,
  student_answer text not null,
  rubric_score integer not null check (rubric_score between 0 and 100),
  covered_keywords text[] not null default '{}',
  missed_keywords text[] not null default '{}',
  created_at timestamptz not null default now()
);

create index if not exists idx_mock_interviews_student on public.mock_interview_attempts(student_id, created_at desc);

-- ----------------------------------------------------------------------------
-- 5. STUDENT HUB — PEER MICRO-GIGS & BIDDING MARKETPLACE
-- ----------------------------------------------------------------------------
create table if not exists public.student_gigs (
  id uuid primary key default gen_random_uuid(),
  poster_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  category text not null check (category in ('Tuition', 'Assignment Help', 'Code Debugging', 'UI / Slides', 'Notes & Prep')),
  description text not null,
  image_url text,
  budget_bdt numeric(12, 2) not null check (budget_bdt > 0),
  deadline_label text not null default '3 days',
  upvotes integer not null default 0 check (upvotes >= 0),
  downvotes integer not null default 0 check (downvotes >= 0),
  status text not null default 'open' check (status in ('open', 'in_progress', 'completed', 'cancelled')),
  accepted_bid_id uuid,
  progress_percent integer not null default 0 check (progress_percent between 0 and 100),
  milestones jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.student_gigs
  add column if not exists image_url text,
  add column if not exists upvotes integer not null default 0,
  add column if not exists downvotes integer not null default 0,
  add column if not exists progress_percent integer not null default 0,
  add column if not exists milestones jsonb not null default '[]'::jsonb;

create table if not exists public.student_gig_votes (
  id uuid primary key default gen_random_uuid(),
  gig_id uuid not null references public.student_gigs(id) on delete cascade,
  voter_id uuid not null references public.profiles(id) on delete cascade,
  vote_value smallint not null check (vote_value in (-1, 1)),
  created_at timestamptz not null default now(),
  unique (gig_id, voter_id)
);

create index if not exists idx_gig_votes_gig on public.student_gig_votes(gig_id);

create index if not exists idx_student_gigs_status on public.student_gigs(status, created_at desc);
create index if not exists idx_student_gigs_poster on public.student_gigs(poster_id);

create table if not exists public.student_gig_bids (
  id uuid primary key default gen_random_uuid(),
  gig_id uuid not null references public.student_gigs(id) on delete cascade,
  bidder_id uuid not null references public.profiles(id) on delete cascade,
  amount_bdt numeric(12, 2) not null check (amount_bdt > 0),
  delivery_time text not null,
  proposal text not null,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  unique (gig_id, bidder_id)
);

create index if not exists idx_gig_bids_gig on public.student_gig_bids(gig_id);
create index if not exists idx_gig_bids_bidder on public.student_gig_bids(bidder_id);

-- ----------------------------------------------------------------------------
-- 6. LEARNOVA STUDENT WALLET, ESCROW HOLDS & TRANSACTION LEDGER
-- ----------------------------------------------------------------------------
create table if not exists public.student_wallets (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  available_balance_bdt numeric(12, 2) not null default 0 check (available_balance_bdt >= 0),
  escrow_balance_bdt numeric(12, 2) not null default 0 check (escrow_balance_bdt >= 0),
  total_earned_bdt numeric(12, 2) not null default 0 check (total_earned_bdt >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  gig_id uuid references public.student_gigs(id) on delete set null,
  tx_type text not null check (tx_type in ('top_up', 'withdraw', 'escrow_hold', 'gig_payout', 'escrow_refund')),
  title text not null,
  subtitle text not null default '',
  amount_bdt numeric(12, 2) not null check (amount_bdt > 0),
  is_credit boolean not null,
  payment_method text,
  created_at timestamptz not null default now()
);

create index if not exists idx_wallet_tx_user on public.wallet_transactions(user_id, created_at desc);

-- ----------------------------------------------------------------------------
-- 7. STUDY HELP — OCR RETAKE ADVISOR, COURSE OUTLINES, DAILY NOTES & Q&A
-- ----------------------------------------------------------------------------
create table if not exists public.course_retake_recommendations (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  semester_label text not null,
  course_code text not null,
  course_title text not null,
  credit_hours integer not null default 3 check (credit_hours > 0),
  current_grade text not null,
  current_gp numeric(3, 2) not null,
  projected_cgpa_if_a numeric(3, 2) not null,
  cgpa_gain numeric(3, 2) not null,
  priority text not null check (priority in ('High Priority Retake', 'Recommended Retake')),
  advice text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_retake_recs_student on public.course_retake_recommendations(student_id);

create table if not exists public.course_study_guides (
  id uuid primary key default gen_random_uuid(),
  course_code text not null unique,
  course_title text not null,
  credit_label text not null default '3 Credits',
  weekly_outline text[] not null default '{}',
  study_materials text[] not null default '{}',
  exam_roadmap text[] not null default '{}',
  updated_at timestamptz not null default now()
);

create table if not exists public.student_daily_notes (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  course_tag text not null default 'General',
  title text not null,
  content text not null default '',
  is_pinned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_daily_notes_student on public.student_daily_notes(student_id, is_pinned desc, updated_at desc);

create table if not exists public.course_help_questions (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  course_tag text not null,
  question text not null,
  upvotes integer not null default 1 check (upvotes >= 0),
  created_at timestamptz not null default now()
);

create index if not exists idx_course_questions_created on public.course_help_questions(created_at desc);

create table if not exists public.course_help_answers (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.course_help_questions(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  answer text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_course_answers_question on public.course_help_answers(question_id, created_at asc);

-- ----------------------------------------------------------------------------
-- 8. SNAP-A-SLIDE FLASHCARDS, POMODORO ANALYTICS, CLASS ROUTINE & CV STUDIO
-- ----------------------------------------------------------------------------
create table if not exists public.study_flashcards (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  topic text not null,
  question text not null,
  answer text not null,
  source_image_url text,
  is_mastered boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_study_flashcards_student on public.study_flashcards(student_id, created_at desc);

create table if not exists public.pomodoro_focus_sessions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  focus_label text not null default 'Focused Study',
  duration_minutes integer not null check (duration_minutes > 0),
  session_date date not null default current_date,
  completed_at timestamptz not null default now()
);

create index if not exists idx_pomodoro_student_date on public.pomodoro_focus_sessions(student_id, session_date desc);

create table if not exists public.class_routine_entries (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  day_of_week text not null check (day_of_week in ('Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday')),
  course_code text not null,
  course_title text not null,
  instructor text not null default 'Faculty',
  room_number text not null default 'TBA',
  time_slot text not null,
  section text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_class_routine_student_day on public.class_routine_entries(student_id, day_of_week);

create table if not exists public.exam_countdowns (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  course_code text not null,
  kind text not null check (kind in ('Midterm', 'Final', 'Assignment', 'Quiz', 'Defense')),
  due_date timestamptz not null,
  notes text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_exam_countdowns_student_due on public.exam_countdowns(student_id, due_date asc);

create table if not exists public.student_resumes (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  mode text not null default 'auto_verified' check (mode in ('auto_verified', 'manual')),
  full_name text not null,
  headline text not null default '',
  summary text not null default '',
  skills text[] not null default '{}',
  experience_json jsonb not null default '[]'::jsonb,
  projects_json jsonb not null default '[]'::jsonb,
  portfolio_qr_url text,
  updated_at timestamptz not null default now(),
  unique (student_id, mode)
);

-- ----------------------------------------------------------------------------
-- 9. ROW LEVEL SECURITY (RLS) POLICIES
-- ----------------------------------------------------------------------------
alter table public.recruiter_talent_invitations enable row level security;
alter table public.stack_playlist_videos enable row level security;
alter table public.student_roadmap_video_completions enable row level security;
alter table public.coding_challenges enable row level security;
alter table public.student_code_submissions enable row level security;
alter table public.mock_interview_attempts enable row level security;
alter table public.student_gigs enable row level security;
alter table public.student_gig_votes enable row level security;
alter table public.student_gig_bids enable row level security;
alter table public.student_wallets enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.course_retake_recommendations enable row level security;
alter table public.course_study_guides enable row level security;
alter table public.student_daily_notes enable row level security;
alter table public.course_help_questions enable row level security;
alter table public.course_help_answers enable row level security;
alter table public.study_flashcards enable row level security;
alter table public.pomodoro_focus_sessions enable row level security;
alter table public.class_routine_entries enable row level security;
alter table public.exam_countdowns enable row level security;
alter table public.student_resumes enable row level security;

-- Recruiter Talent Invitations
drop policy if exists "Talent invites: participants read" on public.recruiter_talent_invitations;
create policy "Talent invites: participants read" on public.recruiter_talent_invitations
  for select to authenticated
  using (recruiter_id = auth.uid() or student_id = auth.uid() or public.is_admin());

drop policy if exists "Talent invites: recruiter insert" on public.recruiter_talent_invitations;
create policy "Talent invites: recruiter insert" on public.recruiter_talent_invitations
  for insert to authenticated
  with check ((public.current_user_role() = 'recruiter' and recruiter_id = auth.uid()) or public.is_admin());

-- Stack Playlist Videos (public read to authenticated, admin manage)
drop policy if exists "Stack videos: authenticated read" on public.stack_playlist_videos;
create policy "Stack videos: authenticated read" on public.stack_playlist_videos
  for select to authenticated using (is_published = true or public.is_admin());

drop policy if exists "Stack videos: admin manage" on public.stack_playlist_videos;
create policy "Stack videos: admin manage" on public.stack_playlist_videos
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Student Roadmap Video Completions (owner only)
drop policy if exists "Roadmap completions: owner all" on public.student_roadmap_video_completions;
create policy "Roadmap completions: owner all" on public.student_roadmap_video_completions
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Coding Challenges & Submissions
drop policy if exists "Coding challenges: authenticated read" on public.coding_challenges;
create policy "Coding challenges: authenticated read" on public.coding_challenges
  for select to authenticated using (true);

drop policy if exists "Code submissions: owner all" on public.student_code_submissions;
create policy "Code submissions: owner all" on public.student_code_submissions
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Mock Interviews
drop policy if exists "Mock interviews: owner all" on public.mock_interview_attempts;
create policy "Mock interviews: owner all" on public.mock_interview_attempts
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Student Hub Gigs & Bids
drop policy if exists "Student gigs: authenticated read" on public.student_gigs;
create policy "Student gigs: authenticated read" on public.student_gigs
  for select to authenticated using (true);

drop policy if exists "Student gigs: owner insert" on public.student_gigs;
create policy "Student gigs: owner insert" on public.student_gigs
  for insert to authenticated with check (poster_id = auth.uid());

drop policy if exists "Student gigs: owner update" on public.student_gigs;
create policy "Student gigs: owner update" on public.student_gigs
  for update to authenticated using (poster_id = auth.uid() or public.is_admin());

drop policy if exists "Gig votes: authenticated read" on public.student_gig_votes;
create policy "Gig votes: authenticated read" on public.student_gig_votes
  for select to authenticated using (true);

drop policy if exists "Gig votes: voter manage" on public.student_gig_votes;
create policy "Gig votes: voter manage" on public.student_gig_votes
  for all to authenticated
  using (voter_id = auth.uid())
  with check (voter_id = auth.uid());

drop policy if exists "Gig bids: authenticated read" on public.student_gig_bids;
create policy "Gig bids: authenticated read" on public.student_gig_bids
  for select to authenticated using (true);

drop policy if exists "Gig bids: bidder insert" on public.student_gig_bids;
create policy "Gig bids: bidder insert" on public.student_gig_bids
  for insert to authenticated with check (bidder_id = auth.uid());

-- Wallets & Transactions (strictly private to wallet owner)
drop policy if exists "Wallets: owner read" on public.student_wallets;
create policy "Wallets: owner read" on public.student_wallets
  for select to authenticated using (user_id = auth.uid() or public.is_admin());

drop policy if exists "Wallets: owner upsert" on public.student_wallets;
create policy "Wallets: owner upsert" on public.student_wallets
  for all to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

drop policy if exists "Wallet tx: owner read" on public.wallet_transactions;
create policy "Wallet tx: owner read" on public.wallet_transactions
  for select to authenticated using (user_id = auth.uid() or public.is_admin());

drop policy if exists "Wallet tx: owner insert" on public.wallet_transactions;
create policy "Wallet tx: owner insert" on public.wallet_transactions
  for insert to authenticated with check (user_id = auth.uid() or public.is_admin());

-- Study Help: OCR Retakes, Course Study Guides, Daily Notes & Peer Q&A
drop policy if exists "Retake recs: owner all" on public.course_retake_recommendations;
create policy "Retake recs: owner all" on public.course_retake_recommendations
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Course guides: authenticated read" on public.course_study_guides;
create policy "Course guides: authenticated read" on public.course_study_guides
  for select to authenticated using (true);

drop policy if exists "Daily notes: owner all" on public.student_daily_notes;
create policy "Daily notes: owner all" on public.student_daily_notes
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Course Q&A questions: authenticated read" on public.course_help_questions;
create policy "Course Q&A questions: authenticated read" on public.course_help_questions
  for select to authenticated using (true);

drop policy if exists "Course Q&A questions: author insert" on public.course_help_questions;
create policy "Course Q&A questions: author insert" on public.course_help_questions
  for insert to authenticated with check (author_id = auth.uid());

drop policy if exists "Course Q&A answers: authenticated read" on public.course_help_answers;
create policy "Course Q&A answers: authenticated read" on public.course_help_answers
  for select to authenticated using (true);

drop policy if exists "Course Q&A answers: author insert" on public.course_help_answers;
create policy "Course Q&A answers: author insert" on public.course_help_answers
  for insert to authenticated with check (author_id = auth.uid());

-- Snap-a-Slide Flashcards, Pomodoro, Class Routine, Exams & Resumes (owner only)
drop policy if exists "Flashcards: owner all" on public.study_flashcards;
create policy "Flashcards: owner all" on public.study_flashcards
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Pomodoro: owner all" on public.pomodoro_focus_sessions;
create policy "Pomodoro: owner all" on public.pomodoro_focus_sessions
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Class routine: owner all" on public.class_routine_entries;
create policy "Class routine: owner all" on public.class_routine_entries
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Exam countdowns: owner all" on public.exam_countdowns;
create policy "Exam countdowns: owner all" on public.exam_countdowns
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

drop policy if exists "Student resumes: owner all" on public.student_resumes;
create policy "Student resumes: owner all" on public.student_resumes
  for all to authenticated
  using (student_id = auth.uid() or public.is_admin())
  with check (student_id = auth.uid() or public.is_admin());

-- Storage bucket for Student Hub gig post photos
insert into storage.buckets (id, name, public)
values ('student-gig-images', 'student-gig-images', true)
on conflict (id) do nothing;

drop policy if exists "Gig images: public read" on storage.objects;
create policy "Gig images: public read" on storage.objects
  for select to public using (bucket_id = 'student-gig-images');

drop policy if exists "Gig images: authenticated upload" on storage.objects;
create policy "Gig images: authenticated upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'student-gig-images');

-- Storage bucket for Recruiter Company Logos & Job Post Banner Images
insert into storage.buckets (id, name, public)
values ('recruiter-media', 'recruiter-media', true)
on conflict (id) do nothing;

drop policy if exists "Recruiter media: public read" on storage.objects;
create policy "Recruiter media: public read" on storage.objects
  for select to public using (bucket_id = 'recruiter-media');

drop policy if exists "Recruiter media: authenticated upload" on storage.objects;
create policy "Recruiter media: authenticated upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'recruiter-media');

drop policy if exists "Recruiter media: authenticated update" on storage.objects;
create policy "Recruiter media: authenticated update" on storage.objects
  for update to authenticated
  using (bucket_id = 'recruiter-media');

commit;
