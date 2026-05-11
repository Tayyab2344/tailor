import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pak_tailor_measure/core/constants/app_constants.dart';
import 'package:pak_tailor_measure/models/customer.dart';
import 'package:pak_tailor_measure/models/digital_measurement.dart';
import 'package:uuid/uuid.dart';

/// Firebase Firestore service for CRUD operations on customers and measurements.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // ─── Customers ───

  /// Add a new customer.
  Future<Customer> addCustomer(Customer customer) async {
    final doc = _db
        .collection(AppConstants.customersCollection)
        .doc(customer.id.isEmpty ? null : customer.id);
    await doc.set(customer.toMap());
    return customer;
  }

  /// Get all customers for a given owner.
  Stream<List<Customer>> getCustomers(String ownerId) {
    return _db
        .collection(AppConstants.customersCollection)
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Customer.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Search customers by name (client-side filter for simplicity).
  Future<List<Customer>> searchCustomers(String ownerId, String query) async {
    final snapshot = await _db
        .collection(AppConstants.customersCollection)
        .where('ownerId', isEqualTo: ownerId)
        .get();

    final lowerQuery = query.toLowerCase();
    return snapshot.docs
        .map((doc) => Customer.fromMap(doc.data(), doc.id))
        .where((c) =>
            c.name.toLowerCase().contains(lowerQuery) ||
            c.phone.contains(query))
        .toList();
  }

  /// Update a customer.
  Future<void> updateCustomer(Customer customer) async {
    await _db
        .collection(AppConstants.customersCollection)
        .doc(customer.id)
        .update(customer.toMap());
  }

  /// Delete a customer and all associated measurements.
  Future<void> deleteCustomer(String customerId) async {
    // Delete all measurements for this customer
    final measurementsDocs = await _db
        .collection(AppConstants.measurementsCollection)
        .where('customerId', isEqualTo: customerId)
        .get();
    for (final doc in measurementsDocs.docs) {
      await doc.reference.delete();
    }
    // Delete the customer
    await _db
        .collection(AppConstants.customersCollection)
        .doc(customerId)
        .delete();
  }

  // ─── Measurements ───

  /// Save a new measurement record.
  Future<DigitalMeasurement> saveMeasurement(
      DigitalMeasurement measurement) async {
    final docRef = _db
        .collection(AppConstants.measurementsCollection)
        .doc(measurement.id.isEmpty ? null : measurement.id);
    await docRef.set(measurement.toMap());
    return measurement;
  }

  /// Get all measurements for a customer, ordered by newest first.
  Stream<List<DigitalMeasurement>> getMeasurements(String customerId) {
    return _db
        .collection(AppConstants.measurementsCollection)
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map(
                (doc) => DigitalMeasurement.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Get latest measurement for a customer.
  Future<DigitalMeasurement?> getLatestMeasurement(String customerId) async {
    final snapshot = await _db
        .collection(AppConstants.measurementsCollection)
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return DigitalMeasurement.fromMap(doc.data(), doc.id);
  }

  /// Update an existing measurement.
  Future<void> updateMeasurement(DigitalMeasurement measurement) async {
    await _db
        .collection(AppConstants.measurementsCollection)
        .doc(measurement.id)
        .update(measurement.toMap());
  }

  /// Generate a share token for a measurement.
  Future<String> generateShareToken(String measurementId) async {
    final token = _uuid.v4().substring(0, 8);
    await _db
        .collection(AppConstants.measurementsCollection)
        .doc(measurementId)
        .update({'shareToken': token});

    // Store in shared_links collection for reverse lookup
    await _db.collection(AppConstants.sharedLinksCollection).doc(token).set({
      'measurementId': measurementId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return token;
  }

  /// Get measurement by share token.
  Future<DigitalMeasurement?> getMeasurementByToken(String token) async {
    final linkDoc = await _db
        .collection(AppConstants.sharedLinksCollection)
        .doc(token)
        .get();

    if (!linkDoc.exists) return null;
    final measurementId = linkDoc.data()?['measurementId'] as String?;
    if (measurementId == null) return null;

    final measurementDoc = await _db
        .collection(AppConstants.measurementsCollection)
        .doc(measurementId)
        .get();

    if (!measurementDoc.exists) return null;
    return DigitalMeasurement.fromMap(
        measurementDoc.data()!, measurementDoc.id);
  }
}
