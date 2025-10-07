import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  bool _isInitializing = false;

  Future<Database> get database async {
    if (_database != null) return _database!;

    // Prevent concurrent initialization
    if (_isInitializing) {
      // Wait for initialization to complete
      while (_isInitializing) {
        await Future.delayed(Duration(milliseconds: 100));
      }
      if (_database != null) return _database!;
    }

    _isInitializing = true;
    try {
      _database = await _initDatabase();
      return _database!;
    } catch (e) {
      print('Database initialization failed: $e');
      rethrow;
    } finally {
      _isInitializing = false;
    }
  }

  Future<Database> _initDatabase() async {
    try {
      // Get the database path
      String databasesPath = await getDatabasesPath();
      String path = join(databasesPath, 'gujarat_tourism.db');

      print('Initializing database at: $path');

      // Open/create the database
      Database database = await openDatabase(
        path,
        version: 1,
        onCreate: _onCreate,
        onOpen: (db) async {
          // Enable foreign key constraints
          await db.execute('PRAGMA foreign_keys = ON');
          print('Database opened successfully');
        },
      );

      print('Database initialization completed successfully');
      return database;
    } catch (e) {
      print('Error during database initialization: $e');
      rethrow;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    try {
      print('Creating database tables...');

      // Create users table
      await db.execute('''
        CREATE TABLE users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT UNIQUE NOT NULL,
          password TEXT NOT NULL,
          phone TEXT NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');
      print('Users table created');

      // Create tourist_places table
      await db.execute('''
        CREATE TABLE tourist_places(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          location TEXT NOT NULL,
          description TEXT NOT NULL,
          price REAL NOT NULL,
          rating REAL NOT NULL,
          image_url TEXT
        )
      ''');
      print('Tourist places table created');

      // Create tickets table
      await db.execute('''
        CREATE TABLE tickets(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          place_id INTEGER NOT NULL,
          ticket_number TEXT UNIQUE NOT NULL,
          visit_date TEXT NOT NULL,
          quantity INTEGER NOT NULL,
          total_amount REAL NOT NULL,
          booking_date TEXT NOT NULL,
          FOREIGN KEY (user_id) REFERENCES users (id),
          FOREIGN KEY (place_id) REFERENCES tourist_places (id)
        )
      ''');
      print('Tickets table created');

      // Insert sample tourist places
      await _insertSampleData(db);
      print('Sample data inserted');
    } catch (e) {
      print('Error creating tables: $e');
      rethrow;
    }
  }

  Future<void> _insertSampleData(Database db) async {
    try {
      List<Map<String, dynamic>> places = [
        {
          'name': 'Somnath Temple',
          'location': 'Veraval, Gir Somnath',
          'description':
              'One of the twelve Jyotirlinga shrines of Shiva. Located in Prabhas Patan near Veraval.',
          'price': 50.0,
          'rating': 4.8,
          'image_url': 'https://example.com/somnath.jpg',
        },
        {
          'name': 'Gir National Park',
          'location': 'Junagadh',
          'description':
              'Home to the Asiatic lions and various wildlife species.',
          'price': 200.0,
          'rating': 4.7,
          'image_url': 'https://example.com/gir.jpg',
        },
        {
          'name': 'Rann of Kutch',
          'location': 'Kutch',
          'description':
              'White salt desert, famous for its beauty and cultural festivals.',
          'price': 150.0,
          'rating': 4.9,
          'image_url': 'https://example.com/rann.jpg',
        },
        {
          'name': 'Sabarmati Ashram',
          'location': 'Ahmedabad',
          'description':
              'Historic place where Mahatma Gandhi lived and worked.',
          'price': 25.0,
          'rating': 4.6,
          'image_url': 'https://example.com/ashram.jpg',
        },
        {
          'name': 'Dwarkadhish Temple',
          'location': 'Dwarka',
          'description': 'Ancient temple dedicated to Lord Krishna.',
          'price': 75.0,
          'rating': 4.8,
          'image_url': 'https://example.com/dwarka.jpg',
        },
        {
          'name': 'Statue of Unity',
          'location': 'Kevadia',
          'description':
              'World\'s tallest statue dedicated to Sardar Vallabhbhai Patel.',
          'price': 300.0,
          'rating': 4.5,
          'image_url': 'https://example.com/statue.jpg',
        },
      ];

      for (var place in places) {
        await db.insert('tourist_places', place);
      }
      print('${places.length} tourist places inserted');
    } catch (e) {
      print('Error inserting sample data: $e');
    }
  }

  // Test database connection
  Future<bool> testConnection() async {
    try {
      final db = await database;
      await db.rawQuery('SELECT 1');
      print('Database connection test successful');
      return true;
    } catch (e) {
      print('Database connection test failed: $e');
      return false;
    }
  }

  // User operations
  Future<int> insertUser(Map<String, dynamic> user) async {
    try {
      final db = await database;
      user['created_at'] = DateTime.now().toIso8601String();
      int result = await db.insert('users', user);
      print('User inserted with ID: $result');
      return result;
    } catch (e) {
      print('Error inserting user: $e');
      return -1;
    }
  }

  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.query(
        'users',
        where: 'email = ? AND password = ?',
        whereArgs: [email, password],
      );
      return result.isNotEmpty ? result.first : null;
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }

  Future<bool> userExists(String email) async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.query(
        'users',
        where: 'email = ?',
        whereArgs: [email],
      );
      return result.isNotEmpty;
    } catch (e) {
      print('Error checking user existence: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getUserById(int userId) async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [userId],
      );
      return result.isNotEmpty ? result.first : null;
    } catch (e) {
      print('Error getting user by ID: $e');
      return null;
    }
  }

  // Tourist places operations
  Future<List<Map<String, dynamic>>> getAllTouristPlaces() async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.query('tourist_places');
      print('Retrieved ${result.length} tourist places');
      return result;
    } catch (e) {
      print('Error getting tourist places: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchTouristPlaces(String query) async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.query(
        'tourist_places',
        where: 'name LIKE ? OR location LIKE ? OR description LIKE ?',
        whereArgs: ['%$query%', '%$query%', '%$query%'],
      );
      return result;
    } catch (e) {
      print('Error searching tourist places: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getTouristPlaceById(int id) async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.query(
        'tourist_places',
        where: 'id = ?',
        whereArgs: [id],
      );
      return result.isNotEmpty ? result.first : null;
    } catch (e) {
      print('Error getting tourist place by ID: $e');
      return null;
    }
  }

  // Ticket operations
  Future<int> insertTicket(Map<String, dynamic> ticket) async {
    try {
      final db = await database;
      ticket['booking_date'] = DateTime.now().toIso8601String();
      ticket['ticket_number'] = await generateTicketNumber();
      int result = await db.insert('tickets', ticket);
      print('Ticket inserted with ID: $result');
      return result;
    } catch (e) {
      print('Error inserting ticket: $e');
      return -1;
    }
  }

  Future<List<Map<String, dynamic>>> getUserTickets(int userId) async {
    try {
      final db = await database;
      List<Map<String, dynamic>> result = await db.rawQuery(
        '''
        SELECT t.*, tp.name as place_name, tp.location as place_location
        FROM tickets t
        JOIN tourist_places tp ON t.place_id = tp.id
        WHERE t.user_id = ?
        ORDER BY t.booking_date DESC
      ''',
        [userId],
      );
      return result;
    } catch (e) {
      print('Error getting user tickets: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getUserStats(int userId) async {
    try {
      final db = await database;

      // Get total tickets
      List<Map<String, dynamic>> ticketCount = await db.rawQuery(
        'SELECT COUNT(*) as count FROM tickets WHERE user_id = ?',
        [userId],
      );

      // Get total amount spent
      List<Map<String, dynamic>> totalAmount = await db.rawQuery(
        'SELECT SUM(total_amount) as total FROM tickets WHERE user_id = ?',
        [userId],
      );

      // Get places visited
      List<Map<String, dynamic>> placesVisited = await db.rawQuery(
        'SELECT COUNT(DISTINCT place_id) as count FROM tickets WHERE user_id = ?',
        [userId],
      );

      return {
        'totalTickets': ticketCount.first['count'] ?? 0,
        'totalSpent': totalAmount.first['total'] ?? 0.0,
        'placesVisited': placesVisited.first['count'] ?? 0,
      };
    } catch (e) {
      print('Error getting user stats: $e');
      return {'totalTickets': 0, 'totalSpent': 0.0, 'placesVisited': 0};
    }
  }

  Future<String> generateTicketNumber() async {
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch.toString();
    return 'GT${timestamp.substring(timestamp.length - 8)}';
  }

  // Close database
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
