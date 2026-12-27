import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dish.dart';
import '../providers/cart_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';
import '../widgets/dish_card.dart';

class RecommendationsScreen extends StatefulWidget {
  /// Теги для рекомендаций ('ПП', 'Вегетарианство', …).
  final List<String> tags;

  /// Аллергии пользователя — сервер исключит блюда с этими аллергенами.
  final List<String> allergies;

  /// Диетические ограничения — например, ['Вегетарианство'].
  final List<String> restrictions;

  const RecommendationsScreen({
    super.key,
    required this.tags,
    required this.allergies,
    required this.restrictions,
  });

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  /// Результат загрузки. Хранится в state — чтобы FutureBuilder
  /// не перезапускался на каждом build (prefs.notifyListeners и т.п.).
  int? budget;
  late Future<List<Dish>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Dish>> _load() => ApiService.getRecommendations(
    tags: widget.tags,
    allergies: widget.allergies,
    restrictions: widget.restrictions,
  );

  @override
  Widget build(BuildContext context) {
    // prefs — фильтр аллергий/диеты/18+;
    // cart  — плашка «Корзина: N шт.» внизу.
    final prefs = context.watch<PreferenceProvider>();
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рекомендации'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            // Пересоздаём _future → FutureBuilder заново запрашивает сервер.
            onPressed: () {
              setState(() {
                _future = _load();
              });
            },
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF123E33),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Бюджет на одно блюдо',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final limit in <int?>[
                        null,
                        300,
                        500,
                        800,
                        1200,
                        2000,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(limit == null ? 'Любой' : '$limit ₽'),
                            selectedColor: const Color(0xFFFFD35A),
                            labelStyle: TextStyle(
                              color:
                                  budget == limit
                                      ? const Color(0xFF153E34)
                                      : Theme.of(context).colorScheme.onSurface,
                            ),
                            selected: budget == limit,
                            showCheckmark: false,
                            onSelected: (_) {
                              if (budget == limit) return;
                              setState(() {
                                budget = limit;
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Dish>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  final error = snap.error;
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            error is RecommendationException
                                ? error.message
                                : 'Не удалось получить рекомендации. Проверьте соединение.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () {
                              setState(() {
                                _future = _load();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final limit = budget;
                // The API has already applied the authoritative allergy filter,
                // including custom allergies created in the admin panel. Keep
                // the local guard for legacy/demo responses, but don't reject
                // a server-approved custom-allergy dish because its safety tag
                // (`без X`) is not the same as the allergy name (`X`).
                final selectedAllergies = widget.allergies
                    .map((value) => value.trim().toLowerCase())
                    .where((value) => value.isNotEmpty)
                    .toSet();
                final filtered = snap.data!.where((dish) {
                  if (limit != null && dish.price > limit) return false;
                  if (selectedAllergies.isEmpty) return prefs.isAllowed(dish);
                  final tags = dish.tags
                      .map((tag) => tag.trim().toLowerCase())
                      .toSet();
                  final hasCustomSafetyTag = selectedAllergies.every(
                    (allergy) => tags.contains('без $allergy'),
                  );
                  return hasCustomSafetyTag || prefs.isAllowed(dish);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Нет блюд под выбранный бюджет и ограничения. Уточните состав у персонала.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Подборка GigaChat  ·  ${filtered.fold<double>(0, (sum, d) => sum + d.price).toStringAsFixed(2)} ₽',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    if (widget.allergies.isNotEmpty)
                      const Text(
                        'При аллергии уточните состав и условия приготовления у персонала.',
                      ),
                    const SizedBox(height: 10),
                    ...filtered.map((d) => DishCard(dish: d)),

                    // Плашка корзины
                    // Появляется только когда в корзине есть товары.
                    // Показывает: количество, сумму, кнопку «Оформить».
                    if (cart.itemCount > 0)
                      Card(
                        margin: const EdgeInsets.only(top: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Корзина: ${cart.itemCount} шт.'),
                              Text(
                                '${cart.totalPrice.toStringAsFixed(0)} ₽',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              FilledButton(
                                onPressed:
                                    () => Navigator.pushNamed(context, '/cart'),
                                child: const Text('Оформить'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
