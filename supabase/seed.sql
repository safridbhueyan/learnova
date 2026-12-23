-- ============================================================================
-- LEARNOVA: CANONICAL SEED DATA (TAXONOMY, UNIVERSITIES, SKILLS & INTERESTS)
-- ============================================================================

-- 1. Sample Universities with Configurable Grading Scales (Section 7)
insert into public.universities (name, short_name, country, max_gpa, grading_scale)
values
  (
    'University of Information Technology and Sciences',
    'UITS',
    'Bangladesh',
    4.00,
    '{
      "id": "ugc_4_00",
      "name": "UGC Standard 4.00 Scale",
      "max_gpa": 4.0,
      "min_passing_gpa": 2.0,
      "bands": [
        {"letter": "A+", "grade_point": 4.00, "min_marks": 80, "max_marks": 100},
        {"letter": "A",  "grade_point": 3.75, "min_marks": 75, "max_marks": 79.99},
        {"letter": "A-", "grade_point": 3.50, "min_marks": 70, "max_marks": 74.99},
        {"letter": "B+", "grade_point": 3.25, "min_marks": 65, "max_marks": 69.99},
        {"letter": "B",  "grade_point": 3.00, "min_marks": 60, "max_marks": 64.99},
        {"letter": "B-", "grade_point": 2.75, "min_marks": 55, "max_marks": 59.99},
        {"letter": "C+", "grade_point": 2.50, "min_marks": 50, "max_marks": 54.99},
        {"letter": "C",  "grade_point": 2.25, "min_marks": 45, "max_marks": 49.99},
        {"letter": "D",  "grade_point": 2.00, "min_marks": 40, "max_marks": 44.99},
        {"letter": "F",  "grade_point": 0.00, "min_marks": 0,  "max_marks": 39.99, "is_passing": false}
      ]
    }'::jsonb
  ),
  (
    'Bangladesh University of Engineering and Technology',
    'BUET',
    'Bangladesh',
    4.00,
    '{
      "id": "ugc_4_00",
      "name": "UGC Standard 4.00 Scale",
      "max_gpa": 4.0,
      "min_passing_gpa": 2.0,
      "bands": [
        {"letter": "A+", "grade_point": 4.00, "min_marks": 80, "max_marks": 100},
        {"letter": "A",  "grade_point": 3.75, "min_marks": 75, "max_marks": 79.99},
        {"letter": "A-", "grade_point": 3.50, "min_marks": 70, "max_marks": 74.99},
        {"letter": "B+", "grade_point": 3.25, "min_marks": 65, "max_marks": 69.99},
        {"letter": "B",  "grade_point": 3.00, "min_marks": 60, "max_marks": 64.99},
        {"letter": "B-", "grade_point": 2.75, "min_marks": 55, "max_marks": 59.99},
        {"letter": "C+", "grade_point": 2.50, "min_marks": 50, "max_marks": 54.99},
        {"letter": "C",  "grade_point": 2.25, "min_marks": 45, "max_marks": 49.99},
        {"letter": "D",  "grade_point": 2.00, "min_marks": 40, "max_marks": 44.99},
        {"letter": "F",  "grade_point": 0.00, "min_marks": 0,  "max_marks": 39.99, "is_passing": false}
      ]
    }'::jsonb
  ),
  (
    'North South University',
    'NSU',
    'Bangladesh',
    4.00,
    '{
      "id": "na_4_00",
      "name": "North American 4.00 Scale",
      "max_gpa": 4.0,
      "min_passing_gpa": 1.0,
      "bands": [
        {"letter": "A",  "grade_point": 4.00, "min_marks": 93, "max_marks": 100},
        {"letter": "A-", "grade_point": 3.70, "min_marks": 90, "max_marks": 92.99},
        {"letter": "B+", "grade_point": 3.30, "min_marks": 87, "max_marks": 89.99},
        {"letter": "B",  "grade_point": 3.00, "min_marks": 83, "max_marks": 86.99},
        {"letter": "B-", "grade_point": 2.70, "min_marks": 80, "max_marks": 82.99},
        {"letter": "C+", "grade_point": 2.30, "min_marks": 77, "max_marks": 79.99},
        {"letter": "C",  "grade_point": 2.00, "min_marks": 73, "max_marks": 76.99},
        {"letter": "C-", "grade_point": 1.70, "min_marks": 70, "max_marks": 72.99},
        {"letter": "D+", "grade_point": 1.30, "min_marks": 67, "max_marks": 69.99},
        {"letter": "D",  "grade_point": 1.00, "min_marks": 60, "max_marks": 66.99},
        {"letter": "F",  "grade_point": 0.00, "min_marks": 0,  "max_marks": 59.99, "is_passing": false}
      ]
    }'::jsonb
  )
on conflict (name) do nothing;

-- 2. Interest Assessment Dimensions (Section 5, Step 5)
insert into public.interest_categories (slug, name, description, display_order, sample_questions)
values
  ('programming', 'Programming', 'Building software systems and writing clean code.', 1, '["Do you enjoy building mobile or web applications from scratch?"]'::jsonb),
  ('mathematics', 'Mathematics', 'Linear algebra, calculus, discrete math, and quantitative modeling.', 2, '["Do you enjoy mathematical proofs, linear algebra, and probability?"]'::jsonb),
  ('problem_solving', 'Problem-Solving', 'Algorithmic puzzles, optimization, and competitive coding.', 3, '["Do you enjoy solving algorithmic problems under constraints?"]'::jsonb),
  ('visual_design', 'Visual Design', 'UI aesthetics, typography, color systems, and layout craft.', 4, '["Do you enjoy creating visual interfaces?"]'::jsonb),
  ('creativity', 'Creativity', 'Product ideation, user journeys, and interactive experiences.', 5, '["Do you enjoy designing user experiences?"]'::jsonb),
  ('logical_reasoning', 'Logical Reasoning', 'Formal logic, debugging complex edge cases, and verification.', 6, '["Do you enjoy hunting down subtle system edge cases and bugs?"]'::jsonb),
  ('data_analysis', 'Data Analysis', 'Statistical exploration, visualization, and pattern discovery.', 7, '["Do you enjoy analysing complex datasets?"]'::jsonb),
  ('systems_infrastructure', 'Systems & Infrastructure', 'Databases, distributed networks, cloud servers, and automation.', 8, '["Do you enjoy working with databases and automating technical processes?"]'::jsonb),
  ('research', 'Research', 'Scientific experimentation, reading papers, and novel algorithms.', 9, '["Do you enjoy reading research papers and running experiments?"]'::jsonb),
  ('communication', 'Communication', 'Technical writing, requirement gathering, and stakeholder alignment.', 10, '["Do you enjoy presenting technical ideas clearly to others?"]'::jsonb),
  ('team_collaboration', 'Team Collaboration', 'Agile teamwork, code reviews, and cross-functional delivery.', 11, '["Do you enjoy collaborating closely in engineering teams?"]'::jsonb)
on conflict (slug) do nothing;

-- 3. Core Technical & Product Skills Catalog
insert into public.skills (slug, name, category)
values
  ('c', 'C', 'Programming Language'),
  ('cpp', 'C++', 'Programming Language'),
  ('java', 'Java', 'Programming Language'),
  ('python', 'Python', 'Programming Language'),
  ('javascript', 'JavaScript', 'Programming Language'),
  ('typescript', 'TypeScript', 'Programming Language'),
  ('dart', 'Dart', 'Programming Language'),
  ('csharp', 'C#', 'Programming Language'),
  ('sql', 'SQL', 'Database'),
  ('postgresql', 'PostgreSQL', 'Database'),
  ('flutter', 'Flutter', 'Mobile'),
  ('html', 'HTML', 'Frontend'),
  ('css', 'CSS', 'Frontend'),
  ('react', 'React', 'Frontend'),
  ('nodejs', 'Node.js', 'Backend'),
  ('fastapi', 'FastAPI', 'Backend'),
  ('rest_apis', 'REST APIs', 'Backend'),
  ('supabase', 'Supabase', 'Backend & Cloud'),
  ('firebase', 'Firebase', 'Backend & Cloud'),
  ('figma', 'Figma', 'Design'),
  ('wireframing', 'Wireframing', 'Design'),
  ('user_research', 'User Research', 'Design'),
  ('git', 'Git', 'DevOps & Tools'),
  ('docker', 'Docker', 'DevOps & Tools'),
  ('kubernetes', 'Kubernetes', 'DevOps & Tools'),
  ('ci_cd', 'CI/CD', 'DevOps & Tools'),
  ('linux', 'Linux', 'Infrastructure'),
  ('aws', 'AWS', 'Cloud'),
  ('scikit_learn', 'Scikit-learn', 'Data & AI'),
  ('xgboost', 'XGBoost', 'Data & AI'),
  ('pytorch', 'PyTorch', 'Data & AI'),
  ('pandas', 'Pandas', 'Data & AI'),
  ('data_structures', 'Data Structures', 'Computer Science'),
  ('algorithms', 'Algorithms', 'Computer Science'),
  ('network_security', 'Network Security', 'Cybersecurity'),
  ('test_automation', 'Test Automation', 'Quality Assurance'),
  ('unity', 'Unity', 'Game Development')
on conflict (slug) do nothing;

-- 4. 15 Configurable Initial Career Tracks (Section 6)
insert into public.career_tracks (slug, name, category, short_description, full_description, icon_key, market_demand, relevant_subjects, display_order)
values
  ('frontend_development', 'Frontend Development', 'Software Engineering', 'Architect responsive, accessible, high-performance web interfaces.', 'Build modern web applications with strong component architecture, state management, accessibility, and browser performance.', 'web', 'Very High', array['programming', 'software_engineering', 'design'], 1),
  ('backend_development', 'Backend Development', 'Software Engineering', 'Design scalable APIs, distributed services, and transactional databases.', 'Engineer secure server-side architectures, relational databases, caching layers, and high-throughput APIs.', 'dns', 'Very High', array['programming', 'data_structures', 'databases', 'computer_networks'], 2),
  ('fullstack_development', 'Full-Stack Development', 'Software Engineering', 'Deliver end-to-end web products across client UI, APIs, and databases.', 'Bridge frontend user experience and backend data architecture to ship complete software products.', 'layers', 'Very High', array['programming', 'databases', 'software_engineering'], 3),
  ('mobile_app_development', 'Mobile Application Development', 'Mobile Engineering', 'Build native-grade cross-platform experiences with Flutter & Dart.', 'Design, build, test, and ship responsive iOS and Android applications using Clean Architecture, Riverpod, and cloud backends.', 'smartphone', 'Very High', array['programming', 'software_engineering', 'databases', 'design'], 4),
  ('ui_ux_design', 'UI/UX Design', 'Product & Design', 'Craft human-centered product journeys, design systems, and prototypes.', 'Combine user research, interaction design, visual hierarchy, and design tokens to create intuitive digital products.', 'palette', 'High', array['design', 'software_engineering'], 5),
  ('artificial_intelligence', 'Artificial Intelligence', 'Data & AI', 'Build intelligent reasoning systems, NLP pipelines, and AI agents.', 'Apply deep learning, representation learning, embeddings, and modern foundation models to complex reasoning problems.', 'psychology', 'Very High', array['mathematics', 'statistics', 'algorithms', 'ai_ml'], 6),
  ('machine_learning_engineering', 'Machine Learning Engineering', 'Data & AI', 'Train, optimize, deploy, and monitor production ML models at scale.', 'Combine statistical modeling with production software engineering, feature pipelines, FastAPI serving, and MLOps.', 'memory', 'Very High', array['mathematics', 'statistics', 'algorithms', 'ai_ml', 'software_engineering'], 7),
  ('data_science', 'Data Science', 'Data & AI', 'Turn raw data into statistical insights, experiments, and predictive models.', 'Analyze structured and unstructured datasets using statistical inference, visualization, and machine learning.', 'analytics', 'High', array['statistics', 'mathematics', 'databases', 'ai_ml'], 8),
  ('data_engineering', 'Data Engineering', 'Data & AI', 'Build reliable ETL/ELT pipelines, data warehouses, and streaming platforms.', 'Architect the data infrastructure, schemas, and batch/real-time pipelines that power analytics and ML.', 'storage', 'High', array['databases', 'programming', 'data_structures', 'cloud_devops'], 9),
  ('cybersecurity', 'Cybersecurity', 'Infrastructure & Security', 'Protect applications, networks, and cloud infrastructure against threats.', 'Secure systems through threat modeling, vulnerability analysis, cryptography, network defense, and secure coding.', 'shield', 'Very High', array['computer_networks', 'security', 'programming'], 10),
  ('cloud_engineering', 'Cloud Engineering', 'Infrastructure & Security', 'Architect resilient, cost-efficient cloud infrastructure and platforms.', 'Design and manage scalable cloud networks, serverless compute, IAM security, and infrastructure-as-code.', 'cloud', 'High', array['computer_networks', 'cloud_devops', 'databases'], 11),
  ('devops_engineering', 'DevOps Engineering', 'Infrastructure & Security', 'Automate CI/CD pipelines, container orchestration, and observability.', 'Streamline software delivery velocity and reliability with Docker, Kubernetes, automated testing gates, and monitoring.', 'settings_suggest', 'Very High', array['cloud_devops', 'computer_networks', 'software_engineering'], 12),
  ('software_qa', 'Software Quality Assurance', 'Software Engineering', 'Ensure software reliability with automated test suites and QA engineering.', 'Design comprehensive unit, integration, E2E, performance, and API test automation frameworks.', 'verified', 'High', array['software_engineering', 'programming', 'databases'], 13),
  ('competitive_programming', 'Competitive Programming', 'Algorithms & Systems', 'Master advanced algorithms, graph theory, and low-latency systems.', 'Excel at algorithmic problem solving, data structure design, complexity optimization, and systems engineering.', 'emoji_events', 'Moderate', array['data_structures', 'algorithms', 'mathematics', 'programming'], 14),
  ('game_development', 'Game Development', 'Interactive Media', 'Develop interactive 2D/3D real-time simulations, physics, and gameplay.', 'Build engaging real-time graphics, physics engines, gameplay loops, and cross-platform interactive experiences.', 'sports_esports', 'Moderate', array['programming', 'mathematics', 'data_structures', 'design'], 15)
on conflict (slug) do nothing;
