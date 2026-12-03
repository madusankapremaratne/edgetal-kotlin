import 'package:flutter_test/flutter_test.dart';

import 'package:edgetal/data/models/resume.dart';
import 'package:edgetal/domain/dedup/duplicate_detector.dart';

Resume _resume({
  required int id,
  String fullName = '',
  String email = '',
  String phoneNumber = '',
}) {
  return Resume(
    id: id,
    fullName: fullName,
    email: email,
    phoneNumber: phoneNumber,
  );
}

void main() {
  group('DuplicateDetector.findDuplicates', () {
    test('flags an exact email match', () {
      final resumes = [
        _resume(id: 1, fullName: 'Jane Doe', email: 'jane@example.com'),
        _resume(id: 2, fullName: 'J. Doe', email: 'JANE@example.com'),
      ];

      final pairs = DuplicateDetector.findDuplicates(resumes);

      expect(pairs, hasLength(1));
      expect(pairs.single.type, DuplicateMatchType.exact);
    });

    test('flags an exact phone match across formatting variants', () {
      final resumes = [
        _resume(id: 1, fullName: 'Nimal Perera', phoneNumber: '+94 77 123 4567'),
        _resume(id: 2, fullName: 'Nimal P', phoneNumber: '0771234567'),
      ];

      final pairs = DuplicateDetector.findDuplicates(resumes);

      expect(pairs, hasLength(1));
      expect(pairs.single.type, DuplicateMatchType.exact);
    });

    test('flags a close name match when no exact email/phone match exists', () {
      final resumes = [
        _resume(id: 1, fullName: 'Kasun Silva', email: 'kasun@a.com'),
        _resume(id: 2, fullName: 'Kasun Silvaa', email: 'kasun@b.com'),
      ];

      final pairs = DuplicateDetector.findDuplicates(resumes);

      expect(pairs, hasLength(1));
      expect(pairs.single.type, DuplicateMatchType.possibleName);
    });

    test('does not flag distinct people', () {
      final resumes = [
        _resume(id: 1, fullName: 'Amal Fernando', email: 'amal@a.com', phoneNumber: '0711111111'),
        _resume(id: 2, fullName: 'Nadeesha Jayawardena', email: 'nadeesha@b.com', phoneNumber: '0722222222'),
      ];

      final pairs = DuplicateDetector.findDuplicates(resumes);

      expect(pairs, isEmpty);
    });
  });
}
