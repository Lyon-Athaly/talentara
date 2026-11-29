import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/models.dart';
import '../domain/app_failure.dart';
import '../domain/validation.dart';

/// Timestamp disimpan di Firestore; model UI tetap bebas dependency Firebase.
class FirestoreCodec {
  static Map<String, dynamic> _decode(Map<String, dynamic> value) => value.map(
    (key, item) => MapEntry(
      key,
      item is Timestamp
          ? item.toDate()
          : item is Map
          ? _decode(Map<String, dynamic>.from(item))
          : item,
    ),
  );

  static Employee employee(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null || data['id'] != doc.id) {
      throw const AppFailure(
        'Data karyawan tidak tersedia.',
        code: 'invalid-data',
      );
    }
    final value = Employee.fromJson(_decode(data));
    validateEmployee(value);
    return value;
  }

  static Training training(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null || data['id'] != doc.id) {
      throw const AppFailure(
        'Data pelatihan tidak tersedia.',
        code: 'invalid-data',
      );
    }
    final value = Training.fromJson(_decode(data));
    validateTraining(value, value.participantIds.toSet());
    for (final entry in value.results.entries) {
      if (!value.participantIds.contains(entry.key)) {
        throw const AppFailure(
          'Evaluasi memuat peserta yang tidak terdaftar.',
          code: 'invalid-data',
        );
      }
      validateResult(entry.value);
    }
    return value;
  }

  static Map<String, dynamic> employeeData(Employee value) {
    final data = value.toJson();
    data['emailKey'] = emailKey(value.email);
    if (value.assessment != null) {
      data['assessment'] = {
        ...value.assessment!.toJson(),
        'date': Timestamp.fromDate(value.assessment!.date),
      };
    }
    return data;
  }

  static Map<String, dynamic> trainingData(Training value) => {
    ...value.toJson(),
    'lastEvaluatedEmployeeId': null,
    'start': Timestamp.fromDate(value.start),
    'end': Timestamp.fromDate(value.end),
  };
}
