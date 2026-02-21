import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'appcrub.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE contacts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        company TEXT
      )
    ''');
  }

  Future<bool> registerUser(String username, String password) async {
    final db = await database;

    try {
      await db.insert('users', {
        'username': username.trim(),
        'password': password,
      });
      return true;
    } on DatabaseException {
      return false;
    }
  }

  Future<bool> login(String username, String password) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username.trim(), password],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<List<Map<String, dynamic>>> getContacts({String search = ''}) async {
    final db = await database;
    final query = search.trim();

    if (query.isEmpty) {
      return db.query('contacts', orderBy: 'full_name COLLATE NOCASE');
    }

    return db.query(
      'contacts',
      where: 'full_name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'full_name COLLATE NOCASE',
    );
  }

  Future<int> insertContact(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('contacts', data);
  }

  Future<int> updateContact(int id, Map<String, dynamic> data) async {
    final db = await database;
    return db.update(
      'contacts',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteContact(int id) async {
    final db = await database;
    return db.delete(
      'contacts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
