import 'package:booking_futsal/models/field_model.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/services/database_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final databaseServiceProvider = Provider<DatabaseService>(
  (ref) => DatabaseService.instance,
);

final fieldsProvider =
    AsyncNotifierProvider<FieldsNotifier, List<FieldModel>>(FieldsNotifier.new);

class FieldsNotifier extends AsyncNotifier<List<FieldModel>> {
  DatabaseService get _db => ref.read(databaseServiceProvider);

  @override
  Future<List<FieldModel>> build() => _db.getFields();

  Future<void> addField({
    required String name,
    required String grassType,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lapangan wajib diisi.');
    }
    if (!fieldGrassTypes.contains(grassType)) {
      throw ArgumentError('Jenis rumput tidak valid.');
    }

    await _db.insertField(
      FieldModel(name: trimmedName, grassType: grassType),
    );
    state = AsyncData(await _db.getFields());
  }

  Future<void> updateField(FieldModel field) async {
    final trimmedName = field.name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lapangan wajib diisi.');
    }
    if (!fieldGrassTypes.contains(field.grassType)) {
      throw ArgumentError('Jenis rumput tidak valid.');
    }

    await _db.updateField(field.copyWith(name: trimmedName));
    state = AsyncData(await _db.getFields());
    ref.invalidate(bookingsProvider);
  }

  Future<void> deleteField(int fieldId) async {
    await _db.deleteField(fieldId);
    state = AsyncData(await _db.getFields());
  }
}
