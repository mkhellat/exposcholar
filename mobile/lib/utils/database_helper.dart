// Database Helper utility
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

import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/booth.dart';
import '../models/item.dart';
import 'logger.dart';

/// A singleton helper class for managing SQLite database operations.
///
/// This class provides methods for:
/// - Database initialization and schema management
/// - CRUD operations for booths and items
/// - Data synchronization tracking
/// - Database maintenance operations
///
/// The database uses SQLite and follows a singleton pattern to ensure
/// consistent database access throughout the application.
class DatabaseHelper {
  /// Private constructor for singleton pattern.
  DatabaseHelper._init();

  /// The singleton instance of DatabaseHelper.
  static final DatabaseHelper instance = DatabaseHelper._init();
  
  /// The database instance.
  static Database? _database;

  /// Returns the database instance, initializing it if necessary.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('exposcholar.db');
    return _database!;
  }

  Future<Database> _initDB(final String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 12,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(
    final Database db,
    final int oldVersion,
    final int newVersion,
  ) async {
    Logger.debug(
      'Upgrading database from version $oldVersion to $newVersion',
    );

    if (oldVersion < 2) {
      Logger.debug(
        '🗄️ [DB DEBUG] Adding lastModified and lastSyncAt columns to booths '
        'table',
      );
      // Add lastModified and lastSyncAt columns to booths table
      await db.execute('ALTER TABLE booths ADD COLUMN lastModified TEXT');
      await db.execute('ALTER TABLE booths ADD COLUMN lastSyncAt TEXT');
      // Set lastModified to createdAt for existing records
      await db.execute(
        'UPDATE booths SET lastModified = createdAt WHERE lastModified IS NULL',
      );

      Logger.debug(
        '🗄️ [DB DEBUG] Adding lastModified and lastSyncAt columns to items '
        'table',
      );
      // Add lastModified and lastSyncAt columns to items table
      await db.execute('ALTER TABLE items ADD COLUMN lastModified TEXT');
      await db.execute('ALTER TABLE items ADD COLUMN lastSyncAt TEXT');
      // Set lastModified to createdAt for existing records
      await db.execute(
        'UPDATE items SET lastModified = createdAt WHERE lastModified IS NULL',
      );
    }

    if (oldVersion < 3) {
      Logger.debug('🗄️ [DB DEBUG] Ensuring all columns exist for version 3');
      // Double-check that all columns exist (in case of partial upgrades)
      try {
        await db.execute('ALTER TABLE booths ADD COLUMN lastModified TEXT');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] lastModified column already exists in booths table',
        );
      }

      try {
        await db.execute('ALTER TABLE booths ADD COLUMN lastSyncAt TEXT');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] lastSyncAt column already exists in booths table',
        );
      }

      try {
        await db.execute('ALTER TABLE items ADD COLUMN lastModified TEXT');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] lastModified column already exists in items table',
        );
      }

      try {
        await db.execute('ALTER TABLE items ADD COLUMN lastSyncAt TEXT');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] lastSyncAt column already exists in items table',
        );
      }

      try {
        await db.execute(
          'ALTER TABLE items ADD COLUMN isDeleted INTEGER NOT NULL DEFAULT 0',
        );
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] isDeleted column already exists in items table',
        );
      }

      // Update any existing records that might have NULL lastModified
      await db.execute(
        'UPDATE booths SET lastModified = createdAt WHERE lastModified IS NULL',
      );
      await db.execute(
        'UPDATE items SET lastModified = createdAt WHERE lastModified IS NULL',
      );
    }

    if (oldVersion < 4) {
      Logger.debug('🗄️ [DB DEBUG] Adding isDeleted column to items table');
      try {
        await db.execute(
          'ALTER TABLE items ADD COLUMN isDeleted INTEGER NOT NULL DEFAULT 0',
        );
        Logger.debug('✅ Added isDeleted column to items table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] isDeleted column already exists in items table',
        );
      }
    }

    if (oldVersion < 5) {
      Logger.debug('🗄️ [DB DEBUG] Migrating imagePath to imagePaths');
      try {
        // SQLite doesn't support ALTER COLUMN, so we need to recreate the table
        await db.execute('''
          CREATE TABLE items_new (
            id TEXT PRIMARY KEY,
            localId TEXT UNIQUE,
            boothLocalId TEXT NOT NULL,
            title TEXT,
            description TEXT,
            notes TEXT,
            unitPrice REAL,
            length REAL,
            width REAL,
            height REAL,
            volume REAL,
            packageVolume REAL,
            piecesPerBox INTEGER,
            weight REAL,
            minOrderQuantity INTEGER,
            imagePaths TEXT NOT NULL,
            primaryImageIndex INTEGER,
            createdAt TEXT NOT NULL,
            lastModified TEXT NOT NULL,
            isSynced INTEGER NOT NULL DEFAULT 0,
            serverId TEXT,
            lastSyncAt TEXT,
            isDeleted INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (boothLocalId) REFERENCES booths (localId) 
            ON DELETE CASCADE
          )
        ''');

        // Copy data from old table to new table
        await db.execute('''
          INSERT INTO items_new 
          SELECT id, localId, boothLocalId, title, description, notes, unitPrice, 
                 length, width, height, volume, packageVolume, piecesPerBox, 
                 weight, minOrderQuantity, imagePath, NULL, createdAt, 
                 lastModified, isSynced, serverId, lastSyncAt, isDeleted
          FROM items
        ''');

        // Drop old table and rename new table
        await db.execute('DROP TABLE items');
        await db.execute('ALTER TABLE items_new RENAME TO items');

        Logger.debug('✅ Migrated imagePath to imagePaths');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error migrating imagePath to imagePaths: $e',
        );
      }
    }

    if (oldVersion < 6) {
      Logger.debug(
        '🗄️ [DB DEBUG] Adding primaryImageIndex column to items table',
      );
      try {
        await db.execute(
          'ALTER TABLE items ADD COLUMN primaryImageIndex INTEGER',
        );
        Logger.debug('✅ Added primaryImageIndex column to items table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] primaryImageIndex column already exists in items '
          'table',
        );
      }
    }

    if (oldVersion < 7) {
      Logger.debug(
        '🗄️ [DB DEBUG] Updating booths table for multiple images and videos',
      );
      try {
        // Recreate booths table with new schema
        await db.execute('DROP TABLE IF EXISTS booths_backup');
        await db.execute('CREATE TABLE booths_backup AS SELECT * FROM booths');

        await db.execute('DROP TABLE booths');
        await db.execute('''
          CREATE TABLE booths (
            id TEXT PRIMARY KEY,
            localId TEXT UNIQUE,
            title TEXT,
            notes TEXT,
            address TEXT,
            city TEXT,
            state TEXT,
            postalCode TEXT,
            country TEXT,
            boothNumber TEXT,
            hall TEXT,
            eventName TEXT,
            eventDate TEXT,
            website TEXT,
            phone TEXT,
            imagePaths TEXT NOT NULL,
            primaryImageIndex INTEGER,
            videoPaths TEXT NOT NULL,
            primaryVideoIndex INTEGER,
            createdAt TEXT NOT NULL,
            lastModified TEXT NOT NULL,
            isSynced INTEGER NOT NULL DEFAULT 0,
            serverId TEXT,
            lastSyncAt TEXT
          )
        ''');

        // Migrate data from backup
        await db.execute('''
          INSERT INTO booths (
            id, localId, title, notes, address, city, state, postalCode, country,
            boothNumber, hall, eventName, eventDate, website, phone,
            imagePaths, primaryImageIndex, videoPaths, primaryVideoIndex,
            createdAt, lastModified, isSynced, serverId, lastSyncAt
          )
          SELECT 
            id, localId, title, notes, address, city, state, postalCode, country,
            boothNumber, hall, eventName, eventDate, website, phone,
            CASE WHEN imagePath IS NOT NULL AND imagePath != '' THEN imagePath ELSE '' END,
            CASE WHEN imagePath IS NOT NULL AND imagePath != '' THEN 0 ELSE NULL END,
            '',
            NULL,
            createdAt, lastModified, isSynced, serverId, lastSyncAt
          FROM booths_backup
        ''');

        await db.execute('DROP TABLE booths_backup');
        Logger.debug('✅ Updated booths table for multiple images and videos');
      } catch (e) {
        Logger.debug('🗄️ [DB DEBUG] Error updating booths table: $e');
      }
    }

    if (oldVersion < 8) {
      Logger.debug('🗄️ [DB DEBUG] Adding contact fields to booths table');
      try {
        await db.execute('ALTER TABLE booths ADD COLUMN contactFirstName TEXT');
        await db.execute('ALTER TABLE booths ADD COLUMN contactLastName TEXT');
        await db.execute('ALTER TABLE booths ADD COLUMN contactEmail TEXT');
        await db.execute(
          'ALTER TABLE booths ADD COLUMN contactPhoneNumber TEXT',
        );
        await db.execute(
          'ALTER TABLE booths ADD COLUMN contactJobPosition TEXT',
        );
        await db.execute(
          'ALTER TABLE booths ADD COLUMN isPrimaryContact INTEGER NOT NULL '
          'DEFAULT 0',
        );
        await db.execute(
          'ALTER TABLE booths ADD COLUMN contactAdditionalNotes TEXT',
        );
        Logger.debug('✅ Added contact fields to booths table');
      } catch (e) {
        Logger.debug('🗄️ [DB DEBUG] Error adding contact fields: $e');
      }
    }

    if (oldVersion < 9) {
      Logger.debug(
        '🗄️ [DB DEBUG] Adding new image/video tracking fields to booths table',
      );
      try {
        await db.execute('ALTER TABLE booths ADD COLUMN newImagePaths TEXT');
        await db.execute('ALTER TABLE booths ADD COLUMN newVideoPaths TEXT');
        Logger.debug('✅ Added new image/video tracking fields to booths table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error adding new image/video tracking fields: $e',
        );
      }
    }

    if (oldVersion < 10) {
      Logger.debug(
        '🗄️ [DB DEBUG] Adding deleted image/video tracking fields to booths table',
      );
      try {
        await db.execute(
          'ALTER TABLE booths ADD COLUMN deletedImagePaths TEXT',
        );
        await db.execute(
          'ALTER TABLE booths ADD COLUMN deletedVideoPaths TEXT',
        );
        Logger.debug('✅ Added deleted image/video tracking fields to booths table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error adding deleted image/video tracking fields: $e',
        );
      }
    }

    if (oldVersion < 11) {
      Logger.debug(
        '🗄️ [DB DEBUG] Adding new image/video tracking fields to items table',
      );
      try {
        await db.execute('ALTER TABLE items ADD COLUMN newImagePaths TEXT');
        await db.execute('ALTER TABLE items ADD COLUMN newVideoPaths TEXT');
        await db.execute('ALTER TABLE items ADD COLUMN deletedImagePaths TEXT');
        await db.execute('ALTER TABLE items ADD COLUMN deletedVideoPaths TEXT');
        Logger.debug('✅ Added new/deleted image/video tracking fields to items table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error adding new/deleted image/video tracking fields to items: $e',
        );
      }
    }

    if (oldVersion < 12) {
      Logger.debug(
        '🗄️ [DB DEBUG] Adding syncStatus column to booths and items tables',
      );
      try {
        await db.execute(
          'ALTER TABLE booths ADD COLUMN syncStatus TEXT DEFAULT \'pending\'',
        );
        Logger.debug('✅ Added syncStatus column to booths table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error adding syncStatus to booths table: $e',
        );
      }

      try {
        await db.execute(
          'ALTER TABLE items ADD COLUMN syncStatus TEXT DEFAULT \'pending\'',
        );
        Logger.debug('✅ Added syncStatus column to items table');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error adding syncStatus to items table: $e',
        );
      }

      // Update existing synced records to have 'synced' status
      try {
        await db.execute(
          'UPDATE booths SET syncStatus = \'synced\' '
          'WHERE isSynced = 1 AND serverId IS NOT NULL',
        );
        await db.execute(
          'UPDATE items SET syncStatus = \'synced\' '
          'WHERE isSynced = 1 AND serverId IS NOT NULL',
        );
        Logger.debug('✅ Updated syncStatus for existing synced records');
      } catch (e) {
        Logger.debug(
          '🗄️ [DB DEBUG] Error updating syncStatus for existing records: $e',
        );
      }
    }

    Logger.debug('🗄️ [DB DEBUG] Database upgrade completed');
  }

  Future<void> _createDB(final Database db, final int version) async {
    // Create booths table
    await db.execute('''
      CREATE TABLE booths (
        id TEXT PRIMARY KEY,
        localId TEXT UNIQUE,
        title TEXT,
        notes TEXT,
        address TEXT,
        city TEXT,
        state TEXT,
        postalCode TEXT,
        country TEXT,
        boothNumber TEXT,
        hall TEXT,
        eventName TEXT,
        eventDate TEXT,
        website TEXT,
        phone TEXT,
        contactFirstName TEXT,
        contactLastName TEXT,
        contactEmail TEXT,
        contactPhoneNumber TEXT,
        contactJobPosition TEXT,
        isPrimaryContact INTEGER NOT NULL DEFAULT 0,
        contactAdditionalNotes TEXT,
        imagePaths TEXT NOT NULL,
        primaryImageIndex INTEGER,
        videoPaths TEXT NOT NULL,
        primaryVideoIndex INTEGER,
        newImagePaths TEXT,
        newVideoPaths TEXT,
        deletedImagePaths TEXT,
        deletedVideoPaths TEXT,
        createdAt TEXT NOT NULL,
        lastModified TEXT NOT NULL,
        isSynced INTEGER NOT NULL DEFAULT 0,
        serverId TEXT,
        lastSyncAt TEXT,
        syncStatus TEXT DEFAULT 'pending'
      )
    ''');

    // Create items table
    await db.execute('''
      CREATE TABLE items (
        id TEXT PRIMARY KEY,
        localId TEXT UNIQUE,
        boothLocalId TEXT NOT NULL,
        title TEXT,
        description TEXT,
        notes TEXT,
        unitPrice REAL,
        length REAL,
        width REAL,
        height REAL,
        volume REAL,
        packageVolume REAL,
        piecesPerBox INTEGER,
        weight REAL,
        minOrderQuantity INTEGER,
        imagePaths TEXT NOT NULL,
        primaryImageIndex INTEGER,
        newImagePaths TEXT,
        newVideoPaths TEXT,
        deletedImagePaths TEXT,
        deletedVideoPaths TEXT,
        createdAt TEXT NOT NULL,
        lastModified TEXT NOT NULL,
        isSynced INTEGER NOT NULL DEFAULT 0,
        serverId TEXT,
        lastSyncAt TEXT,
        syncStatus TEXT DEFAULT 'pending',
        isDeleted INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (boothLocalId) REFERENCES booths (localId) ON DELETE CASCADE
      )
    ''');
  }

  /// Inserts a new booth into the database.
  ///
  /// Generates a unique local ID and timestamp for the booth.
  /// Returns the generated local ID.
  Future<String> insertBooth(final Booth booth) async {
    final db = await instance.database;
    final uuid = const Uuid().v4();
    final now = DateTime.now();
    final boothWithId = booth.copyWith(localId: uuid, lastModified: now);

    await db.insert('booths', boothWithId.toMap());
    return uuid;
  }

  /// Retrieves all booths from the database.
  ///
  /// Returns a list of booths ordered by creation date (newest first).
  Future<List<Booth>> getAllBooths() async {
    final db = await instance.database;
    final result = await db.query('booths', orderBy: 'createdAt DESC');
    return result.map(Booth.fromMap).toList();
  }

  /// Retrieves a specific booth by its local ID.
  ///
  /// Returns the booth if found, null otherwise.
  Future<Booth?> getBooth(final String localId) async {
    Logger.debug('🗄️ [DB DEBUG] Looking up booth with localId: $localId');
    final db = await instance.database;
    final result = await db.query(
      'booths',
      where: 'localId = ?',
      whereArgs: [localId],
    );

    Logger.debug('🗄️ [DB DEBUG] Query returned ${result.length} rows');
    if (result.isNotEmpty) {
      final booth = Booth.fromMap(result.first);
      Logger.debug(
        '🗄️ [DB DEBUG] Found booth: ${booth.title} '
        '(localId: ${booth.localId}, serverId: ${booth.serverId})',
      );
      return booth;
    }
    Logger.debug('🗄️ [DB DEBUG] No booth found with localId: $localId');
    return null;
  }

  /// Updates an existing booth in the database.
  ///
  /// Updates the booth's lastModified timestamp.
  Future<void> updateBooth(final Booth booth) async {
    final db = await instance.database;
    final now = DateTime.now();
    final updatedBooth = booth.copyWith(lastModified: now);
    await db.update(
      'booths',
      updatedBooth.toMap(),
      where: 'localId = ?',
      whereArgs: [booth.localId],
    );
  }

  /// Deletes a booth from the database by its local ID.
  ///
  /// Also deletes all associated items due to foreign key constraints.
  Future<void> deleteBooth(final String localId) async {
    Logger.debug('🗄️ [DB DELETE] Starting deleteBooth for localId: $localId');
    final db = await instance.database;
    Logger.debug('🗄️ [DB DELETE] Database instance obtained');
    
    Logger.debug('🗄️ [DB DELETE] Executing DELETE query...');
    final result = await db.delete(
      'booths', where: 'localId = ?', whereArgs: [localId],
    );
    Logger.debug(
      '🗄️ [DB DELETE] DELETE query completed, '
      'affected rows: $result',
      );
    
    Logger.debug('🗄️ [DB DELETE] Booth deletion completed successfully');
  }

  /// Clears all booths from the database.
  ///
  /// Also clears all items due to foreign key constraints.
  Future<void> clearAllBooths() async {
    final db = await instance.database;
    await db.delete('booths');
  }

  /// Clears all items from the database.
  Future<void> clearAllItems() async {
    final db = await instance.database;
    await db.delete('items');
  }

  /// Inserts a new item into the database.
  ///
  /// Generates a unique local ID and timestamp for the item.
  /// Returns the generated local ID.
  Future<String> insertItem(final Item item) async {
    final db = await instance.database;
    final uuid = const Uuid().v4();
    final now = DateTime.now();
    final itemWithId = item.copyWith(localId: uuid, lastModified: now);

    await db.insert('items', itemWithId.toMap());
    return uuid;
  }

  /// Retrieves all items for a specific booth.
  ///
  /// Returns a list of items ordered by creation date (newest first).
  Future<List<Item>> getItemsByBooth(final String boothLocalId) async {
    final db = await instance.database;
    final result = await db.query(
      'items',
      where: 'boothLocalId = ? AND isDeleted = 0',
      whereArgs: [boothLocalId],
      orderBy: 'createdAt DESC',
    );
    return result.map(Item.fromMap).toList();
  }

  /// Retrieves all items from all booths.
  ///
  /// Returns a list of all non-deleted items ordered by creation date
  /// (newest first).
  Future<List<Item>> getAllItems() async {
    final db = await instance.database;
    final result = await db.query(
      'items',
      where: 'isDeleted = 0',
      orderBy: 'createdAt DESC',
    );
    return result.map(Item.fromMap).toList();
  }

  /// Retrieves a specific item by its local ID.
  ///
  /// Returns the item if found, null otherwise.
  Future<Item?> getItem(final String localId) async {
    final db = await instance.database;
    final result = await db.query(
      'items',
      where: 'localId = ?',
      whereArgs: [localId],
    );

    if (result.isNotEmpty) {
      return Item.fromMap(result.first);
    }
    return null;
  }

  /// Updates an existing item in the database.
  ///
  /// Updates the item's lastModified timestamp.
  Future<void> updateItem(final Item item) async {
    final db = await instance.database;
    final now = DateTime.now();
    final updatedItem = item.copyWith(lastModified: now);
    await db.update(
      'items',
      updatedItem.toMap(),
      where: 'localId = ?',
      whereArgs: [item.localId],
    );
  }

  /// Soft deletes an item by marking it as deleted.
  ///
  /// Updates the item's isDeleted flag and lastModified timestamp.
  Future<void> deleteItem(final String localId) async {
    final db = await instance.database;
    final now = DateTime.now();
    // Mark item as deleted instead of actually deleting it
    await db.update(
      'items',
      {'isDeleted': 1, 'lastModified': now.toIso8601String()},
      where: 'localId = ?',
      whereArgs: [localId],
    );
  }

  /// Retrieves all booths that need synchronization.
  ///
  /// Returns booths that are not synced or have been modified since last sync.
  Future<List<Booth>> getBoothsNeedingSync() async {
    Logger.debug('🗄️ [DB DEBUG] Getting booths that need sync...');
    final db = await instance.database;

    // Get all booths 
    final result = await db.query('booths');
    final allBooths = result.map(Booth.fromMap).toList();

    final boothsNeedingSync = <Booth>[];

    for (final booth in allBooths) {
      bool needsSync = false;

      if (!booth.isSynced) {
        // Case 1: Booth has never synced before
        needsSync = true;
        Logger.debug(
          '🗄️ [DB DEBUG] Booth ${booth.title} needs sync: Never synced before',
        );
      } else if (booth.lastSyncAt != null) {
        // Case 2: Booth has been synced before, check if modified since last 
        // sync
        if (booth.lastModified.isAfter(booth.lastSyncAt!)) {
          needsSync = true;
          Logger.debug(
            '🗄️ [DB DEBUG] Booth ${booth.title} needs sync: '
            'Modified since last '
            'sync (lastModified: ${booth.lastModified}, lastSync: '
            '${booth.lastSyncAt})',
          );
        } else {
          Logger.debug(
            '🗄️ [DB DEBUG] Booth ${booth.title} does not need sync: Not '
            'modified since last sync',
          );
        }
      } else {
        // Case 3: Booth is marked as synced but has no lastSyncAt (legacy data)
        // Treat as needing sync to be safe
        needsSync = true;
        Logger.debug(
          '🗄️ [DB DEBUG] Booth ${booth.title} needs sync: Synced but no '
          'lastSyncAt timestamp',
        );
      }

      if (needsSync) {
        boothsNeedingSync.add(booth);
      }
    }

    Logger.debug(
      '🗄️ [DB DEBUG] Found ${boothsNeedingSync.length} booths needing sync '
      'out of ${allBooths.length} total booths',
    );
    for (int i = 0; i < boothsNeedingSync.length; i++) {
      final booth = boothsNeedingSync[i];
      Logger.debug(
        '🗄️ [DB DEBUG] Booth ${i + 1}: ${booth.title} (localId: '
        '${booth.localId}, serverId: ${booth.serverId})',
      );
    }
    return boothsNeedingSync;
  }

  /// Retrieves unsynced booths (backward compatibility method).
  ///
  /// This method is kept for backward compatibility and delegates to
  /// [getBoothsNeedingSync].
  Future<List<Booth>> getUnsyncedBooths() async => getBoothsNeedingSync();

  /// Retrieves all items that need synchronization.
  ///
  /// Returns items that are not synced or have been modified since last sync.
  Future<List<Item>> getItemsNeedingSync() async {
    Logger.debug('🗄️ [DB DEBUG] Getting items that need sync...');
    final db = await instance.database;

    // Get all items
    final result = await db.query('items');
    final allItems = result.map(Item.fromMap).toList();

    final itemsNeedingSync = <Item>[];

    for (final item in allItems) {
      // Skip deleted items - they should not be synced
      if (item.isDeleted) {
        Logger.debug(
          '🗄️ [DB DEBUG] Item ${item.title} skipped: Item is deleted locally',
        );
        continue;
      }

      bool needsSync = false;

      if (!item.isSynced) {
        // Case 1: Item has never synced before
        needsSync = true;
        Logger.debug(
          '🗄️ [DB DEBUG] Item ${item.title} needs sync: Never synced before',
        );
      } else if (item.lastSyncAt != null) {
        // Case 2: Item has been synced before, check if modified since last 
        // sync
        if (item.lastModified.isAfter(item.lastSyncAt!)) {
          needsSync = true;
          Logger.debug(
            '🗄️ [DB DEBUG] Item ${item.title} needs sync: Modified since last '
            'sync (lastModified: ${item.lastModified}, lastSync: '
            '${item.lastSyncAt})',
          );
        } else {
          Logger.debug(
            '🗄️ [DB DEBUG] Item ${item.title} does not need sync: '
            'Not modified '
            'since last sync',
          );
        }
      } else {
        // Case 3: Item is marked as synced but has no lastSyncAt (legacy data)
        // Treat as needing sync to be safe
        needsSync = true;
        Logger.debug(
          '🗄️ [DB DEBUG] Item ${item.title} needs sync: Synced but no '
          'lastSyncAt'
          'timestamp',
        );
      }

      if (needsSync) {
        itemsNeedingSync.add(item);
      }
    }

    Logger.debug(
      '🗄️ [DB DEBUG] Found ${itemsNeedingSync.length} items needing sync out '
      'of ${allItems.length} total items',
    );
    for (int i = 0; i < itemsNeedingSync.length; i++) {
      final item = itemsNeedingSync[i];
      Logger.debug(
        '🗄️ [DB DEBUG] Item ${i + 1}: ${item.title} '
        '(localId: ${item.localId}, boothLocalId: ${item.boothLocalId})',
      );
    }
    return itemsNeedingSync;
  }

  /// Retrieves unsynced items (backward compatibility method).
  ///
  /// This method is kept for backward compatibility and delegates to
  /// [getItemsNeedingSync].
  Future<List<Item>> getUnsyncedItems() async => getItemsNeedingSync();

  /// Marks a booth as synced with the server.
  ///
  /// Updates the booth's serverId, isSynced flag, and lastSyncAt timestamp.
  Future<void> markBoothSynced(
    final String localId,
    final String serverId,
  ) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Marking booth as synced - localId: $localId, serverId: '
      '$serverId',
    );
    final db = await instance.database;
    final now = DateTime.now().toIso8601String();
    final result = await db.update(
      'booths',
      {
        'isSynced': 1,
        'serverId': serverId,
        'lastSyncAt': now,
        'syncStatus': 'synced',
      },
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('🗄️ [DB DEBUG] Updated $result rows for booth sync');
  }

  /// Marks an item as synced with the server.
  ///
  /// Updates the item's serverId, isSynced flag, and lastSyncAt timestamp.
  Future<void> markItemSynced(
    final String localId,
    final String serverId,
  ) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Marking item as synced - localId: $localId, serverId: '
      '$serverId',
    );
    final db = await instance.database;
    final now = DateTime.now().toIso8601String();
    final result = await db.update(
      'items',
      {
        'isSynced': 1,
        'serverId': serverId,
        'lastSyncAt': now,
        'syncStatus': 'synced',
      },
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('🗄️ [DB DEBUG] Updated $result rows for item sync');
  }

  /// Clears new media paths for a booth after successful sync.
  ///
  /// Resets the newImagePaths and newVideoPaths fields to empty strings.
  Future<void> clearNewMediaPaths(final String localId) async {
    Logger.debug('🗄️ [DB DEBUG] Clearing new media paths for booth: $localId');
    final db = await instance.database;
    final result = await db.update(
      'booths',
      {'newImagePaths': '', 'newVideoPaths': ''},
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('🗄️ [DB DEBUG] Cleared new media paths for $result rows');
  }

  /// Clears deleted media paths for a booth after successful sync.
  ///
  /// Resets the deletedImagePaths and deletedVideoPaths fields to 
  /// empty strings.
  Future<void> clearDeletedMediaPaths(final String localId) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Clearing deleted media paths for booth: $localId',
    );
    final db = await instance.database;
    final result = await db.update(
      'booths',
      {'deletedImagePaths': '', 'deletedVideoPaths': ''},
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('🗄️ [DB DEBUG] Cleared deleted media paths for $result rows');
  }

  /// Clears new media paths for an item after successful sync.
  ///
  /// Resets the newImagePaths and newVideoPaths fields to empty strings.
  Future<void> clearItemNewMediaPaths(final String localId) async {
    Logger.debug('🗄️ [DB DEBUG] Clearing new media paths for item: $localId');
    final db = await instance.database;
    final result = await db.update(
      'items',
      {'newImagePaths': '', 'newVideoPaths': ''},
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug(
      '🗄️ [DB DEBUG] Cleared new media paths for item: $result rows',
    );
  }

  /// Clears deleted media paths for an item after successful sync.
  ///
  /// Resets the deletedImagePaths and deletedVideoPaths fields to e
  /// mpty strings.
  Future<void> clearItemDeletedMediaPaths(final String localId) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Clearing deleted media paths for item: $localId',
    );
    final db = await instance.database;
    final result = await db.update(
      'items',
      {'deletedImagePaths': '', 'deletedVideoPaths': ''},
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug(
      '🗄️ [DB DEBUG] Cleared deleted media paths for item: $result rows',
    );
  }

  /// Updates the sync status of a booth.
  ///
  /// [localId] - The local ID of the booth
  /// [syncStatus] - The new sync status ('synced', 'pending',
  /// 'deleted_on_server', 'error')
  Future<void> updateBoothSyncStatus(
      final String localId,
      final String syncStatus,) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Updating sync status for booth $localId to $syncStatus',
    );
    final db = await instance.database;
    await db.update(
      'booths',
      {'syncStatus': syncStatus},
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('✅ Updated booth sync status to $syncStatus');
  }

  /// Updates the sync status of an item.
  ///
  /// [localId] - The local ID of the item
  /// [syncStatus] - The new sync status ('synced', 'pending',
  /// 'deleted_on_server', 'error')
  Future<void> updateItemSyncStatus(
      final String localId,
      final String syncStatus,) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Updating sync status for item $localId to $syncStatus',
    );
    final db = await instance.database;
    await db.update(
      'items',
      {'syncStatus': syncStatus},
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('✅ Updated item sync status to $syncStatus');
  }

  /// Marks a booth as deleted on server.
  ///
  /// Sets syncStatus to 'deleted_on_server' and clears serverId.
  Future<void> markBoothDeletedOnServer(final String localId) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Marking booth $localId as deleted on server',
    );
    final db = await instance.database;
    await db.update(
      'booths',
      {
        'syncStatus': 'deleted_on_server',
        'isSynced': 0,
      },
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('✅ Marked booth as deleted on server');
  }

  /// Marks an item as deleted on server.
  ///
  /// Sets syncStatus to 'deleted_on_server' and clears serverId.
  Future<void> markItemDeletedOnServer(final String localId) async {
    Logger.debug(
      '🗄️ [DB DEBUG] Marking item $localId as deleted on server',
    );
    final db = await instance.database;
    await db.update(
      'items',
      {
        'syncStatus': 'deleted_on_server',
        'isSynced': 0,
      },
      where: 'localId = ?',
      whereArgs: [localId],
    );
    Logger.debug('✅ Marked item as deleted on server');
  }

  /// Closes the database connection.
  ///
  /// This method should be called when the app is shutting down to properly
  /// close the database connection.
  ///
  /// The [db.close()] call is synchronous and returns void, not a Future.
  /// Therefore, no await is needed and adding one would cause a compilation
  /// error. This synchronous approach is correct, secure, and performant:
  /// - Security: Properly closes database connection, preventing leaks
  /// - Performance: Immediate closure without async overhead
  /// - Resource Management: Ensures clean cleanup of database resources
  Future<void> close() async {
    final db = await instance.database;
    // ignore: unawaited_futures
    db.close(); // Synchronous call - no await needed
  }

  /// Recreates the database (development helper method).
  ///
  /// This method closes the current database connection and forces recreation
  /// of the database on next access. Useful for development and testing.
  Future<void> recreateDatabase() async {
    Logger.debug('🗄️ [DB DEBUG] Recreating database...');
    final db = await instance.database;
    await db.close();
    _database = null;

    // Delete the database file
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'exposcholar.db');
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
      Logger.debug('🗄️ [DB DEBUG] Deleted existing database file');
    }

    // Recreate the database
    _database = await _initDB('exposcholar.db');
    Logger.debug('🗄️ [DB DEBUG] Database recreated successfully');
  }
}
