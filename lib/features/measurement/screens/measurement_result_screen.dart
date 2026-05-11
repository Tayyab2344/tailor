import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pak_tailor_measure/core/theme/app_theme.dart';
import 'package:pak_tailor_measure/core/constants/app_constants.dart';
import 'package:pak_tailor_measure/core/widgets/common_widgets.dart';
import 'package:pak_tailor_measure/models/digital_measurement.dart';
import 'package:pak_tailor_measure/services/sharing_service.dart';

class MeasurementResultScreen extends StatefulWidget {
  final DigitalMeasurement measurement;

  const MeasurementResultScreen({super.key, required this.measurement});

  @override
  State<MeasurementResultScreen> createState() => _MeasurementResultScreenState();
}

class _MeasurementResultScreenState extends State<MeasurementResultScreen> {
  late DigitalMeasurement _measurement;
  final _sharingService = SharingService();

  @override
  void initState() {
    super.initState();
    _measurement = widget.measurement;
  }

  void _editMeasurement(MapEntry<String, double> entry) {
    final controller = TextEditingController(text: entry.value.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit ${AppConstants.measurementLabels[entry.key] ?? entry.key}',
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18),
          decoration: InputDecoration(
            suffixText: _measurement.unit,
            suffixStyle: const TextStyle(color: AppTheme.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(controller.text);
              if (value != null) {
                setState(() {
                  final updated = Map<String, double>.from(_measurement.measurements);
                  updated[entry.key] = value;
                  _measurement = _measurement.copyWith(measurements: updated);
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _shareWhatsApp() {
    _sharingService.shareViaWhatsAppGeneric(measurement: _measurement);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Measurement Results'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Measurement saved!')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Customer & garment header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppTheme.glowShadow(AppTheme.primaryTeal),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        _measurement.customerName,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _measurement.garmentType,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_measurement.measurements.length} measurements • ${_measurement.unit}',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.05),

            const SizedBox(height: 24),

            // Tap to edit hint
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.accentGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentGold.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.touch_app_rounded, color: AppTheme.accentGold, size: 18),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Tap any measurement to edit manually',
                      style: TextStyle(color: AppTheme.accentGold, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 24),

            // Upper Body
            MeasurementGroupCard(
              title: 'Upper Body',
              icon: Icons.accessibility_new_rounded,
              measurements: _measurement.upperBodyMeasurements,
              labels: AppConstants.measurementLabels,
              unit: _measurement.unit,
              onEdit: _editMeasurement,
            ),

            // Lower Body
            MeasurementGroupCard(
              title: 'Lower Body',
              icon: Icons.directions_walk_rounded,
              measurements: _measurement.lowerBodyMeasurements,
              labels: AppConstants.measurementLabels,
              unit: _measurement.unit,
              onEdit: _editMeasurement,
            ),

            // Other
            MeasurementGroupCard(
              title: 'Other Measurements',
              icon: Icons.straighten_rounded,
              measurements: _measurement.otherMeasurements,
              labels: AppConstants.measurementLabels,
              unit: _measurement.unit,
              onEdit: _editMeasurement,
            ),

            const SizedBox(height: 24),

            // Action buttons
            SizedBox(
              width: double.infinity,
              child: GlowButton(
                label: 'Share via WhatsApp',
                icon: Icons.share_rounded,
                gradient: const LinearGradient(colors: [Color(0xFF25D366), Color(0xFF128C7E)]),
                onPressed: _shareWhatsApp,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.link_rounded),
                label: const Text('Generate Shareable Link'),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link generation requires Firebase setup')),
                  );
                },
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
