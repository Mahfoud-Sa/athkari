import 'dart:convert';
import 'dart:io';
import 'package:athkari/app/features/categories/data/datasources/local/category_dao.dart';
import 'package:athkari/app/features/daily_wered/data/datasources/local/dhkar_dao.dart';
import 'package:athkari/app/features/esnaad/data/datasources/esnad_dto.dart';
import 'package:athkari/app/features/hadeethenc/data/datasources/hadeethenc_dao.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDataBaseServices {
  static final AppDataBaseServices _instance = AppDataBaseServices._internal();
  Database? _database;

  AppDataBaseServices._internal();

  factory AppDataBaseServices() {
    return _instance;
  }

  Future<Database?> get db async {
    if (_database == null) {
      _database = await _initializeDb();
      if (!Platform.environment.containsKey('FLUTTER_TEST')) {
        await seedDatabaseIfEmpty();
      }
    }
    return _database;
  }

  /// Seeds the database from bundled JSON assets if Categories is empty.
  Future<void> seedDatabaseIfEmpty() async {
    final database = _database;
    if (database == null || !database.isOpen) return;

    final result =
        await database.rawQuery('SELECT COUNT(*) AS cnt FROM Categories');
    final count = (result.first['cnt'] as int?) ?? 0;
    if (count == 0) {
      await seedDatabaseFromJson();
    }
  }

  DhkarDao get adhkaiDao {
    if (_database == null) {
      throw Exception(
          "Database not initialized yet. Please wait until it's initialized.");
    }
    return DhkarDao(_database!);
  }

  CategoryDao get categoryDao {
    if (_database == null) {
      throw Exception(
          "Database not initialized yet. Please wait until it's initialized.");
    }
    return CategoryDao(_database!);
  }

  HadeethEncDao get hadeethEncDao {
    if (_database == null) {
      throw Exception("Database not initialized yet. Please wait until it's initialized.");
    }
    return HadeethEncDao(_database!);
  }

  EsnadDao get esnadDao {
    if (_database == null) {
      throw Exception(
          "Database not initialized yet. Please wait until it's initialized.");
    }
    return EsnadDao(_database!);
  }

  Future<Database> _initializeDb() async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();

      databaseFactory = databaseFactoryFfi;
    }
    String path;

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      // Use an in-memory database for tests
      path = ':memory:';
    } else {
      // Use the real database path
      String databasePath = await getDatabasesPath();
      path = join(databasePath, 'database.db');
    }

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createHadeethEncTables(db);
    }
  }

  Future<void> _createHadeethEncTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS HadeethLanguages (
        code TEXT PRIMARY KEY,
        native TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS HadeethCategories (
        id TEXT,
        language TEXT,
        title TEXT,
        hadeeths_count INTEGER,
        parent_id TEXT,
        PRIMARY KEY (id, language)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS HadeethItems (
        id TEXT,
        language TEXT,
        title TEXT,
        hadeeth TEXT,
        hadeeth_ar TEXT,
        attribution TEXT,
        grade TEXT,
        explanation TEXT,
        hints_json TEXT,
        words_meanings_json TEXT,
        reference TEXT,
        categories_json TEXT,
        translations_json TEXT,
        is_full INTEGER DEFAULT 0,
        updated_at INTEGER,
        PRIMARY KEY (id, language)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS HadeethCategoryItems (
        category_id TEXT,
        language TEXT,
        hadeeth_id TEXT,
        page INTEGER,
        PRIMARY KEY (category_id, language, hadeeth_id)
      )
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
    print("Creating tables...");
    await db.execute('''
      CREATE TABLE Adhkars (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        dhaker TEXT ,
        repetitions INTEGER,
        is_compeleted INTEGER,
        in_daily_wered INTEGER,
        category_id,
        esnads_id,
        FOREIGN KEY (category_id) REFERENCES Categories(id) ON DELETE CASCADE,
        FOREIGN KEY (esnads_id) REFERENCES Esnads(id) ON DELETE CASCADE

      )
    ''');
    await db.execute('''
      CREATE TABLE Categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT 
      )
    ''');
    await db.execute('''
      CREATE TABLE Esnads (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT 
      )
    ''');
    await _createHadeethEncTables(db);
    print("Tables created successfully.");
  }

  Future<void> clearAllTablesFromInternet() async {
    if (_database == null || !_database!.isOpen) {
      throw Exception("Database is not initialized");
    }
    print("seeding tables .");
    const esnadsUrl =
        'https://raw.githubusercontent.com/Mahfoud-Sa/athkari/main/assets/jsons/esnads.json';
    const categoriesUrl =
        'https://raw.githubusercontent.com/Mahfoud-Sa/athkari/main/assets/jsons/categories.json';
    const adhkarsUrl =
        'https://raw.githubusercontent.com/Mahfoud-Sa/athkari/main/assets/jsons/adhkars.json';

    // Fetch all remote data before clearing local tables so a network error
    // never leaves the database empty.
    final esnads = await _loadJsonListFromUrl(esnadsUrl);
    final categoryList = await _loadJsonListFromUrl(categoriesUrl);
    final adhkarsList = await _loadJsonListFromUrl(adhkarsUrl);

    await _database!.transaction((txn) async {
      await txn.delete('Adhkars');
      await txn.delete('Categories');
      await txn.delete('Esnads');
      await txn.rawDelete('DELETE FROM sqlite_sequence');

      for (final esnad in esnads) {
        await txn.insert(
          'Esnads',
          {'name': esnad['name'].toString()},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final category in categoryList) {
        await txn.insert(
          'Categories',
          {'name': category['name']},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final adhkar in adhkarsList) {
        await txn.insert(
          'Adhkars',
          _mapAdhkarToDbRow(adhkar),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> clearAllTablesFromJson() async {
    if (_database == null || !_database!.isOpen) {
      throw Exception("Database is not initialized");
    }
    print("seeding tables .");
    // Perform in a transaction for atomicity
    await _database!.transaction((txn) async {
      // Clear all tables

      await txn.delete('Adhkars');
      await txn.delete('Categories');
      await txn.delete('Esnads');

      // Reset auto-increment counters for all tables
      await txn.rawDelete('DELETE FROM sqlite_sequence');
    });

    // Reseed the database
    await seedDatabaseFromJson();
  }

  Future<void> _seedAdhkarsFromInternet() async {
    try {
      const String jsonUrl =
          'https://raw.githubusercontent.com/Mahfoud-Sa/athkari/main/assets/jsons/adhkars.json';

      final adhkarsList = await _loadJsonListFromUrl(jsonUrl);

      // Get database instance
      final db = await AppDataBaseServices().db;
      if (db == null) throw Exception('Database not initialized');

      // Use transaction for better performance and atomicity
      await db.transaction((txn) async {
        for (final adhkar in adhkarsList) {
          await txn.insert(
            'Adhkars',
            _mapAdhkarToDbRow(adhkar),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });

      print('Successfully seeded ${adhkarsList.length} adhkars');
    } catch (e) {
      throw Exception('Failed to seed adhkars: $e');
    }
  }

  Map<String, dynamic> _mapAdhkarToDbRow(dynamic adhkar) {
    final inDailyWered = adhkar['in_daily_wered'] == true;

    return {
      'dhaker': adhkar['dhaker'] as String,
      'repetitions': adhkar['repetitions'] as int,
      'category_id': adhkar['category_id'] as int,
      'is_compeleted': 0,
      'in_daily_wered': inDailyWered ? 1 : 0,
      'esnads_id': adhkar['esnads_id'] as int,
    };
  }

  Future<void> seedDatabaseFromJson() async {
    try {
      // Load and parse categories
      await _seedEsnadsFromJson();
      await _seedCategoriesFromJson();
      await _seedAdhkarsFromJson();

      //
    } catch (e) {
      throw Exception('Failed to seed database: $e');
    }
  }

  Future<void> seedDatabaseInternet() async {
    try {
      // Load and parse categories
      await _seedEsnadsFromInternet();
      await _seedCategoriesFromInternet();
      await _seedAdhkarsFromInternet();

      // await _seedDailyWered();
    } catch (e) {
      throw Exception('Failed to seed database: $e');
    }
  }

  Future<void> _seedCategoriesFromInternet() async {
    const String jsonUrl =
        'https://raw.githubusercontent.com/Mahfoud-Sa/athkari/main/assets/jsons/categories.json';

    final categoryList = await _loadJsonListFromUrl(jsonUrl);

    final db = await AppDataBaseServices().db;
    if (db == null) throw Exception('Database not initialized');

    await db.transaction((txn) async {
      for (final category in categoryList) {
        await txn.insert(
          'Categories',
          {'name': category['name']},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> _seedEsnadsFromInternet() async {
    const String jsonUrl =
        'https://raw.githubusercontent.com/Mahfoud-Sa/athkari/main/assets/jsons/esnads.json';

    final esnads = await _loadJsonListFromUrl(jsonUrl);

    final db = await this.db;
    if (db == null) throw Exception('Database not initialized');

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final esnad in esnads) {
        batch.insert(
          'Esnads',
          {'name': esnad['name'].toString()},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit();
    });
  }

  Future<void> _seedEsnadsFromJson() async {
    final jsonString = await rootBundle.loadString('assets/jsons/esnads.json');

    final esnads = jsonDecode(jsonString) as List;

    final db = await this.db;
    if (db == null) throw Exception('Database not initialized');

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final esnad in esnads) {
        batch.insert(
          'Esnads',
          {'name': esnad['name'].toString()},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit();
    });
  }

  Future<void> _seedCategoriesFromJson() async {
    final jsonString =
        await rootBundle.loadString('assets/jsons/categories.json');
    final categoryList = jsonDecode(jsonString) as List<dynamic>;

    // final jsonString = await file.readAsString();
    // final categoryList = jsonDecode(jsonString) as List;

    final db = await AppDataBaseServices().db;
    if (db == null) throw Exception('Database not initialized');

    await db.transaction((txn) async {
      for (final category in categoryList) {
        await txn.insert(
          'Categories',
          {'name': category['name']},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> _seedAdhkarsFromJson() async {
    try {
      // Load and parse JSON
      final jsonString =
          await rootBundle.loadString('assets/jsons/adhkars.json');
      final adhkarsList = jsonDecode(jsonString) as List<dynamic>;

      // Get database instance
      final db = await AppDataBaseServices().db;
      if (db == null) throw Exception('Database not initialized');

      // Use transaction for better performance and atomicity
      await db.transaction((txn) async {
        for (final adhkar in adhkarsList) {
          await txn.insert(
            'Adhkars',
            _mapAdhkarToDbRow(adhkar),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });

      print('Successfully seeded ${adhkarsList.length} adhkars');
    } catch (e) {
      throw Exception('Failed to seed adhkars: $e');
    }
  }

  Future<List<dynamic>> _loadJsonListFromUrl(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
          'Failed to load JSON from $url: HTTP ${response.statusCode}');
    }

    return jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
  }
}
