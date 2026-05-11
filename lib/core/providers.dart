import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pak_tailor_measure/services/firestore_service.dart';
import 'package:pak_tailor_measure/services/measurement_api_service.dart';
import 'package:pak_tailor_measure/services/sharing_service.dart';

/// Global service providers.
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

final measurementApiServiceProvider = Provider<MeasurementApiService>((ref) {
  return MeasurementApiService();
});

final sharingServiceProvider = Provider<SharingService>((ref) {
  return SharingService();
});
