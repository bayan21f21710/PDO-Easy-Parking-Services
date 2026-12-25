
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'BookingData.dart';

class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Administrator Firebase UID.
  static const String adminUid =
      'H0gVbPAEkiXoeNhyFVFj6enzKNV2';

  // Maximum booking duration is 50 days.
  static const int maxBookingDays = 50;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection('bookings');

  CollectionReference<Map<String, dynamic>> get _reservations =>
      _firestore.collection('slotReservations');

  String get _currentUid {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    return user.uid;
  }

  bool get _isAdmin => _currentUid == adminUid;

  // Convert date from dd/MM/yyyy to DateTime.
  DateTime? _parseDate(String date) {
    try {
      final parts = date.split('/');

      if (parts.length != 3) return null;

      final day = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final year = int.parse(parts[2]);

      final result = DateTime(year, month, day);

      if (result.day != day ||
          result.month != month ||
          result.year != year) {
        return null;
      }

      return result;
    } catch (_) {
      return null;
    }
  }

  // Convert time to minutes.
  int _timeToMinutes(String time) {
    final parts = time.split(':');

    if (parts.length != 2) {
      throw Exception('Invalid time format.');
    }

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    if (hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      throw Exception('Invalid booking time.');
    }

    return hour * 60 + minute;
  }

  // Convert date to yyyy-MM-dd.
  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Validate booking information.
  DateTime _validateBooking(BookingData booking) {
    final startDate = _parseDate(booking.parkingDate);

    if (startDate == null) {
      throw Exception('Invalid parking date.');
    }

    if (booking.numberOfDays < 1 ||
        booking.numberOfDays > maxBookingDays) {
      throw Exception(
        'Number of booking days must be between 1 and $maxBookingDays.',
      );
    }

    if (booking.slotNumber.trim().isEmpty) {
      throw Exception('Please select a parking slot.');
    }

    final startMinutes = _timeToMinutes(booking.startTime);
    final endMinutes = _timeToMinutes(booking.endTime);

    if (startMinutes >= endMinutes) {
      throw Exception('End time must be after start time.');
    }

    return startDate;
  }

  // Check parking slot availability.
  Future<bool> isSlotAvailable({
    required String parkingDate,
    required String startTime,
    required String endTime,
    required String slotNumber,
    String? excludeFirestoreId,
  }) async {
    final requestedDate = _parseDate(parkingDate);

    if (requestedDate == null ||
        slotNumber.trim().isEmpty) {
      return false;
    }

    try {
      final requestedStart = _timeToMinutes(startTime);
      final requestedEnd = _timeToMinutes(endTime);

      if (requestedStart >= requestedEnd) {
        return false;
      }

      final snapshot = await _reservations
          .where('slotNumber', isEqualTo: slotNumber)
          .where(
        'dateKey',
        isEqualTo: _dateKey(requestedDate),
      )
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();

        // Ignore the current booking when editing.
        if (excludeFirestoreId != null &&
            data['bookingId'] == excludeFirestoreId) {
          continue;
        }

        final existingStart =
            (data['startMinutes'] as num?)?.toInt() ?? 0;

        final existingEnd =
            (data['endMinutes'] as num?)?.toInt() ?? 0;

        // Check whether the requested time overlaps.
        final overlapping =
            existingStart < requestedEnd &&
                existingEnd > requestedStart;

        if (overlapping) {
          return false;
        }
      }

      return true;
    } catch (e) {
      throw Exception('Could not check parking availability: $e');
    }
  }

  // Check all days before saving or updating a booking.
  Future<void> _checkBookingAvailability(
      BookingData booking, {
        String? excludeFirestoreId,
      }) async {
    final startDate = _validateBooking(booking);

    for (int i = 0; i < booking.numberOfDays; i++) {
      final date = startDate.add(Duration(days: i));

      final available = await isSlotAvailable(
        parkingDate:
        '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/'
            '${date.year}',
        startTime: booking.startTime,
        endTime: booking.endTime,
        slotNumber: booking.slotNumber,
        excludeFirestoreId: excludeFirestoreId,
      );

      if (!available) {
        throw Exception(
          'Parking slot ${booking.slotNumber} is not available '
              'on ${_dateKey(date)}.',
        );
      }
    }
  }

  // Create reservation documents for every booking day.
  void _addReservationDocuments({
    required WriteBatch batch,
    required String bookingId,
    required String ownerUid,
    required BookingData booking,
  }) {
    final startDate = _validateBooking(booking);

    final startMinutes = _timeToMinutes(booking.startTime);
    final endMinutes = _timeToMinutes(booking.endTime);

    for (int i = 0; i < booking.numberOfDays; i++) {
      final date = startDate.add(Duration(days: i));

      final reservation = _reservations.doc();

      batch.set(reservation, {
        'bookingId': bookingId,
        'ownerUid': ownerUid,
        'slotNumber': booking.slotNumber,
        'dateKey': _dateKey(date),
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
      });
    }
  }

  // Add a new booking to Firestore.
  Future<String> addBooking(BookingData booking) async {
    final uid = _currentUid;

    await _checkBookingAvailability(booking);

    final doc = _bookings.doc();
    final batch = _firestore.batch();

    batch.set(doc, {
      'ownerUid': uid,
      'userEmail':
      FirebaseAuth.instance.currentUser?.email ?? '',
      'customerName': booking.customerName,
      'vehicleType': booking.vehicleType,
      'plateNumber': booking.plateNumber,
      'parkingDate': booking.parkingDate,
      'numberOfDays': booking.numberOfDays,
      'totalAmount': booking.totalAmount,
      'startTime': booking.startTime,
      'endTime': booking.endTime,
      'slotNumber': booking.slotNumber,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _addReservationDocuments(
      batch: batch,
      bookingId: doc.id,
      ownerUid: uid,
      booking: booking,
    );

    await batch.commit();

    return doc.id;
  }

  // Get bookings belonging to the logged-in employee.
  Future<List<Map<String, dynamic>>> getMyBookings() async {
    final uid = _currentUid;

    final snapshot = await _bookings
        .where('ownerUid', isEqualTo: uid)
        .get();

    return snapshot.docs.map((doc) {
      return {
        ...doc.data(),
        'firestoreId': doc.id,
      };
    }).toList();
  }

  // Get all bookings for the administrator.
  Future<List<Map<String, dynamic>>> getAllBookings() async {
    if (!_isAdmin) {
      throw Exception('Administrator access only.');
    }

    final snapshot = await _bookings.get();

    return snapshot.docs.map((doc) {
      return {
        ...doc.data(),
        'firestoreId': doc.id,
      };
    }).toList();
  }

  // Update an existing booking.
  Future<void> updateBooking(
      String firestoreId,
      BookingData booking,
      ) async {
    final uid = _currentUid;

    final bookingRef = _bookings.doc(firestoreId);

    final existingBooking = await bookingRef.get();

    if (!existingBooking.exists) {
      throw Exception('Booking not found.');
    }

    final ownerUid =
    existingBooking.data()?['ownerUid']?.toString();

    if (ownerUid == null) {
      throw Exception('Booking owner information is missing.');
    }

    if (ownerUid != uid && !_isAdmin) {
      throw Exception('You cannot update this booking.');
    }

    await _checkBookingAvailability(
      booking,
      excludeFirestoreId: firestoreId,
    );

    Query<Map<String, dynamic>> reservationQuery =
    _reservations.where(
      'bookingId',
      isEqualTo: firestoreId,
    );

    if (!_isAdmin) {
      reservationQuery = reservationQuery.where(
        'ownerUid',
        isEqualTo: uid,
      );
    }

    final oldReservations = await reservationQuery.get();

    final totalWrites =
        oldReservations.docs.length +
            booking.numberOfDays +
            1;

    if (totalWrites > 500) {
      throw Exception(
        'Too many reservation records to update in one operation.',
      );
    }

    final batch = _firestore.batch();

    for (final reservation in oldReservations.docs) {
      batch.delete(reservation.reference);
    }

    batch.update(bookingRef, {
      'customerName': booking.customerName,
      'vehicleType': booking.vehicleType,
      'plateNumber': booking.plateNumber,
      'parkingDate': booking.parkingDate,
      'numberOfDays': booking.numberOfDays,
      'totalAmount': booking.totalAmount,
      'startTime': booking.startTime,
      'endTime': booking.endTime,
      'slotNumber': booking.slotNumber,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _addReservationDocuments(
      batch: batch,
      bookingId: firestoreId,
      ownerUid: ownerUid,
      booking: booking,
    );

    await batch.commit();
  }

  // Delete one booking.
  Future<void> deleteBooking(String firestoreId) async {
    final uid = _currentUid;

    final bookingRef = _bookings.doc(firestoreId);
    final booking = await bookingRef.get();

    if (!booking.exists) return;

    final ownerUid =
    booking.data()?['ownerUid']?.toString();

    if (ownerUid != uid && !_isAdmin) {
      throw Exception('You cannot delete this booking.');
    }

    Query<Map<String, dynamic>> reservationQuery =
    _reservations.where(
      'bookingId',
      isEqualTo: firestoreId,
    );

    if (!_isAdmin) {
      reservationQuery = reservationQuery.where(
        'ownerUid',
        isEqualTo: uid,
      );
    }

    final reservations = await reservationQuery.get();

    if (reservations.docs.length + 1 > 500) {
      throw Exception(
        'Too many reservation records to delete in one operation.',
      );
    }

    final batch = _firestore.batch();

    for (final reservation in reservations.docs) {
      batch.delete(reservation.reference);
    }

    batch.delete(bookingRef);

    await batch.commit();
  }

  // Delete all bookings (administrator only).
  Future<void> resetBookings() async {
    if (!_isAdmin) {
      throw Exception('Administrator access only.');
    }

    final bookingsSnapshot = await _bookings.get();
    final reservationsSnapshot = await _reservations.get();

    final allDocuments = [
      ...bookingsSnapshot.docs,
      ...reservationsSnapshot.docs,
    ];

    for (var i = 0; i < allDocuments.length; i += 450) {
      final batch = _firestore.batch();

      final end = (i + 450 < allDocuments.length)
          ? i + 450
          : allDocuments.length;

      for (final doc in allDocuments.sublist(i, end)) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    }
  }
}
