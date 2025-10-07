import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  bool _isInitializing = false;

  // In-memory storage for web platform
  static List<Map<String, dynamic>> _webUsers = [];
  static List<Map<String, dynamic>> _webTouristPlaces = [];
  static List<Map<String, dynamic>> _webTickets = [];
  static bool _webDataInitialized = false;

  // Public method to initialize web data
  void initializeWebData() {
    if (kIsWeb && !_webDataInitialized) {
      print('Manually initializing web data...');
      _initializeWebData();
      _webDataInitialized = true;
      print('Web data initialized. Places count: ${_webTouristPlaces.length}');
    } else if (kIsWeb) {
      print(
        'Web data already initialized. Places count: ${_webTouristPlaces.length}',
      );
    }
  }

  // Debug method to check web data
  void debugWebData() {
    print('=== WEB DATA DEBUG ===');
    print('kIsWeb: $kIsWeb');
    print('_webDataInitialized: $_webDataInitialized');
    print('_webTouristPlaces length: ${_webTouristPlaces.length}');
    if (_webTouristPlaces.isNotEmpty) {
      print('Sample place: ${_webTouristPlaces.first}');
    }
    print('=====================');
  }

  Future<Database> get database async {
    if (kIsWeb) {
      // For web, initialize sample data if not done
      if (!_webDataInitialized) {
        _initializeWebData();
        _webDataInitialized = true;
      }
      throw UnsupportedError('Using web storage instead of SQLite');
    }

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

  void _initializeWebData() {
    print('Initializing web storage with sample data...');

    _webTouristPlaces = [
      {
        'id': 1,
        'name': 'Somnath Temple',
        'location': 'Veraval, Gir Somnath',
        'description':
            'One of the twelve Jyotirlinga shrines of Shiva. Located in Prabhas Patan near Veraval.',
        'price': 50.0,
        'rating': 4.8,
        'image_url': 'https://example.com/somnath.jpg',
        'category': 'religious',
      },
      {
        'id': 2,
        'name': 'Gir National Park',
        'location': 'Junagadh',
        'description':
            'Home to the Asiatic lions and various wildlife species.',
        'price': 200.0,
        'rating': 4.7,
        'image_url': 'https://example.com/gir.jpg',
        'category': 'wildlife',
      },
      {
        'id': 3,
        'name': 'Rann of Kutch',
        'location': 'Kutch',
        'description':
            'White salt desert, famous for its beauty and cultural festivals.',
        'price': 150.0,
        'rating': 4.9,
        'image_url': 'https://example.com/rann.jpg',
        'category': 'natural',
      },
      {
        'id': 4,
        'name': 'Sabarmati Ashram',
        'location': 'Ahmedabad',
        'description': 'Historic place where Mahatma Gandhi lived and worked.',
        'price': 25.0,
        'rating': 4.6,
        'image_url': 'https://example.com/ashram.jpg',
        'category': 'historical',
      },
      {
        'id': 5,
        'name': 'Dwarkadhish Temple',
        'location': 'Dwarka',
        'description': 'Ancient temple dedicated to Lord Krishna.',
        'price': 75.0,
        'rating': 4.8,
        'image_url': 'https://example.com/dwarka.jpg',
        'category': 'religious',
      },
      {
        'id': 6,
        'name': 'Statue of Unity',
        'location': 'Kevadia',
        'description':
            'World\'s tallest statue dedicated to Sardar Vallabhbhai Patel.',
        'price': 300.0,
        'rating': 4.5,
        'image_url': 'https://example.com/statue.jpg',
        'category': 'monument',
      },
    ];

    print('Web storage initialized with ${_webTouristPlaces.length} places');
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
      if (kIsWeb) {
        if (!_webDataInitialized) {
          _initializeWebData();
          _webDataInitialized = true;
        }
        print('Web storage connection test successful');
        return true;
      }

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
      if (kIsWeb) {
        user['id'] = _webUsers.length + 1;
        user['created_at'] = DateTime.now().toIso8601String();
        _webUsers.add(Map<String, dynamic>.from(user));
        print('User inserted with ID: ${user['id']} (Web storage)');
        return user['id'] as int;
      }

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
      if (kIsWeb) {
        final user = _webUsers
            .where((u) => u['email'] == email && u['password'] == password)
            .firstOrNull;
        print('Web: Found user: ${user != null}');
        return user;
      }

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
      if (kIsWeb) {
        final exists = _webUsers.any((u) => u['email'] == email);
        print('Web: User exists check for $email: $exists');
        return exists;
      }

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
      if (kIsWeb) {
        final user = _webUsers.where((u) => u['id'] == userId).firstOrNull;
        return user;
      }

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
      if (kIsWeb) {
        // Ensure web data is initialized
        if (!_webDataInitialized) {
          print('Web data not initialized, initializing now...');
          _initializeWebData();
          _webDataInitialized = true;
        }
        print(
          'Retrieved ${_webTouristPlaces.length} tourist places (Web storage)',
        );
        print(
          'First place: ${_webTouristPlaces.isNotEmpty ? _webTouristPlaces.first['name'] : 'None'}',
        );
        return _webTouristPlaces;
      }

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
      if (kIsWeb) {
        final results = _webTouristPlaces
            .where(
              (place) =>
                  place['name'].toString().toLowerCase().contains(
                    query.toLowerCase(),
                  ) ||
                  place['location'].toString().toLowerCase().contains(
                    query.toLowerCase(),
                  ) ||
                  place['description'].toString().toLowerCase().contains(
                    query.toLowerCase(),
                  ),
            )
            .toList();
        return results;
      }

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
      if (kIsWeb) {
        final place = _webTouristPlaces.where((p) => p['id'] == id).firstOrNull;
        return place;
      }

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
      if (kIsWeb) {
        ticket['id'] = _webTickets.length + 1;
        ticket['booking_date'] = DateTime.now().toIso8601String();
        ticket['ticket_number'] = await generateTicketNumber();
        _webTickets.add(Map<String, dynamic>.from(ticket));
        print('Ticket inserted with ID: ${ticket['id']} (Web storage)');
        return ticket['id'] as int;
      }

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
      if (kIsWeb) {
        final userTickets = _webTickets
            .where((t) => t['user_id'] == userId)
            .toList();
        // Add place information
        for (var ticket in userTickets) {
          final place = _webTouristPlaces
              .where((p) => p['id'] == ticket['place_id'])
              .firstOrNull;
          if (place != null) {
            ticket['place_name'] = place['name'];
            ticket['place_location'] = place['location'];
          }
        }
        return userTickets;
      }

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
      if (kIsWeb) {
        final userTickets = _webTickets
            .where((t) => t['user_id'] == userId)
            .toList();
        final totalSpent = userTickets.fold<double>(
          0.0,
          (sum, ticket) => sum + (ticket['total_amount'] as double),
        );
        final placesVisited = userTickets
            .map((t) => t['place_id'])
            .toSet()
            .length;

        return {
          'totalTickets': userTickets.length,
          'totalSpent': totalSpent,
          'placesVisited': placesVisited,
        };
      }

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
    if (kIsWeb) {
      // No need to close web storage
      return;
    }

    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
