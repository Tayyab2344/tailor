/// Application-wide constants for PakTailorMeasure.
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'PakTailor';
  static const String appTagline = 'Paperless Measurements, Perfect Fits';

  // Measurement Categories
  static const List<String> garmentTypes = [
    'Shalwar Kameez',
    'Suit',
    'Shirt',
    'Kurta',
    'Bridal',
    'Waistcoat',
    'Trouser',
    'Sherwani',
  ];

  // Measurement Groups
  static const List<String> upperBodyKeys = [
    'chest',
    'shoulder',
    'sleeveLength',
    'armHole',
    'neck',
    'frontLength',
    'backLength',
    'bicep',
    'wrist',
    'collarRound',
  ];

  static const List<String> lowerBodyKeys = [
    'waist',
    'hip',
    'inseam',
    'outseam',
    'thigh',
    'knee',
    'calf',
    'ankle',
    'crotchDepth',
  ];

  static const List<String> otherKeys = [
    'height',
    'weight',
    'torsoLength',
    'shoulderToWaist',
    'backWidth',
  ];

  // Human-readable labels for measurement keys
  static const Map<String, String> measurementLabels = {
    'chest': 'Chest / سینہ',
    'shoulder': 'Shoulder / کندھا',
    'sleeveLength': 'Sleeve Length / آستین',
    'armHole': 'Arm Hole / بغل',
    'neck': 'Neck / گردن',
    'frontLength': 'Front Length / اگلی لمبائی',
    'backLength': 'Back Length / پچھلی لمبائی',
    'bicep': 'Bicep / بازو',
    'wrist': 'Wrist / کلائی',
    'collarRound': 'Collar Round / کالر',
    'waist': 'Waist / کمر',
    'hip': 'Hip / کولہا',
    'inseam': 'Inseam / اندرونی لمبائی',
    'outseam': 'Outseam / باہری لمبائی',
    'thigh': 'Thigh / ران',
    'knee': 'Knee / گھٹنا',
    'calf': 'Calf / پنڈلی',
    'ankle': 'Ankle / ٹخنہ',
    'crotchDepth': 'Crotch Depth / قد',
    'height': 'Height / قد',
    'weight': 'Weight / وزن',
    'torsoLength': 'Torso Length / دھڑ',
    'shoulderToWaist': 'Shoulder to Waist / کندھے سے کمر',
    'backWidth': 'Back Width / پیٹھ چوڑائی',
  };

  // Units
  static const String defaultUnit = 'inches';
  static const List<String> supportedUnits = ['inches', 'cm'];

  // Capture flow
  static const int maxPhotos = 4;
  static const int minPhotos = 2;
  static const List<String> poseInstructions = [
    'Stand straight, arms slightly away from body — FRONT view',
    'Stand straight, arms slightly away from body — SIDE view',
    'Optional: Stand straight — BACK view',
    'Optional: Close-up of shoulder area',
  ];

  // WhatsApp
  static const String whatsappBaseUrl = 'https://wa.me/';
  static const String whatsappCountryCode = '92'; // Pakistan

  // Firebase Collections
  static const String customersCollection = 'customers';
  static const String measurementsCollection = 'measurements';
  static const String usersCollection = 'users';
  static const String sharedLinksCollection = 'shared_links';
}
