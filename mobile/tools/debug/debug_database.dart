import 'package:flutter/material.dart';
import 'lib/utils/database_helper.dart';
import 'lib/models/booth.dart';
import 'lib/models/item.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Database Debug', home: DatabaseDebugScreen());
  }
}

class DatabaseDebugScreen extends StatefulWidget {
  @override
  _DatabaseDebugScreenState createState() => _DatabaseDebugScreenState();
}

class _DatabaseDebugScreenState extends State<DatabaseDebugScreen> {
  String _status = 'Ready';
  List<String> _logs = [];

  void _addLog(String message) {
    setState(() {
      _logs.add('${DateTime.now().toString().substring(11, 19)}: $message');
    });
    print(message);
  }

  Future<void> _recreateDatabase() async {
    _addLog('🗄️ Recreating database...');
    try {
      await DatabaseHelper.instance.recreateDatabase();
      _addLog('✅ Database recreated successfully');
      _status = 'Database recreated';
    } catch (e) {
      _addLog('❌ Error recreating database: $e');
      _status = 'Error: $e';
    }
  }

  Future<void> _testBoothCreation() async {
    _addLog('🏢 Testing booth creation...');
    try {
      final booth = Booth(
        title: 'Test Booth',
        notes: 'Test notes',
        address: '123 Test St',
        city: 'Test City',
        state: 'Test State',
        postalCode: '12345',
        country: 'Test Country',
        boothNumber: 'A-123',
        hall: 'Hall 1',
        eventName: 'Test Event',
        eventDate: DateTime.now(),
        website: 'https://test.com',
        phone: '123-456-7890',
        imagePath: '/test/path/image.jpg',
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
      );

      final localId = await DatabaseHelper.instance.insertBooth(booth);
      _addLog('✅ Booth created with localId: $localId');
      _status = 'Booth created successfully';
    } catch (e) {
      _addLog('❌ Error creating booth: $e');
      _status = 'Error: $e';
    }
  }

  Future<void> _testItemCreation() async {
    _addLog('📦 Testing item creation...');
    try {
      // First create a booth to get a boothLocalId
      final booth = Booth(
        title: 'Test Booth for Item',
        notes: 'Test notes',
        address: '123 Test St',
        city: 'Test City',
        state: 'Test State',
        postalCode: '12345',
        country: 'Test Country',
        boothNumber: 'A-123',
        hall: 'Hall 1',
        eventName: 'Test Event',
        eventDate: DateTime.now(),
        website: 'https://test.com',
        phone: '123-456-7890',
        imagePath: '/test/path/image.jpg',
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
      );

      final boothLocalId = await DatabaseHelper.instance.insertBooth(booth);
      _addLog('✅ Booth created with localId: $boothLocalId');

      // Now create an item
      final item = Item(
        boothLocalId: boothLocalId,
        title: 'Test Item',
        description: 'Test item description',
        notes: 'Test item notes',
        unitPrice: 10.50,
        length: 10.0,
        width: 5.0,
        height: 3.0,
        volume: 150.0,
        packageVolume: 200.0,
        piecesPerBox: 10,
        weight: 2.5,
        minOrderQuantity: 1,
        imagePath: '/test/path/item.jpg',
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
      );

      final itemLocalId = await DatabaseHelper.instance.insertItem(item);
      _addLog('✅ Item created with localId: $itemLocalId');
      _status = 'Item created successfully';
    } catch (e) {
      _addLog('❌ Error creating item: $e');
      _status = 'Error: $e';
    }
  }

  Future<void> _checkDatabaseSchema() async {
    _addLog('🔍 Checking database schema...');
    try {
      final db = await DatabaseHelper.instance.database;

      // Check booths table
      final boothColumns = await db.rawQuery("PRAGMA table_info(booths)");
      _addLog('📋 Booths table columns:');
      for (var column in boothColumns) {
        _addLog('  - ${column['name']} (${column['type']})');
      }

      // Check items table
      final itemColumns = await db.rawQuery("PRAGMA table_info(items)");
      _addLog('📋 Items table columns:');
      for (var column in itemColumns) {
        _addLog('  - ${column['name']} (${column['type']})');
      }

      _status = 'Schema checked';
    } catch (e) {
      _addLog('❌ Error checking schema: $e');
      _status = 'Error: $e';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Database Debug'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Status: $_status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _recreateDatabase,
              child: Text('Recreate Database'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: _checkDatabaseSchema,
              child: Text('Check Database Schema'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testBoothCreation,
              child: Text('Test Booth Creation'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testItemCreation,
              child: Text('Test Item Creation'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            ),
            SizedBox(height: 20),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      child: Text(
                        _logs[index],
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
