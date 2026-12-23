// Экран «Меню блюд».
//
// Что делает:
//   • получает список блюд с сервера (GET /admin/dishes);
//   • фильтрует: убирает 'Бар' и то, что не подходит по анкете (аллергии/диета);
//   • даёт фильтр по категориям через ChoiceChip;
//   • fallback на demoDishes, если сервер недоступен;
//   • в AppBar — корзина с бейджем и кнопка «Обновить».
//
// Отличие от BarScreen:
//   • BarScreen берёт только categoryName == 'Бар';
//   • MenuScreen берёт всё, кроме 'Бар'.
// Оба используют prefs.isAllowed() для аллергий и 18+.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/demo_dishes.dart';
import '../models/dish.dart';
import '../providers/cart_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';
import '../widgets/dish_card.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  /// Будущий результат загрузки меню.
  /// Хранится в state: FutureBuilder не перезапускается на каждом build,
  /// только когда мы сами вызовем setState (например, через _reload()).
  late Future<_MenuData> _future;

  /// Текущий выбранный фильтр по категории.
  /// 'Все' — показывать всё; иначе — только блюда с этой categoryName.
  String _filter = 'Все';
  String _query = '';
  bool _byPrice = false;

  @override
  void initState() {
    super.initState();
    _future = _load(); // загрузка один раз при открытии
  }

  /// Загрузка меню.
  ///
  /// Логика:
  ///   1) Пытаемся получить все блюда с сервера (GET /admin/dishes);
  ///   2) Убираем 'Бар' — это отдельный экран (BarScreen);
  ///   3) Если сервер недоступен или список пуст — fallback на demoDishes.
  ///
  /// Возвращает _MenuData с флагом online — чтобы UI показал
  /// «Онлайн» / «Демо-режим».
  Future<_MenuData> _load() async {
    try {
      final dishes = await ApiService.getAllDishes();
      // Убираем напитки из бара — у них свой экран
      final cooked =
          dishes
              .where(
                (d) => (d.categoryName ?? '').trim().toLowerCase() != 'бар',
              )
              .toList();
      if (cooked.isNotEmpty) {
        return _MenuData(dishes: cooked, online: true);
      }
    } catch (_) {}
    return _MenuData(
      dishes:
          demoDishes
              .where(
                (d) => (d.categoryName ?? '').trim().toLowerCase() != 'бар',
              )
              .toList(),
      online: false,
    );
  }

  /// Перезагрузка по кнопке
  /// setState → FutureBuilder перезапустит _future.
  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    // Подписки:
    //   • prefs — фильтр по аллергиям и диете;
    //   • cart  — бейдж количества на иконке корзины в AppBar.
    // При изменении любого — экран перестроится.
    final prefs = context.watch<PreferenceProvider>();
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Меню'),
        actions: [
          //  Корзина с бейджем
          IconButton(
            tooltip: 'Корзина',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_cart_outlined),
                if (cart.itemCount > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: const Color(0xFFFFD35A),
                      child: Text(
                        '${cart.itemCount}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF174B38),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),

          // Обновить с сервера
          IconButton(
            tooltip: 'Обновить с сервера',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),

      // FutureBuilder — единая точка: спиннер → данные.
      body: FutureBuilder<_MenuData>(
        future: _future,
        builder: (context, snap) {
          // Пока грузится — спиннер по центру
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snap.data!;

          // Фильтр по анкете
          // prefs.isAllowed отсекает блюда с аллергиями и 18+.
          // Это та же логика, что в BarScreen и RecommendationsScreen —
          // единая точка правды.
          final available =
              data.dishes
                  .where((d) => d.isAvailable && prefs.isAllowed(d))
                  .toList();

          // Категории для чипов
          // Set гарантирует уникальность, потом toList() — для ListView.
          // 'Все' — всегда первый.
          final categories =
              <String>{
                'Все',
                ...available.map((d) => _displayCategory(d.categoryName)),
              }.toList();

          // Фильтр по выбранной категории
          final filtered =
              available
                  .where(
                    (d) =>
                        (_filter == 'Все' ||
                            _displayCategory(d.categoryName) == _filter) &&
                        '${d.name} ${d.description}'.toLowerCase().contains(
                          _query,
                        ),
                  )
                  .toList();
          if (_byPrice) filtered.sort((a, b) => a.price.compareTo(b.price));

          return Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF123E33),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged:
                            (q) =>
                                setState(() => _query = q.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Блюдо или ингредиент',
                          prefixIcon: Icon(Icons.search),
                          filled: true,
                          fillColor: Theme.of(context).colorScheme.surface,
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip:
                          _byPrice ? 'Исходный порядок' : 'Сначала дешевле',
                      color: _byPrice ? const Color(0xFFFFD35A) : Colors.white,
                      icon: const Icon(Icons.sort),
                      onPressed: () => setState(() => _byPrice = !_byPrice),
                    ),
                  ],
                ),
              ),
              // Бейдж режима + счётчик блюд
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Icon(
                      data.online ? Icons.cloud_done : Icons.cloud_off,
                      size: 14,
                      color: data.online ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      data.online ? 'Онлайн' : 'Демо-режим',
                      style: TextStyle(
                        fontSize: 12,
                        color: data.online ? Colors.green : Colors.orange,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Найдено: ${filtered.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF817C82),
                      ),
                    ),
                  ],
                ),
              ),

              // Горизонтальные чипы категорий
              // SizedBox(height: 40) — фиксируем высоту, иначе
              // горизонтальный ListView схлопнется в 0 в Column.
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final c = categories[i];
                    final sel = c == _filter;
                    return ChoiceChip(
                      label: Text(c),
                      selected: sel,
                      onSelected: (_) => setState(() => _filter = c),
                      selectedColor: const Color(0xFF174B38),
                      labelStyle: TextStyle(
                        color: sel ? Colors.white : const Color(0xFF174B38),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      backgroundColor: Colors.white,
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Список блюд
              // ListView.builder — ленивая отрисовка, оптимизирован
              // для длинных списков.
              Expanded(
                child:
                    filtered.isEmpty
                        ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Подходящих блюд не найдено.\nИзмените анкету.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                        : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) => DishCard(dish: filtered[i]),
                        ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Вспомогательный класс: результат загрузки.

/// dishes — список блюд (серверных или демо);
/// online — флаг, откуда пришли данные (для бейджа в UI).
class _MenuData {
  final List<Dish> dishes;
  final bool online;

  _MenuData({required this.dishes, required this.online});
}

String _displayCategory(String? value) {
  final normalized = (value ?? '').trim().toLowerCase();
  switch (normalized) {
    case 'завтрак':
      return 'Завтрак';
    case 'обед':
      return 'Обед';
    case 'ужин':
      return 'Ужин';
    case 'прочее':
      return 'Прочее';
    case 'бар':
      return 'Бар';
    default:
      return 'Прочее';
  }
}
