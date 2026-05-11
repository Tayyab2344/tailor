import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:camera/camera.dart';
import 'package:pak_tailor_measure/core/theme/app_theme.dart';
import 'package:pak_tailor_measure/core/constants/app_constants.dart';
import 'package:pak_tailor_measure/features/measurement/providers/capture_flow_provider.dart';
import 'package:pak_tailor_measure/features/measurement/screens/measurement_result_screen.dart';

class GuidedCaptureScreen extends ConsumerStatefulWidget {
  const GuidedCaptureScreen({super.key});

  @override
  ConsumerState<GuidedCaptureScreen> createState() => _GuidedCaptureScreenState();
}

class _GuidedCaptureScreenState extends ConsumerState<GuidedCaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(captureFlowProvider.notifier).startCapture();
      _showHeightDialog();
    });
  }

  void _showHeightDialog() {
    double feet = 5;
    double inches = 8;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Enter Customer Height', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Required for AI scale calculation.', style: TextStyle(color: AppTheme.textMuted)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Feet', suffixText: 'ft'),
                    onChanged: (v) => feet = double.tryParse(v) ?? 5,
                    controller: TextEditingController(text: '5'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Inches', suffixText: 'in'),
                    onChanged: (v) => inches = double.tryParse(v) ?? 8,
                    controller: TextEditingController(text: '8'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              ref.read(captureFlowProvider.notifier).setHeight(feet: feet, inches: inches);
              Navigator.pop(ctx);
            },
            child: const Text('Start Capture'),
          ),
        ],
      ),
    );
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      _cameraController = CameraController(
        cameras.first, ResolutionPreset.high, enableAudio: false,
      );
      await _cameraController!.initialize();
      if (mounted) setState(() => _isCameraReady = true);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    if (_cameraController == null || _isCapturing) return;
    setState(() => _isCapturing = true);
    try {
      final image = await _cameraController!.takePicture();
      ref.read(captureFlowProvider.notifier).addPhoto(image.path);
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  void _processPhotos() {
    ref.read(captureFlowProvider.notifier).processPhotos(
      customerId: 'temp_customer',
      customerName: 'New Customer',
      userId: 'temp_user',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(captureFlowProvider);
    final poseIndex = state.currentPoseIndex;
    final photos = state.capturedPhotoPaths;
    final isProcessing = state.status == CaptureFlowStatus.processing;

    ref.listen(captureFlowProvider, (prev, next) {
      if (next.status == CaptureFlowStatus.done && next.result != null) {
        Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => MeasurementResultScreen(measurement: next.result!)),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () { ref.read(captureFlowProvider.notifier).reset(); Navigator.pop(context); },
        ),
        title: Text('Photo ${poseIndex + 1} of ${AppConstants.maxPhotos}',
          style: const TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          if (photos.length >= AppConstants.minPhotos)
            TextButton(
              onPressed: isProcessing ? null : _processPhotos,
              child: Text(isProcessing ? 'Processing...' : 'Done →',
                style: const TextStyle(color: AppTheme.primaryTeal, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isCameraReady && _cameraController != null)
            CameraPreview(_cameraController!)
          else
            const Center(child: CircularProgressIndicator(color: AppTheme.primaryTeal)),

          if (_isCameraReady && poseIndex < AppConstants.poseInstructions.length)
            _PoseGuideOverlay(poseIndex: poseIndex),

          if (isProcessing) _ProcessingOverlay(),

          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _BottomControls(
              photos: photos, poseIndex: poseIndex,
              isProcessing: isProcessing, isCapturing: _isCapturing,
              onCapture: _capturePhoto,
            ),
          ),
        ],
      ),
    );
  }
}

class _PoseGuideOverlay extends StatelessWidget {
  final int poseIndex;
  const _PoseGuideOverlay({required this.poseIndex});

  @override
  Widget build(BuildContext context) {
    final isFront = poseIndex == 0 || poseIndex == 2;
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 200, height: 400,
          decoration: BoxDecoration(
            border: Border.all(color: AppTheme.primaryTeal.withValues(alpha: 0.5), width: 2),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_outline, size: 120, color: AppTheme.primaryTeal.withValues(alpha: 0.3)),
              const SizedBox(height: 12),
              Text(isFront ? 'FRONT' : 'SIDE',
                style: TextStyle(color: AppTheme.primaryTeal.withValues(alpha: 0.6),
                  fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 4)),
            ],
          ),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat(reverse: true))
     .fadeIn(duration: 800.ms).then().fade(begin: 1, end: 0.6, duration: 1200.ms);
  }
}

class _ProcessingOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 64, height: 64,
              child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.primaryTeal)),
            const SizedBox(height: 24),
            const Text('Analyzing body measurements...',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('AI is extracting 30+ measurements',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _BottomControls extends StatelessWidget {
  final List<String> photos;
  final int poseIndex;
  final bool isProcessing;
  final bool isCapturing;
  final VoidCallback onCapture;

  const _BottomControls({
    required this.photos, required this.poseIndex,
    required this.isProcessing, required this.isCapturing,
    required this.onCapture,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.9)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (poseIndex < AppConstants.poseInstructions.length)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.cardDark.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryTeal.withValues(alpha: 0.3)),
              ),
              child: Text(AppConstants.poseInstructions[poseIndex],
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
            ).animate().fadeIn().slideY(begin: 0.1),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ...List.generate(photos.length, (i) => Container(
                width: 48, height: 48,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryTeal, width: 2),
                  image: DecorationImage(image: FileImage(File(photos[i])), fit: BoxFit.cover),
                ),
              ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8), duration: 300.ms)),
              const SizedBox(width: 16),
              if (poseIndex < AppConstants.maxPhotos && !isProcessing)
                GestureDetector(
                  onTap: onCapture,
                  child: Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCapturing ? AppTheme.primaryTeal : Colors.white,
                      ),
                    ),
                  ),
                ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.9, 0.9)),
            ],
          ),
        ],
      ),
    );
  }
}
