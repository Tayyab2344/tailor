import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Service that uses Google ML Kit to detect body pose landmarks from photos.
class PoseEstimationService {
  PoseDetector? _poseDetector;

  PoseDetector get _detector {
    _poseDetector ??= PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.single,
        model: PoseDetectionModel.accurate,
      ),
    );
    return _poseDetector!;
  }

  /// Detect pose landmarks from a photo file path.
  /// Returns null if no pose is detected.
  Future<Pose?> detectPose(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final poses = await _detector.processImage(inputImage);

    if (poses.isEmpty) return null;
    return poses.first;
  }

  /// Detect poses from multiple photos and return the best one per photo.
  Future<List<Pose?>> detectPosesFromPhotos(List<String> photoPaths) async {
    final results = <Pose?>[];
    for (final path in photoPaths) {
      results.add(await detectPose(path));
    }
    return results;
  }

  /// Get a specific landmark from a pose.
  static PoseLandmark? getLandmark(Pose pose, PoseLandmarkType type) {
    return pose.landmarks[type];
  }

  /// Calculate pixel distance between two landmarks.
  static double? distanceBetween(
    Pose pose,
    PoseLandmarkType type1,
    PoseLandmarkType type2,
  ) {
    final l1 = pose.landmarks[type1];
    final l2 = pose.landmarks[type2];
    if (l1 == null || l2 == null) return null;

    final dx = l1.x - l2.x;
    final dy = l1.y - l2.y;
    return _sqrt(dx * dx + dy * dy);
  }

  /// Calculate the midpoint between two landmarks.
  static ({double x, double y})? midpoint(
    Pose pose,
    PoseLandmarkType type1,
    PoseLandmarkType type2,
  ) {
    final l1 = pose.landmarks[type1];
    final l2 = pose.landmarks[type2];
    if (l1 == null || l2 == null) return null;

    return (x: (l1.x + l2.x) / 2, y: (l1.y + l2.y) / 2);
  }

  /// Check if a landmark is detected with reasonable confidence.
  static bool isLandmarkVisible(Pose pose, PoseLandmarkType type,
      {double minLikelihood = 0.5}) {
    final landmark = pose.landmarks[type];
    if (landmark == null) return false;
    return landmark.likelihood >= minLikelihood;
  }

  /// Dispose the pose detector when done.
  Future<void> dispose() async {
    await _poseDetector?.close();
    _poseDetector = null;
  }

  static double _sqrt(double value) {
    if (value <= 0) return 0;
    double x = value;
    double y = 1;
    const double e = 0.001;
    while (x - y > e) {
      x = (x + y) / 2;
      y = value / x;
    }
    return x;
  }
}
