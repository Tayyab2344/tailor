import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:pak_tailor_measure/services/pose_estimation_service.dart';

/// Converts ML Kit pose landmarks into real-world body measurements.
///
/// Uses the user's known height as a reference scale to convert
/// pixel distances into real-world inches/cm.
class MeasurementCalculator {
  /// Calculate all body measurements from front and side pose data.
  ///
  /// [frontPose] — Pose detected from the front-facing photo.
  /// [sidePose] — Pose detected from the side-facing photo (optional).
  /// [knownHeightInches] — User's actual height in inches (for scale).
  static Map<String, double> calculateMeasurements({
    required Pose frontPose,
    Pose? sidePose,
    required double knownHeightInches,
  }) {
    final measurements = <String, double>{};

    // ─── Step 1: Calculate scale factor from front pose ───
    // Person's full height in pixels: top of head (nose as proxy) to ankle
    final pixelHeight = _getPixelHeight(frontPose);
    if (pixelHeight == null || pixelHeight < 10) {
      return _fallbackMeasurements(knownHeightInches);
    }

    final scaleFactor = knownHeightInches / pixelHeight;

    // ─── Step 2: Direct linear measurements from FRONT pose ───

    // Shoulder width
    final shoulderPx = PoseEstimationService.distanceBetween(
      frontPose,
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
    );
    if (shoulderPx != null) {
      measurements['shoulder'] = _round(shoulderPx * scaleFactor);
    }

    // Front length (shoulder to hip)
    final frontLengthPx = _averageDistance(
      frontPose,
      [(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip),
       (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip)],
    );
    if (frontLengthPx != null) {
      measurements['frontLength'] = _round(frontLengthPx * scaleFactor);
    }

    // Sleeve length (shoulder → elbow → wrist)
    final sleeveLeftPx = _chainDistance(frontPose, [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.leftWrist,
    ]);
    final sleeveRightPx = _chainDistance(frontPose, [
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.rightWrist,
    ]);
    final sleevePx = _avg(sleeveLeftPx, sleeveRightPx);
    if (sleevePx != null) {
      measurements['sleeveLength'] = _round(sleevePx * scaleFactor);
    }

    // Bicep width (arm width at elbow to shoulder midpoint — approximation)
    final bicepPx = _estimateLimbWidth(
      frontPose,
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.leftElbow,
      fraction: 0.4,
    );
    if (bicepPx != null) {
      // Approximate circumference from width: C ≈ width × π
      measurements['bicep'] = _round(bicepPx * scaleFactor * math.pi);
    }

    // Hip width
    final hipPx = PoseEstimationService.distanceBetween(
      frontPose,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
    );

    // Waist (approximate: slightly above hip, ~80% of hip width for men)
    if (hipPx != null) {
      final hipWidthInches = hipPx * scaleFactor;
      measurements['waist'] = _round(hipWidthInches * 0.85 * math.pi);
      measurements['hip'] = _round(hipWidthInches * math.pi);
    }

    // Inseam (hip to ankle)
    final inseamPx = _averageDistance(
      frontPose,
      [(PoseLandmarkType.leftHip, PoseLandmarkType.leftAnkle),
       (PoseLandmarkType.rightHip, PoseLandmarkType.rightAnkle)],
    );
    if (inseamPx != null) {
      measurements['inseam'] = _round(inseamPx * scaleFactor);
    }

    // Outseam (waist to ankle — use shoulder-to-hip + hip-to-ankle)
    if (frontLengthPx != null && inseamPx != null) {
      measurements['outseam'] = _round(
        (frontLengthPx * 0.3 + inseamPx) * scaleFactor,
      );
    }

    // Thigh (hip to knee distance as proxy for thigh length)
    final thighPx = _averageDistance(
      frontPose,
      [(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee),
       (PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee)],
    );
    if (thighPx != null) {
      // Approximate thigh circumference
      measurements['thigh'] = _round(thighPx * scaleFactor * 0.55 * math.pi);
    }

    // Knee (knee area width approximation)
    final kneePx = _averageDistance(
      frontPose,
      [(PoseLandmarkType.leftKnee, PoseLandmarkType.rightKnee)],
    );
    if (kneePx != null && hipPx != null) {
      measurements['knee'] = _round(kneePx * scaleFactor * 0.4 * math.pi);
    }

    // ─── Step 3: Derived measurements using anthropometric ratios ───

    // Height
    measurements['height'] = knownHeightInches;

    // Neck (anthropometric: ~37% of shoulder width for males)
    if (measurements.containsKey('shoulder')) {
      measurements['neck'] = _round(measurements['shoulder']! * 0.37 * math.pi);
    }

    // Collar round (slightly larger than neck)
    if (measurements.containsKey('neck')) {
      measurements['collarRound'] = _round(measurements['neck']! * 1.05);
    }

    // Back length (front length + ~1 inch)
    if (measurements.containsKey('frontLength')) {
      measurements['backLength'] = _round(measurements['frontLength']! + 1.0);
    }

    // Arm hole (bicep circumference + ~2 inches ease)
    if (measurements.containsKey('bicep')) {
      measurements['armHole'] = _round(measurements['bicep']! + 2.0);
    }

    // Wrist (anthropometric: ~55% of bicep circumference)
    if (measurements.containsKey('bicep')) {
      measurements['wrist'] = _round(measurements['bicep']! * 0.55);
    }

    // Calf (anthropometric: ~85% of knee circumference)
    if (measurements.containsKey('knee')) {
      measurements['calf'] = _round(measurements['knee']! * 0.85);
    }

    // Ankle (anthropometric: ~60% of calf)
    if (measurements.containsKey('calf')) {
      measurements['ankle'] = _round(measurements['calf']! * 0.60);
    }

    // Crotch depth (approximation from hip measurements)
    if (measurements.containsKey('inseam') &&
        measurements.containsKey('outseam')) {
      measurements['crotchDepth'] = _round(
        measurements['outseam']! - measurements['inseam']!,
      );
    }

    // ─── Step 4: Chest from FRONT + SIDE pose (best accuracy) ───
    if (shoulderPx != null) {
      double chestWidth = shoulderPx * scaleFactor * 1.05;
      double chestDepth;

      if (sidePose != null) {
        // Use side pose for depth measurement
        final sideShoulderPx = PoseEstimationService.distanceBetween(
          sidePose,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.rightShoulder,
        );
        chestDepth = sideShoulderPx != null
            ? sideShoulderPx * scaleFactor
            : chestWidth * 0.65;
      } else {
        // Estimate depth as ~65% of width (typical male proportion)
        chestDepth = chestWidth * 0.65;
      }

      // Chest circumference using ellipse perimeter approximation
      // Ramanujan approximation: π × [3(a+b) - √((3a+b)(a+3b))]
      final a = chestWidth / 2;
      final b = chestDepth / 2;
      final chestCircumference = math.pi *
          (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)));
      measurements['chest'] = _round(chestCircumference);
    }

    // Torso length & shoulder-to-waist
    if (measurements.containsKey('frontLength')) {
      measurements['torsoLength'] = _round(measurements['frontLength']! * 0.95);
      measurements['shoulderToWaist'] = _round(measurements['frontLength']! * 0.65);
    }

    // Back width (slightly less than shoulder)
    if (measurements.containsKey('shoulder')) {
      measurements['backWidth'] = _round(measurements['shoulder']! * 0.9);
    }

    return measurements;
  }

  // ─── Helper Methods ───

  /// Get full body height in pixels (nose to ankle midpoint).
  static double? _getPixelHeight(Pose pose) {
    // Use nose as top reference (head top isn't a landmark)
    final nose = pose.landmarks[PoseLandmarkType.nose];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (nose == null) return null;
    if (leftAnkle == null && rightAnkle == null) return null;

    final ankleY = leftAnkle != null && rightAnkle != null
        ? (leftAnkle.y + rightAnkle.y) / 2
        : (leftAnkle?.y ?? rightAnkle!.y);

    // Add ~10% above nose to account for top of head
    final headTop = nose.y - (ankleY - nose.y) * 0.1;
    return ankleY - headTop;
  }

  /// Average the distance of multiple landmark pairs.
  static double? _averageDistance(
    Pose pose,
    List<(PoseLandmarkType, PoseLandmarkType)> pairs,
  ) {
    double total = 0;
    int count = 0;
    for (final (t1, t2) in pairs) {
      final d = PoseEstimationService.distanceBetween(pose, t1, t2);
      if (d != null) {
        total += d;
        count++;
      }
    }
    return count > 0 ? total / count : null;
  }

  /// Calculate chained distance through multiple landmarks (e.g. shoulder→elbow→wrist).
  static double? _chainDistance(Pose pose, List<PoseLandmarkType> chain) {
    if (chain.length < 2) return null;
    double total = 0;
    for (int i = 0; i < chain.length - 1; i++) {
      final d = PoseEstimationService.distanceBetween(pose, chain[i], chain[i + 1]);
      if (d == null) return null;
      total += d;
    }
    return total;
  }

  /// Estimate limb width at a fraction along the limb.
  static double? _estimateLimbWidth(
    Pose pose,
    PoseLandmarkType start,
    PoseLandmarkType end, {
    double fraction = 0.5,
  }) {
    final d = PoseEstimationService.distanceBetween(pose, start, end);
    if (d == null) return null;
    // Approximate limb width as ~15-20% of limb length
    return d * 0.18;
  }

  /// Average two nullable values.
  static double? _avg(double? a, double? b) {
    if (a != null && b != null) return (a + b) / 2;
    return a ?? b;
  }

  /// Round to 1 decimal place.
  static double _round(double value) {
    return (value * 10).roundToDouble() / 10;
  }

  /// Fallback measurements when pose detection fails.
  /// Uses anthropometric proportions based on height.
  static Map<String, double> _fallbackMeasurements(double heightInches) {
    final h = heightInches;
    return {
      'height': h,
      'chest': _round(h * 0.58),
      'shoulder': _round(h * 0.265),
      'sleeveLength': _round(h * 0.37),
      'armHole': _round(h * 0.28),
      'neck': _round(h * 0.225),
      'frontLength': _round(h * 0.41),
      'backLength': _round(h * 0.42),
      'bicep': _round(h * 0.19),
      'wrist': _round(h * 0.105),
      'collarRound': _round(h * 0.236),
      'waist': _round(h * 0.50),
      'hip': _round(h * 0.59),
      'inseam': _round(h * 0.45),
      'outseam': _round(h * 0.62),
      'thigh': _round(h * 0.34),
      'knee': _round(h * 0.22),
      'calf': _round(h * 0.22),
      'ankle': _round(h * 0.14),
      'crotchDepth': _round(h * 0.155),
      'torsoLength': _round(h * 0.265),
      'shoulderToWaist': _round(h * 0.265),
      'backWidth': _round(h * 0.24),
    };
  }
}
