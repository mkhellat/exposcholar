// Booth component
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

/// Model class representing an exhibition booth.
class Booth {
  /// Server-side unique identifier.
  final String? id;
  
  /// Local database unique identifier.
  final String? localId;
  
  /// Title of the booth.
  final String? title;
  
  /// Additional notes about the booth.
  final String? notes;
  
  /// Street address of the booth.
  final String? address;
  
  /// City where the booth is located.
  final String? city;
  /// State or province where the booth is located.
  final String? state;
  
  /// Postal or ZIP code.
  final String? postalCode;
  
  /// Country where the booth is located.
  final String? country;
  
  /// Booth number or identifier.
  final String? boothNumber;
  
  /// Hall or section where the booth is located.
  final String? hall;
  /// Name of the event or exhibition.
  final String? eventName;
  
  /// Date of the event or exhibition.
  final DateTime? eventDate;
  
  /// Website URL for the booth.
  final String? website;
  
  /// Phone number for contact.
  final String? phone;

  // Contact Information fields (matching Django Add New Contact page)
  /// First name of the contact person.
  final String? contactFirstName;
  
  /// Last name of the contact person.
  final String? contactLastName;
  
  /// Email address of the contact person.
  final String? contactEmail;
  
  /// Phone number of the contact person.
  final String? contactPhoneNumber;
  
  /// Job position of the contact person.
  final String? contactJobPosition;
  
  /// Whether this is the primary contact for the booth.
  final bool isPrimaryContact;
  
  /// Additional notes about the contact person.
  final String? contactAdditionalNotes;

  /// List of image file paths for the booth.
  final List<String> imagePaths;
  
  /// Index of the primary image in the imagePaths list.
  final int? primaryImageIndex;
  
  /// List of video file paths for the booth.
  final List<String> videoPaths;
  
  /// Index of the primary video in the videoPaths list.
  final int? primaryVideoIndex;

  // Fields to track new images/videos for sync purposes
  /// Images added during editing that need to be synced.
  final List<String> newImagePaths;
  
  /// Videos added during editing that need to be synced.
  final List<String> newVideoPaths;

  // Fields to track deleted images/videos for sync purposes
  /// Images deleted during editing that need to be synced.
  final List<String> deletedImagePaths;
  
  /// Videos deleted during editing that need to be synced.
  final List<String> deletedVideoPaths;
  
  /// Timestamp when the booth was created.
  final DateTime createdAt;
  
  /// Timestamp when the booth was last modified.
  final DateTime lastModified;
  
  /// Whether the booth has been synced with the server.
  final bool isSynced;
  
  /// Server-side ID after sync.
  final String? serverId;
  
  /// Timestamp of the last sync operation.
  final DateTime? lastSyncAt;

  /// Sync status of the booth.
  /// Possible values:
  /// - 'synced': Successfully synced with server
  /// - 'pending': Changes pending sync (default)
  /// - 'deleted_on_server': Booth was deleted from backend
  /// - 'error': Sync failed with error
  final String syncStatus;

  /// Creates a new Booth instance.
  // ignore: sort_constructors_first
  Booth({
    this.id,
    this.localId,
    this.title,
    this.notes,
    this.address,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.boothNumber,
    this.hall,
    this.eventName,
    this.eventDate,
    this.website,
    this.phone,

    // Contact Information
    this.contactFirstName,
    this.contactLastName,
    this.contactEmail,
    this.contactPhoneNumber,
    this.contactJobPosition,
    this.isPrimaryContact = false,
    this.contactAdditionalNotes,

    required this.imagePaths, // Changed from single imagePath
    this.primaryImageIndex, // Added
    required this.videoPaths, // Added
    this.primaryVideoIndex, // Added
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
  });

  /// Creates a Booth instance from a Map (typically from database).
  // ignore: sort_constructors_first
  factory Booth.fromMap(final Map<String, dynamic> map) => Booth(
      id: map['id'],
      localId: map['localId'],
      title: map['title'],
      notes: map['notes'],
      address: map['address'],
      city: map['city'],
      state: map['state'],
      postalCode: map['postalCode'],
      country: map['country'],
      boothNumber: map['boothNumber'],
      hall: map['hall'],
      eventName: map['eventName'],
      eventDate: map['eventDate'] != null
          ? DateTime.parse(map['eventDate'])
          : null,
      website: map['website'],
      phone: map['phone'],
      contactFirstName: map['contactFirstName'],
      contactLastName: map['contactLastName'],
      contactEmail: map['contactEmail'],
      contactPhoneNumber: map['contactPhoneNumber'],
      contactJobPosition: map['contactJobPosition'],
      isPrimaryContact: map['isPrimaryContact'] == 1,
      contactAdditionalNotes: map['contactAdditionalNotes'],
      imagePaths: map['imagePaths'] != null &&
              map['imagePaths'].toString().isNotEmpty
          ? map['imagePaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      primaryImageIndex: map['primaryImageIndex'],
      videoPaths: map['videoPaths'] != null &&
              map['videoPaths'].toString().isNotEmpty
          ? map['videoPaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      primaryVideoIndex: map['primaryVideoIndex'],
      newImagePaths: map['newImagePaths'] != null &&
              map['newImagePaths'].toString().isNotEmpty
          ? map['newImagePaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      newVideoPaths: map['newVideoPaths'] != null &&
              map['newVideoPaths'].toString().isNotEmpty
          ? map['newVideoPaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      deletedImagePaths: map['deletedImagePaths'] != null &&
              map['deletedImagePaths'].toString().isNotEmpty
          ? map['deletedImagePaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      deletedVideoPaths: map['deletedVideoPaths'] != null &&
              map['deletedVideoPaths'].toString().isNotEmpty
          ? map['deletedVideoPaths']
                .toString()
                .split(',')
                .where((final String path) => path.trim().isNotEmpty)
                .toList()
          : [],
      createdAt: DateTime.parse(map['createdAt']),
      lastModified: DateTime.parse(map['lastModified']),
      isSynced: map['isSynced'] == 1,
      serverId: map['serverId'],
      lastSyncAt: map['lastSyncAt'] != null
          ? DateTime.parse(map['lastSyncAt'])
          : null,
      syncStatus: map['syncStatus'] ?? 'pending',
    );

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

  /// Get the primary video path
  String get primaryVideoPath {
    if (videoPaths.isEmpty) return '';

    // If primaryVideoIndex is set and valid, use that video
    if (primaryVideoIndex != null &&
        primaryVideoIndex! >= 0 &&
        primaryVideoIndex! < videoPaths.length) {
      return videoPaths[primaryVideoIndex!];
    }

    // Otherwise, return the first video
    return videoPaths.first;
  }

  /// Creates a copy of this booth with the given fields replaced with new
  /// values.
  Booth copyWith({
    final String? id,
    final String? localId,
    final String? title,
    final String? notes,
    final String? address,
    final String? city,
    final String? state,
    final String? postalCode,
    final String? country,
    final String? boothNumber,
    final String? hall,
    final String? eventName,
    final DateTime? eventDate,
    final String? website,
    final String? phone,

    // Contact Information
    final String? contactFirstName,
    final String? contactLastName,
    final String? contactEmail,
    final String? contactPhoneNumber,
    final String? contactJobPosition,
    final bool? isPrimaryContact,
    final String? contactAdditionalNotes,

    final List<String>? imagePaths, // Changed from single imagePath
    final int? primaryImageIndex, // Added
    final List<String>? videoPaths, // Added
    final int? primaryVideoIndex, // Added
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
  }) => Booth(
      id: id ?? this.id,
      localId: localId ?? this.localId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      boothNumber: boothNumber ?? this.boothNumber,
      hall: hall ?? this.hall,
      eventName: eventName ?? this.eventName,
      eventDate: eventDate ?? this.eventDate,
      website: website ?? this.website,
      phone: phone ?? this.phone,

      // Contact Information
      contactFirstName: contactFirstName ?? this.contactFirstName,
      contactLastName: contactLastName ?? this.contactLastName,
      contactEmail: contactEmail ?? this.contactEmail,
      contactPhoneNumber: contactPhoneNumber ?? this.contactPhoneNumber,
      contactJobPosition: contactJobPosition ?? this.contactJobPosition,
      isPrimaryContact: isPrimaryContact ?? this.isPrimaryContact,
      contactAdditionalNotes:
          contactAdditionalNotes ?? this.contactAdditionalNotes,

      imagePaths:
          imagePaths ?? this.imagePaths, // Changed from single imagePath
      primaryImageIndex: primaryImageIndex ?? this.primaryImageIndex, // Added
      videoPaths: videoPaths ?? this.videoPaths, // Added
      primaryVideoIndex: primaryVideoIndex ?? this.primaryVideoIndex, // Added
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
    );

  /// Converts the booth to a Map for database storage.
  Map<String, dynamic> toMap() => {
      'id': id,
      'localId': localId,
      'title': title,
      'notes': notes,
      'address': address,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'country': country,
      'boothNumber': boothNumber,
      'hall': hall,
      'eventName': eventName,
      'eventDate': eventDate?.toIso8601String(),
      'website': website,
      'phone': phone,

      // Contact Information
      'contactFirstName': contactFirstName,
      'contactLastName': contactLastName,
      'contactEmail': contactEmail,
      'contactPhoneNumber': contactPhoneNumber,
      'contactJobPosition': contactJobPosition,
      'isPrimaryContact': isPrimaryContact ? 1 : 0,
      'contactAdditionalNotes': contactAdditionalNotes,

      'imagePaths': imagePaths.join(','), // Storing as comma-separated string
      'primaryImageIndex': primaryImageIndex, // Added
      'videoPaths': videoPaths.join(','), // Added
      'primaryVideoIndex': primaryVideoIndex, // Added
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
    };

  // Helper method to format website URL
  String? _formatWebsiteUrl(final String? website) {
    if (website == null || website.isEmpty) {
      return null;
    }

    // Remove any whitespace
    final trimmedWebsite = website.trim();

    // If it already has a protocol, return as is
    if (trimmedWebsite.startsWith('http://') || 
        trimmedWebsite.startsWith('https://')) {
      return trimmedWebsite;
    }

    // If it looks like a domain (contains a dot and has at least 3 characters), add https://
    if (trimmedWebsite.contains('.') &&
        !trimmedWebsite.contains(' ') &&
        trimmedWebsite.length >= 3) {
      return 'https://$trimmedWebsite';
    }

    // For other cases, return null to avoid invalid URLs
    return null;
  }

  /// Converts the booth to JSON for API communication.
  Map<String, dynamic> toJson() => {
      'title': title,
      'notes': notes,
      'address': address,
      'city': city,
      'state': state,
      'postal_code': postalCode,
      'country': country, // Send country name as string
      'booth_number': boothNumber,
      'hall': hall,
      'event_name': eventName,
      'event_date': eventDate != null
          ? '${eventDate!.year.toString().padLeft(4, '0')}-'
              '${eventDate!.month.toString().padLeft(2, '0')}-'
              '${eventDate!.day.toString().padLeft(2, '0')}'
          : null,
      'website': _formatWebsiteUrl(website),
      'phone': phone,

      // Contact Information (matching Django field names)
      'contact_first_name': contactFirstName,
      'contact_last_name': contactLastName,
      'contact_email': contactEmail,
      'contact_phone_number': contactPhoneNumber,
      'contact_job_position': contactJobPosition,
      'is_primary_contact': isPrimaryContact,
      'contact_additional_notes': contactAdditionalNotes,
    };
}
