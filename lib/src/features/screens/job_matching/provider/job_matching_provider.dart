import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../features/recruiter/application/job_ecosystem_provider.dart';
import '../../../../core/models/job_match_model.dart';

/// Live provider exposing dynamically AI-scored active jobs from [jobEcosystemProvider].
final jobMatchingProvider = Provider<List<JobMatchModel>>((ref) {
  return ref.watch(scoredStudentJobsProvider);
});
