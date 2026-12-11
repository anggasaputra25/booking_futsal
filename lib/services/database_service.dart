import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/models/field_model.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const _databaseName = 'booking_futsal.db';
  static const _databaseVersion = 1;
  static const _fieldsTable = 'fields';
  static const _bookingsTable = 'bookings';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_fieldsTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            grass_type TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $_bookingsTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            field_id INTEGER NOT NULL,
            team_name TEXT NOT NULL,
            phone_number TEXT NOT NULL,
            booking_date TEXT NOT NULL,
            start_hour INTEGER NOT NULL,
            duration INTEGER NOT NULL,
            total_price INTEGER NOT NULL,
            deposit_amount INTEGER NOT NULL,
            paid_amount INTEGER NOT NULL,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (field_id) REFERENCES $_fieldsTable (id) ON DELETE RESTRICT
          )
        ''');
      },
    );
  }

  Future<List<FieldModel>> getFields() async {
    final db = await database;
    final maps = await db.query(
      _fieldsTable,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return maps.map(FieldModel.fromMap).toList();
  }

  Future<FieldModel> insertField(FieldModel field) async {
    final db = await database;
    final id = await db.insert(_fieldsTable, field.toMap());
    return field.copyWith(id: id);
  }

  Future<void> updateField(FieldModel field) async {
    if (field.id == null) {
      throw ArgumentError('ID lapangan tidak boleh kosong saat update.');
    }
    final db = await database;
    await db.update(
      _fieldsTable,
      field.toMap(),
      where: 'id = ?',
      whereArgs: [field.id],
    );
  }

  Future<bool> hasFieldBookings(int fieldId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM $_bookingsTable WHERE field_id = ?',
      [fieldId],
    );
    final count = Sqflite.firstIntValue(result) ?? 0;
    return count > 0;
  }

  Future<void> deleteField(int fieldId) async {
    final hasHistory = await hasFieldBookings(fieldId);
    if (hasHistory) {
      throw StateError(
        'Lapangan tidak dapat dihapus karena masih memiliki riwayat booking.',
      );
    }
    final db = await database;
    await db.delete(
      _fieldsTable,
      where: 'id = ?',
      whereArgs: [fieldId],
    );
  }

  Future<List<BookingModel>> getBookings() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT b.*, f.name AS field_name
      FROM $_bookingsTable b
      LEFT JOIN $_fieldsTable f ON f.id = b.field_id
      ORDER BY b.booking_date DESC, b.start_hour ASC, b.id DESC
    ''');
    return maps.map(BookingModel.fromMap).toList();
  }

  Future<BookingModel> insertBooking(BookingModel booking) async {
    final db = await database;
    final id = await db.insert(_bookingsTable, booking.toMap());
    return booking.copyWith(id: id);
  }

  Future<void> updateBooking(BookingModel booking) async {
    if (booking.id == null) {
      throw ArgumentError('ID booking tidak boleh kosong saat update.');
    }
    final db = await database;
    await db.update(
      _bookingsTable,
      booking.toMap(),
      where: 'id = ?',
      whereArgs: [booking.id],
    );
  }

  Future<void> updatePaidAmount(int bookingId, int paidAmount) async {
    final db = await database;
    await db.update(
      _bookingsTable,
      {'paid_amount': paidAmount},
      where: 'id = ?',
      whereArgs: [bookingId],
    );
  }

  Future<void> cancelBooking(int bookingId) async {
    final db = await database;
    await db.update(
      _bookingsTable,
      {'status': BookingStatus.cancelled.value},
      where: 'id = ?',
      whereArgs: [bookingId],
    );
  }

  Future<void> deleteBooking(int bookingId) async {
    final db = await database;
    await db.delete(
      _bookingsTable,
      where: 'id = ?',
      whereArgs: [bookingId],
    );
  }
}
