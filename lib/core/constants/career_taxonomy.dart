/// Canonical Career Taxonomy & Interest Assessment Dimensions for Learnova.
///
/// The database `career_tracks` and `interest_categories` tables serve as the
/// live administrator-configurable source of truth; these definitions provide
/// strongly typed slugs, fallback metadata, and Likert normalization helpers.
class CareerTrackSeedDefinition {
  final String slug;
  final String name;
  final String category;
  final String shortDescription;
  final List<String> relevantSubjectDomains;
  final List<String> coreSkills;

  const CareerTrackSeedDefinition({
    required this.slug,
    required this.name,
    required this.category,
    required this.shortDescription,
    required this.relevantSubjectDomains,
    required this.coreSkills,
  });
}

class InterestDimensionDefinition {
  final String slug;
  final String name;
  final String practicalPrompt;

  const InterestDimensionDefinition({
    required this.slug,
    required this.name,
    required this.practicalPrompt,
  });
}

abstract final class CareerTaxonomy {
  /// Converts a 5-point Likert response (`1`..`5`) into a normalized score
  /// between `0.0` and `1.0` (`1 -> 0.0`, `3 -> 0.5`, `5 -> 1.0`).
  static double normalizeLikert(int likertValue) {
    if (likertValue < 1 || likertValue > 5) {
      throw RangeError.range(likertValue, 1, 5, 'likertValue');
    }
    return (likertValue - 1) / 4.0;
  }

  /// Averages multiple 5-point Likert responses into a single normalized `0..1` score.
  static double normalizeLikertList(List<int> responses) {
    if (responses.isEmpty) return 0.5;
    final sum = responses.fold<double>(
      0.0,
      (acc, v) => acc + normalizeLikert(v),
    );
    return sum / responses.length;
  }

  /// 11 core interest assessment dimensions (Section 5, Step 5).
  static const List<InterestDimensionDefinition> interestDimensions = [
    InterestDimensionDefinition(
      slug: 'programming',
      name: 'Programming',
      practicalPrompt:
          'Do you enjoy writing clean code to build software applications from scratch?',
    ),
    InterestDimensionDefinition(
      slug: 'mathematics',
      name: 'Mathematics',
      practicalPrompt:
          'Do you enjoy working with linear algebra, calculus, discrete math, and probability?',
    ),
    InterestDimensionDefinition(
      slug: 'problem_solving',
      name: 'Problem-Solving',
      practicalPrompt:
          'Do you enjoy solving algorithmic puzzles and optimizing time/space complexity?',
    ),
    InterestDimensionDefinition(
      slug: 'visual_design',
      name: 'Visual Design',
      practicalPrompt:
          'Do you enjoy creating polished visual interfaces, typography, and layouts?',
    ),
    InterestDimensionDefinition(
      slug: 'creativity',
      name: 'Creativity',
      practicalPrompt:
          'Do you enjoy designing intuitive user experiences and interactive prototypes?',
    ),
    InterestDimensionDefinition(
      slug: 'logical_reasoning',
      name: 'Logical Reasoning',
      practicalPrompt:
          'Do you enjoy tracing edge cases, system states, and formal logic rules?',
    ),
    InterestDimensionDefinition(
      slug: 'data_analysis',
      name: 'Data Analysis',
      practicalPrompt:
          'Do you enjoy analysing complex datasets to uncover trends and predictive patterns?',
    ),
    InterestDimensionDefinition(
      slug: 'systems_infrastructure',
      name: 'Systems & Infrastructure',
      practicalPrompt:
          'Do you enjoy automating deployments, working with databases, networks, and servers?',
    ),
    InterestDimensionDefinition(
      slug: 'research',
      name: 'Research',
      practicalPrompt:
          'Do you enjoy reading technical papers, running experiments, and testing hypotheses?',
    ),
    InterestDimensionDefinition(
      slug: 'communication',
      name: 'Communication',
      practicalPrompt:
          'Do you enjoy explaining technical concepts, writing documentation, and presenting ideas?',
    ),
    InterestDimensionDefinition(
      slug: 'team_collaboration',
      name: 'Team Collaboration',
      practicalPrompt:
          'Do you enjoy collaborating across cross-functional engineering and product teams?',
    ),
  ];

  /// 15 configurable initial Career Tracks (Section 6).
  static const List<CareerTrackSeedDefinition> initialTracks = [
    CareerTrackSeedDefinition(
      slug: 'frontend_development',
      name: 'Frontend Development',
      category: 'Software Engineering',
      shortDescription:
          'Architect responsive, accessible, high-performance web interfaces.',
      relevantSubjectDomains: [
        'programming',
        'software_engineering',
        'design',
      ],
      coreSkills: ['HTML', 'CSS', 'JavaScript', 'TypeScript', 'React', 'Git'],
    ),
    CareerTrackSeedDefinition(
      slug: 'backend_development',
      name: 'Backend Development',
      category: 'Software Engineering',
      shortDescription:
          'Design scalable APIs, distributed services, and transactional databases.',
      relevantSubjectDomains: [
        'programming',
        'data_structures',
        'databases',
        'computer_networks',
        'software_engineering',
      ],
      coreSkills: ['Python', 'Java', 'SQL', 'PostgreSQL', 'REST APIs', 'Git'],
    ),
    CareerTrackSeedDefinition(
      slug: 'fullstack_development',
      name: 'Full-Stack Development',
      category: 'Software Engineering',
      shortDescription:
          'Deliver end-to-end web products across client UI, APIs, and databases.',
      relevantSubjectDomains: [
        'programming',
        'databases',
        'software_engineering',
        'computer_networks',
      ],
      coreSkills: [
        'JavaScript',
        'TypeScript',
        'React',
        'Node.js',
        'SQL',
        'Git',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'mobile_app_development',
      name: 'Mobile Application Development',
      category: 'Mobile Engineering',
      shortDescription:
          'Build native-grade cross-platform and mobile experiences with Flutter & Dart.',
      relevantSubjectDomains: [
        'programming',
        'software_engineering',
        'databases',
        'design',
      ],
      coreSkills: ['Dart', 'Flutter', 'REST APIs', 'Supabase', 'Firebase', 'Git'],
    ),
    CareerTrackSeedDefinition(
      slug: 'ui_ux_design',
      name: 'UI/UX Design',
      category: 'Product & Design',
      shortDescription:
          'Craft human-centered product journeys, design systems, and interactive prototypes.',
      relevantSubjectDomains: ['design', 'software_engineering'],
      coreSkills: [
        'Figma',
        'Wireframing',
        'Prototyping',
        'User Research',
        'Design Systems',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'artificial_intelligence',
      name: 'Artificial Intelligence',
      category: 'Data & AI',
      shortDescription:
          'Build intelligent reasoning systems, NLP pipelines, and generative AI agents.',
      relevantSubjectDomains: [
        'mathematics',
        'statistics',
        'algorithms',
        'ai_ml',
        'programming',
      ],
      coreSkills: [
        'Python',
        'PyTorch',
        'NLP',
        'Linear Algebra',
        'Deep Learning',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'machine_learning_engineering',
      name: 'Machine Learning Engineering',
      category: 'Data & AI',
      shortDescription:
          'Train, optimize, deploy, and monitor production ML models at scale.',
      relevantSubjectDomains: [
        'mathematics',
        'statistics',
        'algorithms',
        'ai_ml',
        'software_engineering',
      ],
      coreSkills: [
        'Python',
        'Scikit-learn',
        'XGBoost',
        'FastAPI',
        'Docker',
        'MLOps',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'data_science',
      name: 'Data Science',
      category: 'Data & AI',
      shortDescription:
          'Turn raw data into statistical insights, experiments, and predictive models.',
      relevantSubjectDomains: [
        'statistics',
        'mathematics',
        'databases',
        'ai_ml',
      ],
      coreSkills: [
        'Python',
        'Pandas',
        'NumPy',
        'SQL',
        'Statistics',
        'Data Visualization',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'data_engineering',
      name: 'Data Engineering',
      category: 'Data & AI',
      shortDescription:
          'Build reliable ETL/ELT pipelines, data warehouses, and streaming platforms.',
      relevantSubjectDomains: [
        'databases',
        'programming',
        'data_structures',
        'cloud_devops',
      ],
      coreSkills: ['SQL', 'Python', 'PostgreSQL', 'Apache Spark', 'ETL', 'Cloud'],
    ),
    CareerTrackSeedDefinition(
      slug: 'cybersecurity',
      name: 'Cybersecurity',
      category: 'Infrastructure & Security',
      shortDescription:
          'Protect applications, networks, and cloud infrastructure against threats.',
      relevantSubjectDomains: [
        'computer_networks',
        'security',
        'programming',
        'databases',
      ],
      coreSkills: [
        'Network Security',
        'Linux',
        'OWASP',
        'Cryptography',
        'Penetration Testing',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'cloud_engineering',
      name: 'Cloud Engineering',
      category: 'Infrastructure & Security',
      shortDescription:
          'Architect resilient, cost-efficient cloud infrastructure and serverless platforms.',
      relevantSubjectDomains: [
        'computer_networks',
        'cloud_devops',
        'databases',
        'software_engineering',
      ],
      coreSkills: ['AWS', 'Linux', 'Docker', 'Networking', 'Terraform', 'Cloud'],
    ),
    CareerTrackSeedDefinition(
      slug: 'devops_engineering',
      name: 'DevOps Engineering',
      category: 'Infrastructure & Security',
      shortDescription:
          'Automate CI/CD pipelines, container orchestration, and observability.',
      relevantSubjectDomains: [
        'cloud_devops',
        'computer_networks',
        'software_engineering',
      ],
      coreSkills: ['Docker', 'Kubernetes', 'CI/CD', 'Linux', 'Git', 'Terraform'],
    ),
    CareerTrackSeedDefinition(
      slug: 'software_qa',
      name: 'Software Quality Assurance',
      category: 'Software Engineering',
      shortDescription:
          'Ensure software reliability with automated test suites, API testing, and QA engineering.',
      relevantSubjectDomains: ['software_engineering', 'programming', 'databases'],
      coreSkills: [
        'Test Automation',
        'API Testing',
        'Python',
        'JavaScript',
        'CI/CD',
        'Git',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'competitive_programming',
      name: 'Competitive Programming',
      category: 'Algorithms & Systems',
      shortDescription:
          'Master advanced algorithms, graph theory, dynamic programming, and low-latency systems.',
      relevantSubjectDomains: [
        'data_structures',
        'algorithms',
        'mathematics',
        'programming',
      ],
      coreSkills: [
        'C++',
        'Data Structures',
        'Algorithms',
        'Dynamic Programming',
        'Graph Theory',
      ],
    ),
    CareerTrackSeedDefinition(
      slug: 'game_development',
      name: 'Game Development',
      category: 'Interactive Media',
      shortDescription:
          'Develop interactive 2D/3D real-time simulations, physics, and gameplay systems.',
      relevantSubjectDomains: [
        'programming',
        'mathematics',
        'data_structures',
        'design',
      ],
      coreSkills: ['C#', 'C++', 'Unity', 'Linear Algebra', '3D Math', 'Git'],
    ),
  ];
}
