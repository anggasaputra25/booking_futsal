/// Pilihan jenis rumput lapangan yang diizinkan sesuai spesifikasi.
const List<String> fieldGrassTypes = ['Sintetis', 'Vinyl', 'Matras'];

class FieldModel {
  const FieldModel({
    this.id,
    required this.name,
    required this.grassType,
  });

  final int? id;
  final String name;
  final String grassType;

  factory FieldModel.fromMap(Map<String, dynamic> map) {
    return FieldModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      grassType: map['grass_type'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'grass_type': grassType,
    };
  }

  FieldModel copyWith({
    int? id,
    String? name,
    String? grassType,
  }) {
    return FieldModel(
      id: id ?? this.id,
      name: name ?? this.name,
      grassType: grassType ?? this.grassType,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FieldModel &&
        other.id == id &&
        other.name == name &&
        other.grassType == grassType;
  }

  @override
  int get hashCode => Object.hash(id, name, grassType);
}
