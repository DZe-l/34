import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:coffee3/coffee_database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  } else {
    databaseFactory = databaseFactory; // Android/iOS — инициализация по умолчанию
  }

  runApp(const CoffeeHouseApp());
}


class CoffeeHouseApp extends StatelessWidget {
  const CoffeeHouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Coffee House',
      home: TopLevelScreen(),
    );
  }
}

// Класс для напитков с id и favorite
class Drink {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final bool favorite;

  Drink(this.id, this.name, this.description, this.imageUrl, this.favorite);
}

// Класс для кофеен (без изменений)
class Shop {
  final String name;
  final String address;
  final String hours;
  final String imageUrl;

  Shop(this.name, this.address, this.hours, this.imageUrl);
}

// Экран верхнего уровня с избранным
class TopLevelScreen extends StatefulWidget {
  const TopLevelScreen({super.key});

  @override
  State<TopLevelScreen> createState() => _TopLevelScreenState();
}

class _TopLevelScreenState extends State<TopLevelScreen> {
  List<Drink> favorites = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      final loadedFavorites = await CoffeeDatabaseHelper.instance
          .getFavoriteDrinks();
      setState(() {
        favorites = loadedFavorites;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('База данных недоступна: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coffee House')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Напитки'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DrinkScreen()),
              ).then((_) => _loadFavorites());
            },
          ),
          ListTile(
            title: const Text('Кофейни'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ShopsScreen()),
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Любимые напитки:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          favorites.isEmpty
              ? const Center(child: Text('Нет любимых напитков'))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: favorites.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      title: Text(favorites[index].name),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                DrinkDetailScreen(drinkId: favorites[index].id),
                          ),
                        ).then((_) => _loadFavorites());
                      },
                    );
                  },
                ),
        ],
      ),
    );
  }
}

// Экран списка напитков
class DrinkScreen extends StatefulWidget {
  const DrinkScreen({super.key});

  @override
  State<DrinkScreen> createState() => _DrinkScreenState();
}

class _DrinkScreenState extends State<DrinkScreen> {
  List<Drink> drinks = [];

  @override
  void initState() {
    super.initState();
    _loadDrinks();
  }

  Future<void> _loadDrinks() async {
    try {
      final loadedDrinks = await CoffeeDatabaseHelper.instance.getAllDrinks();
      setState(() {
        drinks = loadedDrinks;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('База данных недоступна: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Напитки')),
      body: drinks.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: drinks.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(drinks[index].name),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            DrinkDetailScreen(drinkId: drinks[index].id),
                      ),
                    ).then(
                      (_) => _loadDrinks(),
                    ); // Обновление списка при возврате
                  },
                );
              },
            ),
    );
  }
}

// Экран деталей напитка с checkbox
class DrinkDetailScreen extends StatefulWidget {
  final int drinkId;

  const DrinkDetailScreen({super.key, required this.drinkId});

  @override
  State<DrinkDetailScreen> createState() => _DrinkDetailScreenState();
}

class _DrinkDetailScreenState extends State<DrinkDetailScreen> {
  Drink? drink;

  @override
  void initState() {
    super.initState();
    _loadDrink();
  }

  Future<void> _loadDrink() async {
    try {
      final loadedDrink = await CoffeeDatabaseHelper.instance.getDrinkById(
        widget.drinkId,
      );
      if (loadedDrink != null) {
        setState(() {
          drink = loadedDrink;
        });
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Напиток не найден')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('База данных недоступна: $e')));
    }
  }

  Future<void> _updateFavorite(bool newValue) async {
    final success = await CoffeeDatabaseHelper.instance.updateDrinkFavorite(
      widget.drinkId,
      newValue,
    );
    if (success) {
      _loadDrink(); // Обновить UI
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ошибка обновления')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (drink == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Детали напитка')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(drink!.name)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              height: 500,
              child: Image.network(
                drink!.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[300], // Плейсхолдер — серый фон
                    child: const Icon(
                      Icons.error,
                      color: Colors.red,
                      size: 50,
                    ), // Иконка ошибки
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(),
                  ); // Индикатор загрузки
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(drink!.description),
            ),
            CheckboxListTile(
              title: const Text('Любимый'),
              value: drink!.favorite,
              onChanged: (bool? value) {
                if (value != null) {
                  _updateFavorite(value); // Асинхронное обновление
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Экран списка кофеен (без изменений)
class ShopsScreen extends StatefulWidget {
  const ShopsScreen({super.key});

  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  List<Shop> shops = [];

  @override
  void initState() {
    super.initState();
    _loadShops();
  }

  Future<void> _loadShops() async {
    final loadedShops = await CoffeeDatabaseHelper.instance.getAllShops();
    setState(() {
      shops = loadedShops;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Кофейни')),
      body: shops.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: shops.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(shops[index].name),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ShopDetailScreen(shop: shops[index]),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

// Экран деталей кофейни (без изменений)
class ShopDetailScreen extends StatelessWidget {
  final Shop shop;

  const ShopDetailScreen({super.key, required this.shop});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(shop.name)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              height: 500,
              child: Image.network(
                shop.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[300], // Плейсхолдер
                    child: const Icon(Icons.error, color: Colors.red, size: 50),
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(),
                  ); // Индикатор загрузки
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Адрес: ${shop.address}'),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Время работы: ${shop.hours}'),
            ),
          ],
        ),
      ),
    );
  }
}
