import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../src/features/screens/learning_resources/provider/learning_resources_provider.dart';
import '../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../data/code_compiler_service.dart';

class CodingChallenge {
  final String id;
  final String stack;
  final String tier; // Basic, Intermediate, Advanced
  final String title;
  final String description;
  final CompilerLanguage language;
  final String starterCode;
  final String solutionCode;
  final String sampleStdin;
  final String expectedOutput;
  final String hint;
  final int xpReward;

  const CodingChallenge({
    required this.id,
    required this.stack,
    required this.tier,
    required this.title,
    required this.description,
    required this.language,
    required this.starterCode,
    required this.solutionCode,
    this.sampleStdin = '',
    required this.expectedOutput,
    required this.hint,
    required this.xpReward,
  });
}

class CodeLabState {
  final String activeStack;
  final CompilerLanguage selectedLanguage;
  final List<CodingChallenge> challenges;
  final CodingChallenge? activeChallenge;
  final bool isRunning;
  final CodeExecutionResult? lastResult;
  final bool? lastTestPassed;
  final Set<String> solvedChallengeIds;
  final bool showHint;
  final bool showStdin;

  const CodeLabState({
    required this.activeStack,
    required this.selectedLanguage,
    required this.challenges,
    this.activeChallenge,
    this.isRunning = false,
    this.lastResult,
    this.lastTestPassed,
    this.solvedChallengeIds = const {},
    this.showHint = false,
    this.showStdin = false,
  });

  int get totalXp => challenges
      .where((c) => solvedChallengeIds.contains(c.id))
      .fold<int>(0, (sum, c) => sum + c.xpReward);

  CodeLabState copyWith({
    String? activeStack,
    CompilerLanguage? selectedLanguage,
    List<CodingChallenge>? challenges,
    CodingChallenge? activeChallenge,
    bool clearChallenge = false,
    bool? isRunning,
    CodeExecutionResult? lastResult,
    bool clearResult = false,
    bool? lastTestPassed,
    bool clearTestPassed = false,
    Set<String>? solvedChallengeIds,
    bool? showHint,
    bool? showStdin,
  }) {
    return CodeLabState(
      activeStack: activeStack ?? this.activeStack,
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      challenges: challenges ?? this.challenges,
      activeChallenge: clearChallenge
          ? null
          : (activeChallenge ?? this.activeChallenge),
      isRunning: isRunning ?? this.isRunning,
      lastResult: clearResult ? null : (lastResult ?? this.lastResult),
      lastTestPassed: clearTestPassed
          ? null
          : (lastTestPassed ?? this.lastTestPassed),
      solvedChallengeIds: solvedChallengeIds ?? this.solvedChallengeIds,
      showHint: showHint ?? this.showHint,
      showStdin: showStdin ?? this.showStdin,
    );
  }
}

class CodeLabNotifier extends Notifier<CodeLabState> {
  final CodeCompilerService _compiler = CodeCompilerService();

  @override
  CodeLabState build() {
    final targetCareer = ref.watch(
      studentProfileProvider.select((s) => s.targetCareer),
    );
    final mapped = LearningResourcesNotifier.mapCareerTrackToStack(
      targetCareer,
    );
    final stack = mapped == 'All' ? 'Flutter' : mapped;
    final stackChallenges = _challengesForStack(stack);
    final defaultLang = CompilerLanguage.forStack(stack);

    return CodeLabState(
      activeStack: stack,
      selectedLanguage: stackChallenges.isNotEmpty
          ? stackChallenges.first.language
          : defaultLang,
      challenges: stackChallenges,
      activeChallenge: stackChallenges.isNotEmpty
          ? stackChallenges.first
          : null,
    );
  }

  void selectChallenge(CodingChallenge challenge) {
    state = state.copyWith(
      activeChallenge: challenge,
      selectedLanguage: challenge.language,
      clearResult: true,
      clearTestPassed: true,
      showHint: false,
    );
  }

  void openFreePlayground(CompilerLanguage lang) {
    state = state.copyWith(
      selectedLanguage: lang,
      clearChallenge: true,
      clearResult: true,
      clearTestPassed: true,
      showHint: false,
    );
  }

  void setLanguage(CompilerLanguage lang) {
    state = state.copyWith(
      selectedLanguage: lang,
      clearResult: true,
      clearTestPassed: true,
    );
  }

  void toggleHint() => state = state.copyWith(showHint: !state.showHint);
  void toggleStdin() => state = state.copyWith(showStdin: !state.showStdin);

  Future<void> runCode({
    required String sourceCode,
    String stdin = '',
  }) async {
    state = state.copyWith(
      isRunning: true,
      clearResult: true,
      clearTestPassed: true,
    );

    final result = await _compiler.execute(
      language: state.selectedLanguage,
      sourceCode: sourceCode,
      stdin: stdin,
    );

    bool? testPassed;
    var solved = state.solvedChallengeIds;
    final challenge = state.activeChallenge;

    if (challenge != null && result.success) {
      final actual = result.stdout.trim();
      final expected = challenge.expectedOutput.trim();
      testPassed = actual == expected;
      if (testPassed) {
        solved = {...solved, challenge.id};
      }
    }

    state = state.copyWith(
      isRunning: false,
      lastResult: result,
      lastTestPassed: testPassed,
      solvedChallengeIds: solved,
    );
  }

  static String playgroundTemplate(CompilerLanguage lang) {
    return switch (lang.id) {
      'dart' => '''void main() {
  final skills = ['Flutter', 'Dart', 'Riverpod', 'Supabase'];
  print('Learnova Dart Compiler Ready!');
  print('Skills: \${skills.join(', ')}');
}
''',
      'python' => '''skills = ['Python', 'NumPy', 'Scikit-learn', 'FastAPI']
print('Learnova Python 3 Compiler Ready!')
print('Skills:', ', '.join(skills))
''',
      'javascript' => '''const skills = ['Node.js', 'NestJS', 'React', 'PostgreSQL'];
console.log('Learnova Node.js Compiler Ready!');
console.log('Skills:', skills.join(', '));
''',
      'cpp' => '''#include <iostream>
#include <vector>
using namespace std;

int main() {
    cout << "Learnova C++20 Compiler Ready!" << endl;
    return 0;
}
''',
      'go' => '''package main
import "fmt"

func main() {
    fmt.Println("Learnova Go Compiler Ready!")
}
''',
      _ => '''public class Main {
    public static void main(String[] args) {
        System.out.println("Learnova Java Compiler Ready!");
    }
}
''',
    };
  }

  static List<CodingChallenge> _challengesForStack(String stack) {
    switch (stack) {
      case 'Backend':
        return const [
          CodingChallenge(
            id: 'be_basic',
            stack: 'Backend',
            tier: 'Basic',
            title: 'API Payload Sanitizer',
            description:
                'Trim whitespace and normalize user emails to lowercase from an incoming JSON list, then print the valid emails joined by ", ".',
            language: CompilerLanguage.javascript,
            starterCode: '''const rawEmails = ['  Alice@UNI.edu ', 'bob@dev.io', 'invalid-email'];
// Filter strings containing '@' and normalize them to lowercase trimmed
const valid = rawEmails
  .map(e => e.trim().toLowerCase())
  .filter(e => e.includes('@'));

console.log(valid.join(', '));
''',
            solutionCode: '''const rawEmails = ['  Alice@UNI.edu ', 'bob@dev.io', 'invalid-email'];
const valid = rawEmails
  .map(e => e.trim().toLowerCase())
  .filter(e => e.includes('@'));
console.log(valid.join(', '));
''',
            expectedOutput: 'alice@uni.edu, bob@dev.io',
            hint: 'Use .map(e => e.trim().toLowerCase()) before .filter(e => e.includes("@")).',
            xpReward: 50,
          ),
          CodingChallenge(
            id: 'be_inter',
            stack: 'Backend',
            tier: 'Intermediate',
            title: 'Rate Limiter Window Counter',
            description:
                'Given request timestamps [1, 2, 3, 12, 13] and a 10-second window with max 2 requests, print "ALLOW" or "BLOCK" for each request.',
            language: CompilerLanguage.javascript,
            starterCode: '''const timestamps = [1, 2, 3, 12, 13];
const windowSec = 10;
const limit = 2;
const accepted = [];
const out = [];

for (const t of timestamps) {
  while (accepted.length && t - accepted[0] >= windowSec) {
    accepted.shift();
  }
  if (accepted.length < limit) {
    accepted.push(t);
    out.push('ALLOW');
  } else {
    out.push('BLOCK');
  }
}
console.log(out.join(' '));
''',
            solutionCode: '''const timestamps = [1, 2, 3, 12, 13];
const windowSec = 10;
const limit = 2;
const accepted = [];
const out = [];
for (const t of timestamps) {
  while (accepted.length && t - accepted[0] >= windowSec) accepted.shift();
  if (accepted.length < limit) {
    accepted.push(t);
    out.push('ALLOW');
  } else {
    out.push('BLOCK');
  }
}
console.log(out.join(' '));
''',
            expectedOutput: 'ALLOW ALLOW BLOCK ALLOW ALLOW',
            hint: 'Maintain a sliding queue of accepted timestamps within t - oldest < 10.',
            xpReward: 100,
          ),
          CodingChallenge(
            id: 'be_adv',
            stack: 'Backend',
            tier: 'Advanced',
            title: 'Go Concurrent Job Worker Sum',
            description:
                'Use a Go channel to compute the sum of squares of [2, 3, 4] concurrently and print the total.',
            language: CompilerLanguage.go,
            starterCode: '''package main
import "fmt"

func main() {
    nums := []int{2, 3, 4}
    ch := make(chan int, len(nums))
    for _, n := range nums {
        go func(v int) {
            ch <- v * v
        }(n)
    }
    total := 0
    for range nums {
        total += <-ch
    }
    fmt.Println(total)
}
''',
            solutionCode: '''package main
import "fmt"

func main() {
    nums := []int{2, 3, 4}
    ch := make(chan int, len(nums))
    for _, n := range nums {
        go func(v int) { ch <- v * v }(n)
    }
    total := 0
    for range nums { total += <-ch }
    fmt.Println(total)
}
''',
            expectedOutput: '29',
            hint: 'Pass loop variable v into the goroutine closure and receive len(nums) values from ch.',
            xpReward: 150,
          ),
        ];

      case 'Machine Learning':
      case 'Data Science':
        return const [
          CodingChallenge(
            id: 'ml_basic',
            stack: 'Machine Learning',
            tier: 'Basic',
            title: 'Min-Max Feature Normalization',
            description:
                'Normalize feature values [10, 20, 30, 50] into [0.0, 1.0] rounded to 2 decimal places and print the list.',
            language: CompilerLanguage.python,
            starterCode: '''vals = [10, 20, 30, 50]
lo, hi = min(vals), max(vals)
norm = [round((x - lo) / (hi - lo), 2) for x in vals]
print(norm)
''',
            solutionCode: '''vals = [10, 20, 30, 50]
lo, hi = min(vals), max(vals)
norm = [round((x - lo) / (hi - lo), 2) for x in vals]
print(norm)
''',
            expectedOutput: '[0.0, 0.25, 0.5, 1.0]',
            hint: 'Formula: (x - min) / (max - min).',
            xpReward: 50,
          ),
          CodingChallenge(
            id: 'ml_inter',
            stack: 'Machine Learning',
            tier: 'Intermediate',
            title: 'Cosine Similarity Career Matcher',
            description:
                'Compute the cosine similarity between student vector [1, 1, 0] and career track vector [1, 0, 1], rounded to 4 decimals.',
            language: CompilerLanguage.python,
            starterCode: '''import math
a = [1, 1, 0]
b = [1, 0, 1]
dot = sum(x * y for x, y in zip(a, b))
mag = math.sqrt(sum(x*x for x in a)) * math.sqrt(sum(y*y for y in b))
print(round(dot / mag, 4))
''',
            solutionCode: '''import math
a = [1, 1, 0]
b = [1, 0, 1]
dot = sum(x * y for x, y in zip(a, b))
mag = math.sqrt(sum(x*x for x in a)) * math.sqrt(sum(y*y for y in b))
print(round(dot / mag, 4))
''',
            expectedOutput: '0.5',
            hint: 'dot(a, b) / (||a|| * ||b||) = 1 / (sqrt(2) * sqrt(2)) = 0.5.',
            xpReward: 100,
          ),
          CodingChallenge(
            id: 'ml_adv',
            stack: 'Machine Learning',
            tier: 'Advanced',
            title: 'Gradient Descent Step',
            description:
                'Run 100 steps of gradient descent (lr=0.1) to fit y = 2x on [(1,2),(2,4),(3,6)] starting from w=0.0 and print round(w, 2).',
            language: CompilerLanguage.python,
            starterCode: '''data = [(1, 2), (2, 4), (3, 6)]
w = 0.0
lr = 0.1
for _ in range(100):
    grad = sum(2 * (w * x - y) * x for x, y in data) / len(data)
    w -= lr * grad
print(round(w, 2))
''',
            solutionCode: '''data = [(1, 2), (2, 4), (3, 6)]
w = 0.0
lr = 0.1
for _ in range(100):
    grad = sum(2 * (w * x - y) * x for x, y in data) / len(data)
    w -= lr * grad
print(round(w, 2))
''',
            expectedOutput: '2.0',
            hint: 'MSE derivative wrt w is mean(2 * (w*x - y) * x).',
            xpReward: 150,
          ),
        ];

      case 'CP':
      case 'Algorithms':
        return const [
          CodingChallenge(
            id: 'cp_basic',
            stack: 'CP',
            tier: 'Basic',
            title: 'Two Sum Indices (O(n))',
            description:
                'Find the two 0-based indices in [2, 7, 11, 15] that sum to 9 using an unordered_map and print them.',
            language: CompilerLanguage.cpp,
            starterCode: '''#include <iostream>
#include <unordered_map>
#include <vector>
using namespace std;

int main() {
    vector<int> nums = {2, 7, 11, 15};
    int target = 9;
    unordered_map<int, int> seen;
    for (int i = 0; i < (int)nums.size(); i++) {
        int need = target - nums[i];
        if (seen.count(need)) {
            cout << seen[need] << " " << i << endl;
            return 0;
        }
        seen[nums[i]] = i;
    }
    return 0;
}
''',
            solutionCode: '''#include <iostream>
#include <unordered_map>
#include <vector>
using namespace std;

int main() {
    vector<int> nums = {2, 7, 11, 15};
    int target = 9;
    unordered_map<int, int> seen;
    for (int i = 0; i < (int)nums.size(); i++) {
        int need = target - nums[i];
        if (seen.count(need)) {
            cout << seen[need] << " " << i << endl;
            return 0;
        }
        seen[nums[i]] = i;
    }
    return 0;
}
''',
            expectedOutput: '0 1',
            hint: 'Store value -> index in unordered_map and check for target - nums[i].',
            xpReward: 50,
          ),
          CodingChallenge(
            id: 'cp_inter',
            stack: 'CP',
            tier: 'Intermediate',
            title: 'Merge Overlapping Intervals',
            description:
                'Merge [[1,3],[2,6],[8,10],[15,18]] and print the count of merged intervals.',
            language: CompilerLanguage.cpp,
            starterCode: '''#include <algorithm>
#include <iostream>
#include <vector>
using namespace std;

int main() {
    vector<pair<int,int>> iv = {{1,3},{2,6},{8,10},{15,18}};
    sort(iv.begin(), iv.end());
    vector<pair<int,int>> merged;
    for (auto &p : iv) {
        if (merged.empty() || merged.back().second < p.first) {
            merged.push_back(p);
        } else {
            merged.back().second = max(merged.back().second, p.second);
        }
    }
    cout << merged.size() << endl;
    return 0;
}
''',
            solutionCode: '''#include <algorithm>
#include <iostream>
#include <vector>
using namespace std;
int main() {
    vector<pair<int,int>> iv = {{1,3},{2,6},{8,10},{15,18}};
    sort(iv.begin(), iv.end());
    vector<pair<int,int>> merged;
    for (auto &p : iv) {
        if (merged.empty() || merged.back().second < p.first) merged.push_back(p);
        else merged.back().second = max(merged.back().second, p.second);
    }
    cout << merged.size() << endl;
    return 0;
}
''',
            expectedOutput: '3',
            hint: 'Sort by start time, then extend merged.back().second when overlapping.',
            xpReward: 100,
          ),
          CodingChallenge(
            id: 'cp_adv',
            stack: 'CP',
            tier: 'Advanced',
            title: '0/1 Knapsack Max Value (DP)',
            description:
                'Given weights [1, 3, 4] and values [15, 20, 30] with capacity 4, print the maximum achievable value.',
            language: CompilerLanguage.cpp,
            starterCode: '''#include <algorithm>
#include <iostream>
#include <vector>
using namespace std;

int main() {
    vector<int> w = {1, 3, 4}, v = {15, 20, 30};
    int cap = 4;
    vector<int> dp(cap + 1, 0);
    for (int i = 0; i < (int)w.size(); i++) {
        for (int c = cap; c >= w[i]; c--) {
            dp[c] = max(dp[c], dp[c - w[i]] + v[i]);
        }
    }
    cout << dp[cap] << endl;
    return 0;
}
''',
            solutionCode: '''#include <algorithm>
#include <iostream>
#include <vector>
using namespace std;
int main() {
    vector<int> w = {1, 3, 4}, v = {15, 20, 30};
    int cap = 4;
    vector<int> dp(cap + 1, 0);
    for (int i = 0; i < (int)w.size(); i++)
        for (int c = cap; c >= w[i]; c--)
            dp[c] = max(dp[c], dp[c - w[i]] + v[i]);
    cout << dp[cap] << endl;
    return 0;
}
''',
            expectedOutput: '35',
            hint: 'Iterate capacity backwards from cap down to w[i] for 1D 0/1 Knapsack DP.',
            xpReward: 150,
          ),
        ];

      case 'Frontend':
      case 'UI/UX':
        return const [
          CodingChallenge(
            id: 'fe_basic',
            stack: 'Frontend',
            tier: 'Basic',
            title: 'URL Query Parser',
            description:
                'Parse "?track=frontend&level=junior" into a key-value map and print "frontend:junior".',
            language: CompilerLanguage.javascript,
            starterCode: '''const query = '?track=frontend&level=junior';
const params = new URLSearchParams(query);
console.log(`\${params.get('track')}:\${params.get('level')}`);
''',
            solutionCode: '''const query = '?track=frontend&level=junior';
const params = new URLSearchParams(query);
console.log(`\${params.get('track')}:\${params.get('level')}`);
''',
            expectedOutput: 'frontend:junior',
            hint: 'Use built-in URLSearchParams(query).get(...).',
            xpReward: 50,
          ),
          CodingChallenge(
            id: 'fe_inter',
            stack: 'Frontend',
            tier: 'Intermediate',
            title: 'Design Token CSS Compiler',
            description:
                'Convert { primary: "#4F46E5", accent: "#10B981" } into CSS custom properties sorted by key.',
            language: CompilerLanguage.javascript,
            starterCode: '''const tokens = { primary: '#4F46E5', accent: '#10B981' };
const css = Object.keys(tokens)
  .sort()
  .map(k => `--\${k}: \${tokens[k]};`)
  .join(' ');
console.log(css);
''',
            solutionCode: '''const tokens = { primary: '#4F46E5', accent: '#10B981' };
const css = Object.keys(tokens).sort().map(k => `--\${k}: \${tokens[k]};`).join(' ');
console.log(css);
''',
            expectedOutput: '--accent: #10B981; --primary: #4F46E5;',
            hint: 'Sort Object.keys(tokens) and format each entry as --key: value;.',
            xpReward: 100,
          ),
          CodingChallenge(
            id: 'fe_adv',
            stack: 'Frontend',
            tier: 'Advanced',
            title: 'Async Task Queue Runner',
            description:
                'Run async tasks returning [10, 20, 30] in order and print their sum.',
            language: CompilerLanguage.javascript,
            starterCode: '''const tasks = [
  () => Promise.resolve(10),
  () => Promise.resolve(20),
  () => Promise.resolve(30),
];
Promise.all(tasks.map(fn => fn())).then(res => {
  console.log(res.reduce((a, b) => a + b, 0));
});
''',
            solutionCode: '''const tasks = [() => Promise.resolve(10), () => Promise.resolve(20), () => Promise.resolve(30)];
Promise.all(tasks.map(fn => fn())).then(res => console.log(res.reduce((a, b) => a + b, 0)));
''',
            expectedOutput: '60',
            hint: 'Use Promise.all + Array.prototype.reduce.',
            xpReward: 150,
          ),
        ];

      default:
        // Flutter / Dart Stack
        return const [
          CodingChallenge(
            id: 'fl_basic',
            stack: 'Flutter',
            tier: 'Basic',
            title: 'Null-Safe Weighted CGPA Calculator',
            description:
                'Compute the credit-weighted GPA for [(3.0, 4.0), (3.0, 3.5)] in Dart and print it formatted to 2 decimals.',
            language: CompilerLanguage.dart,
            starterCode: '''void main() {
  final courses = [
    (credit: 3.0, gp: 4.0),
    (credit: 3.0, gp: 3.5),
  ];
  double totalPts = 0;
  double totalCredits = 0;
  for (final c in courses) {
    totalPts += c.credit * c.gp;
    totalCredits += c.credit;
  }
  print((totalPts / totalCredits).toStringAsFixed(2));
}
''',
            solutionCode: '''void main() {
  final courses = [(credit: 3.0, gp: 4.0), (credit: 3.0, gp: 3.5)];
  double pts = 0, cr = 0;
  for (final c in courses) { pts += c.credit * c.gp; cr += c.credit; }
  print((pts / cr).toStringAsFixed(2));
}
''',
            expectedOutput: '3.75',
            hint: 'Divide sum(credit * gp) by sum(credit) and call .toStringAsFixed(2).',
            xpReward: 50,
          ),
          CodingChallenge(
            id: 'fl_inter',
            stack: 'Flutter',
            tier: 'Intermediate',
            title: 'Immutable State Reducer (Riverpod Style)',
            description:
                'Toggle task ID "t2" inside an immutable list of tasks without mutating the original list, then print completed IDs.',
            language: CompilerLanguage.dart,
            starterCode: '''class Task {
  final String id;
  final bool done;
  const Task(this.id, this.done);
  Task copyWith({bool? done}) => Task(id, done ?? this.done);
}

void main() {
  const initial = [Task('t1', true), Task('t2', false), Task('t3', false)];
  final next = initial
      .map((t) => t.id == 't2' ? t.copyWith(done: !t.done) : t)
      .toList();
  print(next.where((t) => t.done).map((t) => t.id).join(','));
}
''',
            solutionCode: '''class Task {
  final String id;
  final bool done;
  const Task(this.id, this.done);
  Task copyWith({bool? done}) => Task(id, done ?? this.done);
}
void main() {
  const initial = [Task('t1', true), Task('t2', false), Task('t3', false)];
  final next = initial.map((t) => t.id == 't2' ? t.copyWith(done: !t.done) : t).toList();
  print(next.where((t) => t.done).map((t) => t.id).join(','));
}
''',
            expectedOutput: 't1,t2',
            hint: 'Use .map() with copyWith() to return a brand new list.',
            xpReward: 100,
          ),
          CodingChallenge(
            id: 'fl_adv',
            stack: 'Flutter',
            tier: 'Advanced',
            title: 'Generic LRU Cache in Dart',
            description:
                'Implement a capacity-2 LRU cache in Dart: put(A,1), put(B,2), get(A), put(C,3), then print remaining keys in order.',
            language: CompilerLanguage.dart,
            starterCode: '''import 'dart:collection';

class LruCache<K, V> {
  final int capacity;
  final _map = LinkedHashMap<K, V>();
  LruCache(this.capacity);

  V? get(K key) {
    if (!_map.containsKey(key)) return null;
    final val = _map.remove(key) as V;
    _map[key] = val;
    return val;
  }

  void put(K key, V value) {
    _map.remove(key);
    if (_map.length == capacity) {
      _map.remove(_map.keys.first);
    }
    _map[key] = value;
  }

  Iterable<K> get keys => _map.keys;
}

void main() {
  final cache = LruCache<String, int>(2);
  cache.put('A', 1);
  cache.put('B', 2);
  cache.get('A');
  cache.put('C', 3);
  print(cache.keys.join(','));
}
''',
            solutionCode: '''import 'dart:collection';
class LruCache<K, V> {
  final int capacity;
  final _map = LinkedHashMap<K, V>();
  LruCache(this.capacity);
  V? get(K key) {
    if (!_map.containsKey(key)) return null;
    final val = _map.remove(key) as V;
    _map[key] = val;
    return val;
  }
  void put(K key, V value) {
    _map.remove(key);
    if (_map.length == capacity) _map.remove(_map.keys.first);
    _map[key] = value;
  }
  Iterable<K> get keys => _map.keys;
}
void main() {
  final cache = LruCache<String, int>(2);
  cache.put('A', 1); cache.put('B', 2); cache.get('A'); cache.put('C', 3);
  print(cache.keys.join(','));
}
''',
            expectedOutput: 'A,C',
            hint: 'LinkedHashMap preserves insertion order; remove & re-insert on get() to mark most-recently used.',
            xpReward: 150,
          ),
        ];
    }
  }
}

final codeLabProvider = NotifierProvider<CodeLabNotifier, CodeLabState>(
  CodeLabNotifier.new,
);
