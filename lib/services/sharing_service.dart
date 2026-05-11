import 'package:url_launcher/url_launcher.dart';
import 'package:pak_tailor_measure/models/digital_measurement.dart';

/// Service for sharing measurements via WhatsApp and other channels.
class SharingService {
  /// Share measurement via WhatsApp to a specific phone number.
  Future<bool> shareViaWhatsApp({
    required DigitalMeasurement measurement,
    required String phoneNumber,
  }) async {
    final text = Uri.encodeComponent(measurement.toShareText());
    final cleanPhone = _cleanPhoneNumber(phoneNumber);
    final url = Uri.parse('https://wa.me/$cleanPhone?text=$text');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }

  /// Share measurement via WhatsApp without a specific number (opens contact picker).
  Future<bool> shareViaWhatsAppGeneric({
    required DigitalMeasurement measurement,
  }) async {
    final text = Uri.encodeComponent(measurement.toShareText());
    final url = Uri.parse('https://wa.me/?text=$text');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }

  /// Clean Pakistani phone number to international format.
  String _cleanPhoneNumber(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) {
      cleaned = '92${cleaned.substring(1)}';
    } else if (!cleaned.startsWith('92')) {
      cleaned = '92$cleaned';
    }
    return cleaned;
  }
}
