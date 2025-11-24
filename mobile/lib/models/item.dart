// Item component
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

/// Model class representing an item in an exhibition booth.
class Item {
  /// Server-side unique identifier.
  final String? id;
  
  /// Local database unique identifier.
  final String? localId;
  
  /// Local ID of the booth this item belongs to.
  final String boothLocalId;
  
  /// Title of the item.
  final String? title;
  
  /// Description of the item.
  final String? description;
  
  /// Additional notes about the item.
  final String? notes;
  /// Unit price of the item.
  final double? unitPrice;
  
  /// Length of the item.
  final double? length;
  
  /// Width of the item.
  final double? width;
  
  /// Height of the item.
  final double? height;
  
  /// Volume of the item.
  final double? volume;
  
  /// Package volume of the item.
  final double? packageVolume;
  
  /// Number of pieces per box.
  final int? piecesPerBox;
  
  /// Weight of the item.
  final double? weight;
  
  /// Minimum order quantity.
  final int? minOrderQuantity;
  
  /// List of image file paths for the item.
  final List<String> imagePaths;
  
  /// Index of the primary image in the imagePaths list.
  final int? primaryImageIndex;

  // New fields for tracking new images/videos
  /// Images added during editing that need to be synced.
  final List<String> newImagePaths;
  
  /// Videos added during editing that need to be synced.
  final List<String> newVideoPaths;

  // New fields for tracking deleted images/videos
  /// Images deleted during editing that need to be synced.
  final List<String> deletedImagePaths;
  
  /// Videos deleted during editing that need to be synced.
  final List<String> deletedVideoPaths;

  /// Timestamp when the item was created.
  final DateTime createdAt;
  
  /// Timestamp when the item was last modified.
  final DateTime lastModified;
  
  /// Whether the item has been synced with the server.
  final bool isSynced;
  
  /// Server-side ID after sync.
  final String? serverId;
  
  /// Timestamp of the last sync operation.
  final DateTime? lastSyncAt;

  /// Sync status of the item.
  /// Possible values:
  /// - 'synced': Successfully synced with server
  /// - 'pending': Changes pending sync (default)
  /// - 'deleted_on_server': Item was deleted from backend
  /// - 'error': Sync failed with error
  final String syncStatus;
  /// Whether the item has been marked as deleted.
  final bool isDeleted;

  /// Creates a new Item instance.
  // ignore: sort_constructors_first
  Item({
    this.id,
    this.localId,
    required this.boothLocalId,
    this.title,
    this.description,
    this.notes,
    this.unitPrice,
    this.length,
    this.width,
    this.height,
    this.volume,
    this.packageVolume,
    this.piecesPerBox,
    this.weight,
    this.minOrderQuantity,
    required this.imagePaths,
    this.primaryImageIndex,

    // New fields for tracking new images/videos
    this.newImagePaths = const [],
    this.newVideoPaths = const [],

    // New fields for tracking deleted images/videos
    this.deletedImagePaths = const [],
    this.deletedVideoPaths = const [],

    required this.createdAt,
    required this.lastModified,
    this.isSynced = false,
    this.serverId,
    this.lastSyncAt,
    this.syncStatus = 'pending',
    this.isDeleted = false,
  });

  /// Creates an Item instance from a Map (typically from database).
  // ignore: sort_constructors_first
  factory Item.fromMap(final Map<String, dynamic> map) => Item(
      id: map['id'],
      localId: map['localId'],
      boothLocalId: map['boothLocalId'],
      title: map['title'],
      description: map['description'],
      notes: map['notes'],
      unitPrice: (map['unitPrice'] as num?)?.toDouble(),
      length: (map['length'] as num?)?.toDouble(),
      width: (map['width'] as num?)?.toDouble(),
      height: (map['height'] as num?)?.toDouble(),
      volume: (map['volume'] as num?)?.toDouble(),
      packageVolume: (map['packageVolume'] as num?)?.toDouble(),
      piecesPerBox: map['piecesPerBox'] as int?,
      weight: (map['weight'] as num?)?.toDouble(),
      minOrderQuantity: map['minOrderQuantity'] as int?,
      imagePaths:
          map['imagePaths'] != null && map['imagePaths'].toString().isNotEmpty
          ? map['imagePaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      primaryImageIndex: map['primaryImageIndex'],

      // New fields for tracking new images/videos
      newImagePaths:
          map['newImagePaths'] != null &&
              map['newImagePaths'].toString().isNotEmpty
          ? map['newImagePaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      newVideoPaths:
          map['newVideoPaths'] != null &&
              map['newVideoPaths'].toString().isNotEmpty
          ? map['newVideoPaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],

      // New fields for tracking deleted images/videos
      deletedImagePaths:
          map['deletedImagePaths'] != null &&
              map['deletedImagePaths'].toString().isNotEmpty
          ? map['deletedImagePaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      deletedVideoPaths:
          map['deletedVideoPaths'] != null &&
              map['deletedVideoPaths'].toString().isNotEmpty
          ? map['deletedVideoPaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],

      createdAt: DateTime.parse(map['createdAt']),
      lastModified: map['lastModified'] != null
          ? DateTime.parse(map['lastModified'])
          : DateTime.parse(
              map['createdAt'],
            ), // Fallback to createdAt if lastModified is null
      isSynced: map['isSynced'] == 1,
      serverId: map['serverId'],
      lastSyncAt: map['lastSyncAt'] != null
          ? DateTime.parse(map['lastSyncAt'])
          : null,
      syncStatus: map['syncStatus'] ?? 'pending',
      isDeleted: map['isDeleted'] == 1,
    );

  /// Creates a copy of this item with the given fields replaced with new
    /// values.
  Item copyWith({
    final String? id,
    final String? localId,
    final String? boothLocalId,
    final String? title,
    final String? description,
    final String? notes,
    final double? unitPrice,
    final double? length,
    final double? width,
    final double? height,
    final double? volume,
    final double? packageVolume,
    final int? piecesPerBox,
    final double? weight,
    final int? minOrderQuantity,
    final List<String>? imagePaths,
    final int? primaryImageIndex,

    // New fields for tracking new images/videos
    final List<String>? newImagePaths,
    final List<String>? newVideoPaths,

    // New fields for tracking deleted images/videos
    final List<String>? deletedImagePaths,
    final List<String>? deletedVideoPaths,

    final DateTime? createdAt,
    final DateTime? lastModified,
    final bool? isSynced,
    final String? serverId,
    final DateTime? lastSyncAt,
    final String? syncStatus,
    final bool? isDeleted,
  }) => Item(
      id: id ?? this.id,
      localId: localId ?? this.localId,
      boothLocalId: boothLocalId ?? this.boothLocalId,
      title: title ?? this.title,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      unitPrice: unitPrice ?? this.unitPrice,
      length: length ?? this.length,
      width: width ?? this.width,
      height: height ?? this.height,
      volume: volume ?? this.volume,
      packageVolume: packageVolume ?? this.packageVolume,
      piecesPerBox: piecesPerBox ?? this.piecesPerBox,
      weight: weight ?? this.weight,
      minOrderQuantity: minOrderQuantity ?? this.minOrderQuantity,
      imagePaths: imagePaths ?? this.imagePaths,
      primaryImageIndex: primaryImageIndex ?? this.primaryImageIndex,

      // New fields for tracking new images/videos
      newImagePaths: newImagePaths ?? this.newImagePaths,
      newVideoPaths: newVideoPaths ?? this.newVideoPaths,

      // New fields for tracking deleted images/videos
      deletedImagePaths: deletedImagePaths ?? this.deletedImagePaths,
      deletedVideoPaths: deletedVideoPaths ?? this.deletedVideoPaths,

      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      isSynced: isSynced ?? this.isSynced,
      serverId: serverId ?? this.serverId,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );

  /// Converts the item to a Map for database storage.
  Map<String, dynamic> toMap() => {
      'id': id,
      'localId': localId,
      'boothLocalId': boothLocalId,
      'title': title,
      'description': description,
      'notes': notes,
      'unitPrice': unitPrice,
      'length': length,
      'width': width,
      'height': height,
      'volume': volume,
      'packageVolume': packageVolume,
      'piecesPerBox': piecesPerBox,
      'weight': weight,
      'minOrderQuantity': minOrderQuantity,
      'imagePaths': imagePaths.join(','),
      'primaryImageIndex': primaryImageIndex,

      // New fields for tracking new images/videos
      'newImagePaths': newImagePaths.join(','),
      'newVideoPaths': newVideoPaths.join(','),

      // New fields for tracking deleted images/videos
      'deletedImagePaths': deletedImagePaths.join(','),
      'deletedVideoPaths': deletedVideoPaths.join(','),

      'createdAt': createdAt.toIso8601String(),
      'lastModified': lastModified.toIso8601String(),
      'isSynced': isSynced ? 1 : 0,
      'serverId': serverId,
      'lastSyncAt': lastSyncAt?.toIso8601String(),
      'syncStatus': syncStatus,
      'isDeleted': isDeleted ? 1 : 0,
    };

  /// Get the primary image path for backward compatibility
  String get primaryImagePath {
    if (imagePaths.isEmpty) return '';
    
    // If primaryImageIndex is set and valid, use that image
    if (primaryImageIndex != null &&
        primaryImageIndex! >= 0 &&
        primaryImageIndex! < imagePaths.length) {
      return imagePaths[primaryImageIndex!];
    }

    // Otherwise, return the first image
    return imagePaths.first;
  }

  /// Converts the item to JSON for API communication.
  Map<String, dynamic> toJson() => {
      'title': title,
      'description': description,
      'notes': notes,
      'unit_price': unitPrice,
      'length': length,
      'width': width,
      'height': height,
      'volume': volume,
      'package_volume': packageVolume,
      'pieces_per_box': piecesPerBox,
      'weight': weight,
      'min_order_quantity': minOrderQuantity,
    };
}
