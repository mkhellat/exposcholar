// Country component
//    Copyright (C) 2025 ExpoScholar contributors
//
//    This program is free software; you can redistribute it and/or
//    modify it under the terms of the GNU General Public License as
//    published by the Free Software Foundation; either version 3, or
//    (at your option) any later version.
//
//    This program is distributed in the hope that it will be useful,
//    but WITHOUT ANY WARRANTY; without even the implied warranty of
//    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
//    General Public License for more details.
//
//    You should have received a copy of the GNU General Public License
//    along with this program; if not, write to the Free Software
//    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//    02111-1307, USA.
//
//    See also https://www.gnu.org/licenses/gpl.html
//
//    IMPORTANT: This software includes additional non-commercial use
//    restrictions. See the LICENSE file for complete terms.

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
