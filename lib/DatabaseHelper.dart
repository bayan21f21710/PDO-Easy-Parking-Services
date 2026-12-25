
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'BookingData.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String databasePath = await getDatabasesPath();
    String path = join(databasePath, 'parking.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL,
            role TEXT NOT NULL,
            phone TEXT
          )
        ''');

        await db.insert('users', {
          'name': 'Administrator',
          'email': 'admin@gmail.com',
          'password': '',
          'role': 'admin',
        });

        await db.insert('users', {
          'name': 'Demo User',
          'email': 'user@gmail.com',
          'password': '',
          'role': 'user',
        });

        await db.execute('''
          CREATE TABLE bookings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customerName TEXT NOT NULL,
            vehicleType TEXT NOT NULL,
            plateNumber TEXT NOT NULL,
            parkingDate TEXT NOT NULL,
            numberOfDays INTEGER NOT NULL,
            totalAmount REAL NOT NULL,
            userId INTEGER,
            startTime TEXT,
            endTime TEXT,
            slotNumber TEXT,
            firestoreId TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE users (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE,
              password TEXT NOT NULL,
              role TEXT NOT NULL
            )
          ''');

          await db.insert('users', {
            'name': 'Administrator',
            'email': 'admin@gmail.com',
            'password': '',
            'role': 'admin',
          });

          int demoUserId = await db.insert('users', {
            'name': 'Demo User',
            'email': 'user@gmail.com',
            'password': '',
            'role': 'user',
          });

          await db.execute(
            'ALTER TABLE bookings ADD COLUMN userId INTEGER',
          );

          await db.update(
            'bookings',
            {'userId': demoUserId},
          );
        }

        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE users ADD COLUMN phone TEXT',
          );

          await db.execute(
            'ALTER TABLE bookings ADD COLUMN startTime TEXT',
          );

          await db.execute(
            'ALTER TABLE bookings ADD COLUMN endTime TEXT',
          );

          await db.execute(
            'ALTER TABLE bookings ADD COLUMN slotNumber TEXT',
          );
        }

        if (oldVersion < 4) {
          await db.update(
            'users',
            {'password': ''},
          );
        }

        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE bookings ADD COLUMN firestoreId TEXT',
          );
        }
      },
    );
  }

  // Register a new user.
  // Password authentication is handled by Firebase.
  Future<int> registerUser(
      String name,
      String email,
      String password, {
        String phone = '',
      }) async {
    final db = await database;

    return await db.insert('users', {
      'name': name,
      'email': email,
      'password': '',
      'role': 'user',
      'phone': phone,
    });
  }

  // Get local user information after Firebase login.
  Future<Map<String, dynamic>?> getUserByEmail(
      String email,
      ) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  // Temporary old login method.
  Future<Map<String, dynamic>?> loginUser(
      String email,
      String password,
      ) async {
    return null;
  }

  // Add booking with optional Firestore ID.
  Future<int> insertBooking(
      BookingData booking,
      int userId, {
        String? firestoreId,
      }) async {
    final db = await database;

    return await db.insert('bookings', {
      'customerName': booking.customerName,
      'vehicleType': booking.vehicleType,
      'plateNumber': booking.plateNumber,
      'parkingDate': booking.parkingDate,
      'numberOfDays': booking.numberOfDays,
      'totalAmount': booking.totalAmount,
      'userId': userId,
      'startTime': booking.startTime,
      'endTime': booking.endTime,
      'slotNumber': booking.slotNumber,
      'firestoreId': firestoreId,
    });
  }

  // Convert stored date into DateTime.
  DateTime? _parseDate(String date) {
    try {
      List<String> parts = date.split('/');

      if (parts.length != 3) return null;

      int day = int.parse(parts[0]);
      int month = int.parse(parts[1]);
      int year = int.parse(parts[2]);

      return DateTime(year, month, day);
    } catch (e) {
      return null;
    }
  }

  // Check parking slot availability.
  Future<bool> isSlotAvailable({
    required String parkingDate,
    required String startTime,
    required String endTime,
    required String slotNumber,
    int? excludeBookingId,
  }) async {
    final db = await database;

    DateTime? requestedDate = _parseDate(parkingDate);

    if (requestedDate == null) return false;

    final existingBookings = await db.query(
      'bookings',
      columns: [
        'id',
        'parkingDate',
        'numberOfDays',
        'startTime',
        'endTime',
        'slotNumber',
      ],
      where: 'slotNumber = ?',
      whereArgs: [slotNumber],
    );

    int requestedStart =
        int.parse(startTime.substring(0, 2)) * 60 +
            int.parse(startTime.substring(3, 5));

    int requestedEnd =
        int.parse(endTime.substring(0, 2)) * 60 +
            int.parse(endTime.substring(3, 5));

    for (var booking in existingBookings) {
      if (excludeBookingId != null &&
          booking['id'] == excludeBookingId) {
        continue;
      }

      String? existingDateText =
      booking['parkingDate'] as String?;

      String? existingStart =
      booking['startTime'] as String?;

      String? existingEnd =
      booking['endTime'] as String?;

      int existingDays =
          (booking['numberOfDays'] as int?) ?? 1;

      if (existingDateText == null ||
          existingStart == null ||
          existingEnd == null ||
          existingStart.isEmpty ||
          existingEnd.isEmpty) {
        continue;
      }

      DateTime? existingDate = _parseDate(existingDateText);

      if (existingDate == null) continue;

      DateTime existingLastDate = existingDate.add(
        Duration(days: existingDays - 1),
      );

      bool sameDateRange =
          !requestedDate.isBefore(existingDate) &&
              !requestedDate.isAfter(existingLastDate);

      int existingStartMinutes =
          int.parse(existingStart.substring(0, 2)) * 60 +
              int.parse(existingStart.substring(3, 5));

      int existingEndMinutes =
          int.parse(existingEnd.substring(0, 2)) * 60 +
              int.parse(existingEnd.substring(3, 5));

      bool overlappingTime =
          existingStartMinutes < requestedEnd &&
              existingEndMinutes > requestedStart;

      if (sameDateRange && overlappingTime) {
        return false;
      }
    }

    return true;
  }

  // Get bookings with employee email and phone.
  Future<List<Map<String, dynamic>>> getBookings({
    int? userId,
  }) async {
    final db = await database;

    if (userId == null) {
      return await db.rawQuery('''
        SELECT
          bookings.*,
          users.email AS userEmail,
          users.phone AS userPhone
        FROM bookings
        LEFT JOIN users
        ON bookings.userId = users.id
      ''');
    }

    return await db.rawQuery('''
      SELECT
        bookings.*,
        users.email AS userEmail,
        users.phone AS userPhone
      FROM bookings
      LEFT JOIN users
      ON bookings.userId = users.id
      WHERE bookings.userId = ?
    ''', [userId]);
  }

  // Update booking.
  Future<int> updateBooking(
      int id,
      BookingData booking,
      int userId,
      ) async {
    final db = await database;

    return await db.update(
      'bookings',
      {
        'customerName': booking.customerName,
        'vehicleType': booking.vehicleType,
        'plateNumber': booking.plateNumber,
        'parkingDate': booking.parkingDate,
        'numberOfDays': booking.numberOfDays,
        'totalAmount': booking.totalAmount,
        'startTime': booking.startTime,
        'endTime': booking.endTime,
        'slotNumber': booking.slotNumber,
      },
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
    );
  }

  // Delete booking belonging to the current user.
  Future<int> deleteBooking(int id, int userId) async {
    final db = await database;

    return await db.delete(
      'bookings',
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
    );
  }

  // Admin: Delete one selected booking.
  Future<int> deleteBookingByAdmin(int id) async {
    final db = await database;

    return await db.delete(
      'bookings',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Admin: Reset all bookings.
  Future<int> resetBookings() async {
    final db = await database;

    return await db.delete('bookings');
  }
}
