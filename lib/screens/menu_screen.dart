// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт сервиса для API-запросов
import '../services/api_service.dart';
// Импорт модели блюда
import '../models/dish.dart';
// Импорт провайдера корзины
import '../providers/cart_provider.dart';
// Импорт провайдера аутентификации (для проверки возраста)
import '../providers/auth_provider.dart';

// StatefulWidget экран меню (требует состояние для поиска и категорий)
class MenuScreen extends StatefulWidget {
  @override
  _MenuScreenState createState() => _MenuScreenState();
}

// Состояние для экрана меню
class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  late Future<List<Dish>> futureDishes;
  late Future<List<dynamic>> futureDrinks;
  late Future<List<dynamic>> futureCategories;

  // Строка поискового запроса
  String _searchQuery = '';

  // Выбранная категория (по умолчанию "Все")
  String _selectedCategory = 'Все';

  // Контроллер вкладок (Блюда / Напитки)
  late TabController _tabController;

  // Список категорий для чипсов (только категории посещений, без "Напитки")
  List<String> _categoryNames = ['Все'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Загружаем категории посещений (Завтрак, Обед, Ужин, Праздник, Прочее)
    futureCategories = ApiService.getCategories().then((list) {
      // Извлекаем названия и фильтруем ненужные категории
      final names = ['Все', ...list
          .map((c) => c['name'] as String)
          .where((name) => name != 'Выпить' && name != 'Напитки')];
      setState(() {
        _categoryNames = names;
      });
      return list;
    });

    futureDishes = ApiService.getAllDishes();
    futureDrinks = ApiService.getAllDrinks();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Фильтрация блюд по поиску и выбранной категории
  List<Dish> _filterDishes(List<Dish> dishes) {
    var filtered = dishes;

    // Поиск по названию
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((d) =>
          d.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    // Фильтр по категории (если выбрана не "Все")
    if (_selectedCategory != 'Все') {
      filtered = filtered
          .where((d) => d.categoryName == _selectedCategory)
          .toList();
    }

    return filtered;
  }

  // Фильтрация напитков по поиску и возрасту (алкоголь только 18+)
  List<dynamic> _filterDrinks(List<dynamic> drinks) {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    var filtered = drinks;

    // Поиск по названию
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((d) =>
          d['name'].toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    // Фильтр по возрасту: если меньше 18, убираем алкогольные напитки
    if (!auth.canOrderAlcohol) {
      filtered = filtered.where((d) => d['is_alcoholic'] != true).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Меню'),
        centerTitle: true,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => Navigator.pushNamed(context, '/cart'),
              ),
              if (cartProvider.itemCount > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '${cartProvider.itemCount}',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Поле поиска
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Поиск...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF1B4332)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
          ),

          // Горизонтальный список категорий (только категории посещений)
          FutureBuilder<List<dynamic>>(
            future: futureCategories,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }
              return Container(
                height: 50,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categoryNames.length,
                  itemBuilder: (context, index) {
                    final cat = _categoryNames[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: _selectedCategory == cat,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = cat;
                          });
                        },
                        backgroundColor: Colors.white,
                        selectedColor: const Color(0xFFFFD166).withOpacity(0.3),
                        checkmarkColor: const Color(0xFF1B4332),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // Табы для переключения между блюдами и напитками
          TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFF1B4332),
            labelColor: const Color(0xFF1B4332),
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(text: 'Блюда'),
              Tab(text: 'Напитки'),
            ],
          ),

          // Расширяемая область с содержимым вкладок
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDishesTab(),
                _buildDrinksTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Вкладка "Блюда"
  Widget _buildDishesTab() {
    return FutureBuilder<List<Dish>>(
      future: futureDishes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Ошибка: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Нет блюд'));
        }

        final dishes = _filterDishes(snapshot.data!);
        if (dishes.isEmpty) {
          return const Center(child: Text('Ничего не найдено'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: dishes.length,
          itemBuilder: (context, index) {
            return _buildDishCard(dishes[index], index);
          },
        );
      },
    );
  }

  // Вкладка "Напитки"
  Widget _buildDrinksTab() {
    return FutureBuilder<List<dynamic>>(
      future: futureDrinks,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Ошибка: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Нет напитков'));
        }

        final drinks = _filterDrinks(snapshot.data!);
        if (drinks.isEmpty) {
          return const Center(child: Text('Ничего не найдено'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: drinks.length,
          itemBuilder: (context, index) {
            return _buildDrinkCard(drinks[index], index);
          },
        );
      },
    );
  }

  // Карточка блюда (с анимацией)
  Widget _buildDishCard(Dish dish, int index) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: InkWell(
          onTap: () => Navigator.pushNamed(context, '/dish_detail', arguments: dish),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF1B4332).withOpacity(0.1),
                        const Color(0xFF2D6A4F).withOpacity(0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.restaurant, size: 36, color: Color(0xFF1B4332)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dish.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        dish.description,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD166).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${dish.price} ₽',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B4332)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B4332),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
                    onPressed: () {
                      cartProvider.addToCart(dish);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${dish.name} добавлено в корзину'),
                          duration: const Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Карточка напитка (с анимацией)
  Widget _buildDrinkCard(dynamic drink, int index) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final name = drink['name'];
    final description = drink['description'] ?? '';
    final price = (drink['price'] as num).toDouble();
    final isAlcoholic = drink['is_alcoholic'] ?? false;
    final isAvailable = drink['is_available'] ?? true;

    if (!isAvailable) return const SizedBox.shrink();

    // Приводим напиток к единому типу Dish для корзины
    final dish = Dish(
      id: drink['id'],
      name: name,
      description: description,
      price: price,
      isAvailable: true,
      categoryName: 'Напитки',
    );

    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1B4332).withOpacity(0.1),
                      const Color(0xFF2D6A4F).withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isAlcoholic ? Icons.local_bar : Icons.local_drink,
                  size: 36,
                  color: const Color(0xFF1B4332),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        if (isAlcoholic) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              '18+',
                              style: TextStyle(fontSize: 10, color: Colors.red),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD166).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$price ₽',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B4332)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1B4332),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
                  onPressed: () {
                    cartProvider.addToCart(dish);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$name добавлено в корзину'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}