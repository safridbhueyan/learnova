import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/core/config/env_config.dart';
import 'package:learnova/core/constants/career_taxonomy.dart';
import 'package:learnova/core/constants/enums.dart';
import 'package:learnova/core/errors/failures.dart';
import 'package:learnova/core/errors/result.dart';
import 'package:learnova/core/utils/grading_scale.dart';

String _buildFakeJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return '$header.$body.signature';
}

void main() {
  group('EnvConfig security & configuration boundaries', () {
    test('rejects Supabase sb_secret_* service-role keys on client', () {
      const config = EnvConfig(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: 'sb_secret_1234567890',
        mlApiBaseUrl: 'http://127.0.0.1:8000/api/v1',
        youtubeApiKey: '',
      );

      expect(() => config.assertNoServiceRoleKey(), throwsStateError);
    });

    test('rejects JWT with service_role claim on client', () {
      final serviceJwt = _buildFakeJwt({'role': 'service_role'});
      final config = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: serviceJwt,
        mlApiBaseUrl: 'https://ml.learnova.app/api/v1',
        youtubeApiKey: '',
      );

      expect(() => config.assertNoServiceRoleKey(), throwsStateError);
    });

    test('accepts public anon JWT and detects configured state', () {
      final anonJwt = _buildFakeJwt({'role': 'anon'});
      final config = EnvConfig(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://demo.supabase.co',
        supabaseAnonKey: anonJwt,
        mlApiBaseUrl: 'http://127.0.0.1:8000/api/v1',
        youtubeApiKey: 'AIzaSyTestKey',
      );

      expect(() => config.assertNoServiceRoleKey(), returnsNormally);
      expect(config.isSupabaseConfigured, isTrue);
      expect(config.isMlApiConfigured, isTrue);
      expect(config.isYoutubeApiConfigured, isTrue);
    });
  });

  group('GradingScale multi-university engine', () {
    test('maps C, D, and F accurately without defaulting to 4.00', () {
      const scale = GradingScale.ugcStandard4;

      expect(scale.findByLetter('A+')?.gradePoint, 4.00);
      expect(scale.findByLetter('C')?.gradePoint, 2.25);
      expect(scale.findByLetter('D')?.gradePoint, 2.00);
      expect(scale.findByLetter('F')?.gradePoint, 0.00);
      expect(scale.findByLetter('F')?.isPassing, isFalse);
      // Unknown OCR artifact returns null so it is flagged for manual review
      expect(scale.findByLetter('UNKNOWN'), isNull);
    });

    test('calculates credit-weighted GPA and normalizes across 4.0 and 10.0 scales', () {
      final ugcGpa = GradingScale.ugcStandard4.calculateWeightedGpa([
        (credits: 3.0, gradePoint: 4.00),
        (credits: 3.0, gradePoint: 3.50),
        (credits: 1.5, gradePoint: 3.75),
      ]);

      expect(ugcGpa, 3.75);
      expect(GradingScale.ugcStandard4.normalizeGpa(3.00), 0.75);
      expect(GradingScale.tenPointScale.normalizeGpa(7.50), 0.75);
    });
  });

  group('SkillProficiencyLevel & CareerTaxonomy rules', () {
    test('caps video-only/unverified skill scores below Professional', () {
      expect(
        SkillProficiencyLevel.fromScore(
          96,
          hasVerifiedAssessmentOrProject: false,
        ),
        SkillProficiencyLevel.advanced,
      );
      expect(
        SkillProficiencyLevel.fromScore(
          96,
          hasVerifiedAssessmentOrProject: true,
        ),
        SkillProficiencyLevel.professional,
      );
    });

    test('normalizes 5-point Likert interest scores into [0, 1] and defines 15 initial tracks', () {
      expect(CareerTaxonomy.normalizeLikert(1), 0.0);
      expect(CareerTaxonomy.normalizeLikert(3), 0.5);
      expect(CareerTaxonomy.normalizeLikert(5), 1.0);
      expect(() => CareerTaxonomy.normalizeLikert(6), throwsRangeError);
      expect(CareerTaxonomy.initialTracks.length, 15);
      expect(CareerTaxonomy.interestDimensions.length, 11);
    });
  });

  group('Result<T> functional union', () {
    test('transforms Success and preserves FailureResult', () {
      const Result<int> ok = Success(43);
      final mapped = ok.map((v) => v * 2);
      expect(mapped.isSuccess, isTrue);
      expect(mapped.valueOrNull, 86);

      const Result<int> err = FailureResult(
        ValidationFailure(
          message: 'Invalid CGPA',
          fieldErrors: {'cgpa': 'Must be between 0.00 and 4.00'},
        ),
      );
      expect(err.isFailure, isTrue);
      expect(err.failureOrNull?.code, 'validation_error');
    });
  });
}
