import 'package:coffee3/main.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class CoffeeDatabaseHelper {
  static final CoffeeDatabaseHelper instance = CoffeeDatabaseHelper._init();
  static Database? _database;

  CoffeeDatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('coffee.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // Для переинициализации: раскомментируй, чтобы удалить и создать БД заново
    // await deleteDatabase(path);

    return await openDatabase(path, version: 2, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE drinks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        description TEXT,
        image_url TEXT,
        favorite INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE shops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        address TEXT,
        hours TEXT,
        image_url TEXT
      )
    ''');

    // Начальные данные для напитков
    await db.insert('drinks', {
      'name': 'Латте',
      'description': 'Кофейный напиток, на основе молока, представляющий собой трёхслойную смесь из пены, молока и кофе эспрессо',
      'image_url': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRL_wmE0rMMBQi94i6ej7T8Pqj6gwLKOKNj3g&s',
      'favorite': 0,
    });
    await db.insert('drinks', {
      'name': 'Капучино',
      'description': 'Кофейный напиток итальянской кухни на основе эспрессо с добавлением в него подогретого вспененного молока',
      'image_url': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRlh7u-NiW74OuN3_Aq_TRqRVCmuE4dby-bRw&s',
      'favorite': 0,
    });
    await db.insert('drinks', {
      'name': 'Раф',
      'description': 'Кофейный напиток, готовится путём добавления нагретых паром сливок с небольшим количеством пены в одиночную порцию эспрессо',
      'image_url': 'https://coffeegravity.ru/wp-content/uploads/2020/12/%D0%A0%D0%B0%D1%84.jpg', 
      'favorite': 0,
    });

    // Данные для кофеен
    await db.insert('shops', {
      'name': 'FrechNewCoffee',
      'address': 'ул. Ленина, 10',
      'hours': '9:00 - 21:00',
      'image_url': 'https://t3.ftcdn.net/jpg/08/75/62/58/360_F_875625853_PLkex0x3AeCa56GqgqCTzIFbLGKK46bj.jpg',
    });
    await db.insert('shops', {
      'name': 'DOLLOP',
      'address': 'пр. Мира, 5',
      'hours': '8:00 - 22:00',
      'image_url': 'https://moss-design.com/wp-content/uploads/2023/10/dollop-coffee-co.jpeg',
    });
    await db.insert('shops', {
      'name': 'Coffee House',
      'address': 'ул. Пушкина, 15',
      'hours': '10:00 - 20:00',
      'image_url': 'https://media.istockphoto.com/id/1218963825/photo/lovely-little-independent-coffee-shop.jpg?s=612x612&w=0&k=20&c=NQRhAv5RoxextkRUFr_0ZdcVXNrwPIHYo670R9PeYYc=',
    });
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE drinks ADD COLUMN favorite INTEGER DEFAULT 0');
    }
  }

  Future<List<Drink>> getAllDrinks() async {
    final db = await instance.database;
    try {
      final result = await db.query('drinks');
      return result.map((json) => Drink(
            json['id'] as int,
            json['name'] as String,
            json['description'] as String,
            json['image_url'] as String,
            (json['favorite'] as int) == 1,
          )).toList();
    } catch (e) {
      throw Exception('Database unavailable: $e');
    }
  }

  Future<List<Drink>> getFavoriteDrinks() async {
    final db = await instance.database;
    try {
      final result = await db.query('drinks', where: 'favorite = 1');
      return result.map((json) => Drink(
            json['id'] as int,
            json['name'] as String,
            json['description'] as String,
            json['image_url'] as String,
            true,
          )).toList();
    } catch (e) {
      throw Exception('Database unavailable: $e');
    }
  }

  Future<Drink?> getDrinkById(int id) async {
    final db = await instance.database;
    try {
      final result = await db.query(
        'drinks',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (result.isNotEmpty) {
        final json = result.first;
        return Drink(
          json['id'] as int,
          json['name'] as String,
          json['description'] as String,
          json['image_url'] as String,
          (json['favorite'] as int) == 1,
        );
      }
      return null;
    } catch (e) {
      throw Exception('Database unavailable: $e');
    }
  }

  Future<bool> updateDrinkFavorite(int id, bool isFavorite) async {
    final db = await instance.database;
    try {
      await db.update(
        'drinks',
        {'favorite': isFavorite ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<List<Shop>> getAllShops() async {
    final db = await instance.database;
    final result = await db.query('shops');
    return result.map((json) => Shop(json['name'] as String, json['address'] as String, json['hours'] as String, json['image_url'] as String)).toList();
  }
}
