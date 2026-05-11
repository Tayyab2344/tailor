import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pak_tailor_measure/models/digital_measurement.dart';
import 'package:pak_tailor_measure/core/providers.dart';
import 'package:pak_tailor_measure/services/measurement_api_service.dart';

/// State for the measurement capture & processing flow.
enum CaptureFlowStatus { idle, capturing, processing, done, error }

class CaptureFlowState {
  final CaptureFlowStatus status;
  final List<String> capturedPhotoPaths;
  final String selectedGarmentType;
  final int currentPoseIndex;
  final double? knownHeightInches; // user's real height for scale
  final double? knownHeightFeet;
  final double? knownHeightInchesRemainder;
  final DigitalMeasurement? result;
  final String? errorMessage;
  final double confidence; // measurement confidence 0-1
  final String? methodLabel; // how measurement was taken

  const CaptureFlowState({
    this.status = CaptureFlowStatus.idle,
    this.capturedPhotoPaths = const [],
    this.selectedGarmentType = 'Shalwar Kameez',
    this.currentPoseIndex = 0,
    this.knownHeightInches,
    this.knownHeightFeet,
    this.knownHeightInchesRemainder,
    this.result,
    this.errorMessage,
    this.confidence = 0,
    this.methodLabel,
  });

  CaptureFlowState copyWith({
    CaptureFlowStatus? status,
    List<String>? capturedPhotoPaths,
    String? selectedGarmentType,
    int? currentPoseIndex,
    double? knownHeightInches,
    double? knownHeightFeet,
    double? knownHeightInchesRemainder,
    DigitalMeasurement? result,
    String? errorMessage,
    double? confidence,
    String? methodLabel,
  }) {
    return CaptureFlowState(
      status: status ?? this.status,
      capturedPhotoPaths: capturedPhotoPaths ?? this.capturedPhotoPaths,
      selectedGarmentType: selectedGarmentType ?? this.selectedGarmentType,
      currentPoseIndex: currentPoseIndex ?? this.currentPoseIndex,
      knownHeightInches: knownHeightInches ?? this.knownHeightInches,
      knownHeightFeet: knownHeightFeet ?? this.knownHeightFeet,
      knownHeightInchesRemainder:
          knownHeightInchesRemainder ?? this.knownHeightInchesRemainder,
      result: result ?? this.result,
      errorMessage: errorMessage ?? this.errorMessage,
      confidence: confidence ?? this.confidence,
      methodLabel: methodLabel ?? this.methodLabel,
    );
  }

  /// Computed total height in inches from feet + inches input.
  double get totalHeightInches {
    if (knownHeightInches != null) return knownHeightInches!;
    final feet = knownHeightFeet ?? 5;
    final inches = knownHeightInchesRemainder ?? 8;
    return (feet * 12) + inches;
  }
}

class CaptureFlowNotifier extends StateNotifier<CaptureFlowState> {
  final Ref ref;

  CaptureFlowNotifier(this.ref) : super(const CaptureFlowState());

  void setGarmentType(String type) {
    state = state.copyWith(selectedGarmentType: type);
  }

  void setHeight({required double feet, required double inches}) {
    state = state.copyWith(
      knownHeightFeet: feet,
      knownHeightInchesRemainder: inches,
      knownHeightInches: (feet * 12) + inches,
    );
  }

  void addPhoto(String path) {
    final updated = [...state.capturedPhotoPaths, path];
    state = state.copyWith(
      capturedPhotoPaths: updated,
      currentPoseIndex: updated.length,
    );
  }

  void removePhoto(int index) {
    final updated = [...state.capturedPhotoPaths]..removeAt(index);
    state = state.copyWith(
      capturedPhotoPaths: updated,
      currentPoseIndex: updated.length,
    );
  }

  void startCapture() {
    state = state.copyWith(
      status: CaptureFlowStatus.capturing,
      capturedPhotoPaths: [],
      currentPoseIndex: 0,
      result: null,
      errorMessage: null,
      confidence: 0,
      methodLabel: null,
    );
  }

  /// Process captured photos through ML Kit Pose Detection.
  Future<void> processPhotos({
    required String customerId,
    required String customerName,
    required String userId,
  }) async {
    if (state.capturedPhotoPaths.length < 2) {
      state = state.copyWith(
        status: CaptureFlowStatus.error,
        errorMessage: 'At least 2 photos required (front + side)',
      );
      return;
    }

    if (state.totalHeightInches < 36 || state.totalHeightInches > 96) {
      state = state.copyWith(
        status: CaptureFlowStatus.error,
        errorMessage: 'Please enter a valid height (3ft - 8ft)',
      );
      return;
    }

    state = state.copyWith(status: CaptureFlowStatus.processing);

    try {
      final apiService = ref.read(measurementApiServiceProvider);
      final result = await apiService.extractMeasurements(
        photoPaths: state.capturedPhotoPaths,
        garmentType: state.selectedGarmentType,
        knownHeightInches: state.totalHeightInches,
      );

      final now = DateTime.now();
      final measurement = DigitalMeasurement(
        id: '',
        customerId: customerId,
        customerName: customerName,
        garmentType: state.selectedGarmentType,
        measurements: result.measurements,
        photoUrls: state.capturedPhotoPaths,
        createdAt: now,
        updatedAt: now,
        createdBy: userId,
      );

      state = state.copyWith(
        status: CaptureFlowStatus.done,
        result: measurement,
        confidence: result.confidence,
        methodLabel: result.methodLabel,
      );
    } catch (e) {
      state = state.copyWith(
        status: CaptureFlowStatus.error,
        errorMessage: 'Failed to process: ${e.toString()}',
      );
    }
  }

  void reset() {
    state = const CaptureFlowState();
  }
}

final captureFlowProvider =
    StateNotifierProvider<CaptureFlowNotifier, CaptureFlowState>((ref) {
  return CaptureFlowNotifier(ref);
});
