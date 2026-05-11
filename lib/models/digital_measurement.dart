import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pak_tailor_measure/core/constants/app_constants.dart';

/// Represents a complete digital measurement record.
class DigitalMeasurement {
  final String id;
  final String customerId;
  final String customerName;
  final String garmentType;
  final Map<String, double> measurements; // key -> value in inches
  final String unit; // 'inches' or 'cm'
  final List<String> photoUrls; // uploaded capture photos
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy; // user ID who took measurement
  final int version;
  final String? shareToken; // for shareable links

  DigitalMeasurement({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.garmentType,
    required this.measurements,
    this.unit = 'inches',
    this.photoUrls = const [],
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    this.version = 1,
    this.shareToken,
  });

  factory DigitalMeasurement.fromMap(Map<String, dynamic> map, String docId) {
    final rawMeasurements = map['measurements'] as Map<String, dynamic>? ?? {};
    final measurements = rawMeasurements.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    );

    return DigitalMeasurement(
      id: docId,
      customerId: map['customerId'] ?? '',
      customerName: map['customerName'] ?? '',
      garmentType: map['garmentType'] ?? 'Shalwar Kameez',
      measurements: measurements,
      unit: map['unit'] ?? 'inches',
      photoUrls: List<String>.from(map['photoUrls'] ?? []),
      notes: map['notes'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: map['createdBy'] ?? '',
      version: map['version'] ?? 1,
      shareToken: map['shareToken'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'garmentType': garmentType,
      'measurements': measurements,
      'unit': unit,
      'photoUrls': photoUrls,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
      'version': version,
      'shareToken': shareToken,
    };
  }

  DigitalMeasurement copyWith({
    String? garmentType,
    Map<String, double>? measurements,
    String? unit,
    List<String>? photoUrls,
    String? notes,
    DateTime? updatedAt,
    int? version,
    String? shareToken,
  }) {
    return DigitalMeasurement(
      id: id,
      customerId: customerId,
      customerName: customerName,
      garmentType: garmentType ?? this.garmentType,
      measurements: measurements ?? this.measurements,
      unit: unit ?? this.unit,
      photoUrls: photoUrls ?? this.photoUrls,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      createdBy: createdBy,
      version: version ?? this.version,
      shareToken: shareToken ?? this.shareToken,
    );
  }

  // ─── Grouped Accessors ───

  Map<String, double> get upperBodyMeasurements {
    return Map.fromEntries(
      measurements.entries
          .where((e) => AppConstants.upperBodyKeys.contains(e.key)),
    );
  }

  Map<String, double> get lowerBodyMeasurements {
    return Map.fromEntries(
      measurements.entries
          .where((e) => AppConstants.lowerBodyKeys.contains(e.key)),
    );
  }

  Map<String, double> get otherMeasurements {
    return Map.fromEntries(
      measurements.entries
          .where((e) => AppConstants.otherKeys.contains(e.key)),
    );
  }

  /// Build a WhatsApp-shareable text summary.
  String toShareText() {
    final buffer = StringBuffer();
    buffer.writeln('📐 *$customerName — $garmentType*');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');

    void writeGroup(String title, Map<String, double> group) {
      if (group.isEmpty) return;
      buffer.writeln('\n*$title*');
      for (final entry in group.entries) {
        final label =
            AppConstants.measurementLabels[entry.key] ?? entry.key;
        buffer.writeln('  $label: ${entry.value} $unit');
      }
    }

    writeGroup('👔 Upper Body', upperBodyMeasurements);
    writeGroup('👖 Lower Body', lowerBodyMeasurements);
    writeGroup('📏 Other', otherMeasurements);

    if (notes != null && notes!.isNotEmpty) {
      buffer.writeln('\n📝 *Notes:* $notes');
    }

    buffer.writeln('\n_Measured via PakTailor_');
    return buffer.toString();
  }
}
