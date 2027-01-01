/// One of the farmer's plots.
class Field {
  final String id, name;

  /// The day the seed was sown, or null if not given.
  final DateTime? sown;

  const Field({required this.id, required this.name, this.sown});

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (sown case final day?)
          'sown': day.toIso8601String().substring(0, 10),
      };

  factory Field.fromJson(Map<String, dynamic> json) => Field(
        id: json['id'] as String,
        name: json['name'] as String,
        sown: DateTime.tryParse(json['sown'] as String? ?? ''),
      );
}
