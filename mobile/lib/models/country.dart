/// Model class representing a country.
class Country {

  /// Creates a new Country instance.
  const Country({
    required this.id,
    required this.name,
    this.code,
  });

  /// Creates a Country instance from a Map (typically from API).
  factory Country.fromJson(final Map<String, dynamic> json) => Country(
        id: json['id'] as int,
        name: json['name'] as String,
        code: json['code'] as String?,
      );
  /// Server-side unique identifier.
  final int id;
  
  /// Country name.
  final String name;
  
  /// Country code (ISO).
  final String? code;

  /// Converts the country to JSON for API communication.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'code': code,
      };

  @override
  String toString() => name;

  @override
  bool operator ==(final Object other) =>
      identical(this, other) ||
      other is Country && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
