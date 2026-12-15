import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/dish.dart';
import '../providers/cart_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';
import '../widgets/dish_card.dart';

class BarScreen extends StatefulWidget {
  const BarScreen({super.key});

  @override
  State<BarScreen> createState() => _BarScreenState();
}

class _BarScreenState extends State<BarScreen> {
  static const _forest = Color(0xFF174B38);
  static const _cream = Color(0xFFFBF7EC);

  late Future<List<Dish>> _drinks;

  @override
  void initState() {
    super.initState();
    _drinks = _load();
  }

  bool _isTrue(dynamic value) {
    return value == true ||
        value == 1 ||
        value == '1' ||
        value == 'true';
  }

  Future<List<Dish>> _load() async {
    final data = await ApiService.getAllDrinks();

    final drinks = <Dish>[];

    for (final raw in data) {
      if (raw is! Map) continue;

      final item = Map<String, dynamic>.from(raw);

      final id = int.tryParse(
        item['id'].toString(),
      );

      final price = double.tryParse(
        item['price'].toString(),
      );

      if (id == null ||
          id <= 0 ||
          price == null ||
          !price.isFinite ||
          price < 0) {
        continue;
      }

      final alcoholValue = item['is_alcoholic'];

      final alcohol =
          alcoholValue != false &&
              alcoholValue != 0 &&
              alcoholValue != '0' &&
              alcoholValue != 'false';

      drinks.add(
        Dish(
          id: -id,
          name: item['name']?.toString() ?? 'Напиток',
          description:
          item['description']?.toString() ?? '',
          price: price,
          isAvailable: _isTrue(item['is_available']),
          categoryName: 'Бар',
          alcohol: alcohol,
          ageLimit: alcohol ? 18 : null,
          tags: item['tags'] is List
              ? (item['tags'] as List)
              .whereType<String>()
              .toList()
              : const [],
          icon: alcohol
              ? Icons.local_bar
              : Icons.local_cafe,
        ),
      );
    }

    return drinks;
  }

  void _reload() {
    setState(() {
      _drinks = _load();
    });
  }

  Future<void> _refresh() async {
    _reload();

    try {
      await _drinks;
    } catch (_) {
      // Ошибка отображается через FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferenceProvider>();
    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        title: Text('Бар'),

        actions: [
          IconButton(
            tooltip: 'Корзина',

            onPressed: () =>
                Navigator.pushNamed(context, '/cart'),

            icon: Stack(
              clipBehavior: Clip.none,

              children: [
                Icon(Icons.shopping_cart_outlined),

                if (cart.itemCount > 0)
                  Positioned(
                    right: -7,
                    top: -7,

                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor:
                      const Color(0xFFFFD35A),

                      child: Text(
                        '${cart.itemCount}',

                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          IconButton(
            onPressed: _reload,
            icon: Icon(Icons.refresh),
            tooltip: 'Обновить меню',
          ),
        ],
      ),

      body: FutureBuilder<List<Dish>>(
        future: _drinks,

        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      Icons.cloud_off,
                      size: 60,
                      color: Theme.of(context).colorScheme.primary,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Не удалось загрузить меню бара',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    FilledButton.icon(
                      onPressed: _reload,
                      icon: Icon(Icons.refresh),
                      label: Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          final drinks = (snapshot.data ?? <Dish>[])
              .where((dish) {
            if (!dish.isAvailable) return false;

            return prefs.isAllowed(dish);
          })
              .toList();

          return RefreshIndicator(
            onRefresh: _refresh,

            child: ListView(
              physics:
              const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.all(16),

              children: [
                Row(
                  children: [
                    Icon(
                      Icons.cloud_done,
                      color: Colors.green,
                      size: 18,
                    ),

                    const SizedBox(width: 8),

                    Text(
                      'Онлайн • данные с сервера',

                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                      ),
                    ),

                    const Spacer(),

                    Text('${drinks.length} поз.'),
                  ],
                ),

                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.all(14),

                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1D5),
                    borderRadius:
                    BorderRadius.circular(16),
                  ),

                  child: Text(
                    prefs.canOrderAlcohol
                        ? '18+ Алкогольные напитки доступны '
                        'совершеннолетним.'
                        : 'Алкогольные позиции скрыты.',
                  ),
                ),

                const SizedBox(height: 12),

                if (drinks.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(30),

                    child: Text(
                      'Нет доступных напитков',
                      textAlign: TextAlign.center,
                    ),
                  ),

                for (final drink in drinks)
                  DishCard(dish: drink),
              ],
            ),
          );
        },
      ),
    );
  }
}