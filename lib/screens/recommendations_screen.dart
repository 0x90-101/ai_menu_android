// Экран «Рекомендации».
//
// Что делает:
//   • отправляет предпочтения пользователя на сервер (POST /recommendations);
//   • получает список блюд (только id/name/score — без цены);
//   • обогащает их полными данными (цена, описание, теги) из /admin/dishes;
//   • применяет PreferenceProvider.isAllowed (аллергии, 18+, диета);
//   • fallback на demoDishes, если сервер недоступен;
//   • показывает корзину-плашку, если есть товары.
//
// Используется из:
//   • HomeScreen — плитка «Рекомендации»;
//   • SurveyScreen — кнопка «Показать рекомендации».
//
// StatefulWidget — потому что:
//   • _future хранится в state (не перезапускать на каждом build);
//   • кнопка пересоздаёт _future через setState.
//
// Ключевая деталь: серверный эндпоинт /recommendations возвращает
// только {id, name, score} — БЕЗ цены. Именно поэтому нужен _enrich(),
// который подтягивает полные данные Dish по id из полного меню.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/demo_dishes.dart';
import '../models/dish.dart';
import '../providers/cart_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';
import '../widgets/dish_card.dart';

class RecommendationsScreen extends StatefulWidget {
  /// Теги для рекомендаций ('ПП', 'Вегетарианство', …).
  /// Сейчас почти всегда пустой — сервер использует allergies и restrictions.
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
  State<RecommendationsScreen> createState() =>
      _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  /// Результат загрузки. Хранится в state — чтобы FutureBuilder
  /// не перезапускался на каждом build (prefs.notifyListeners и т.п.).
  late Future<_RecData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  /// Загрузка рекомендаций.
  ///
  /// Шаги:
  ///   1) POST /recommendations с tags/allergies/restrictions;
  ///   2) если ответ не пустой — обогащаем данные (_enrich):
  ///      подтягиваем полные блюда по id (цена, описание, теги);
  ///   3) если сервер упал или вернул пусто — fallback на demoDishes.
  ///
  /// Возвращает _RecData с флагом online для бейджа в UI.
  Future<_RecData> _load() async {
    List<Dish> result = [];
    bool online = false;

    try {
      final recs = await ApiService.getRecommendations(
        tags: widget.tags,
        allergies: widget.allergies,
        restrictions: widget.restrictions,
      );
      // Сервер может вернуть блюда с price=0 — обогащаем из полного меню
      if (recs.isNotEmpty) {
        result = await _enrich(recs);
        online = true;
      }
    } catch (_) {
    }

    if (result.isEmpty) {
      result =
          demoDishes.where((d) => d.categoryName != 'Бар').toList();
      online = false;
    }

    return _RecData(dishes: result, online: online);
  }

  /// Обогащение данных рекомендаций.
  ///
  /// Проблема: сервер /recommendations возвращает только {id, name, score}.
  /// У таких блюд price = 0 (нет в JSON) → в карточках было «0 ₽».
  ///
  /// Решение:
  ///   • получаем полное меню через /admin/dishes (Map id → Dish);
  ///   • если сервер упал — используем demoDishes;
  ///   • для каждого рекомендованного блюда ищем полный Dish по id;
  ///   • если нашли — заменяем (но сохраняем id/name из рекомендации,
  ///     чтобы не потерять данные, если сервер вернул другое имя).
  Future<List<Dish>> _enrich(List<Dish> recs) async {
    // Пробуем серверное меню
    Map<int, Dish> byId = {};
    try {
      final all = await ApiService.getAllDishes();
      byId = {for (final d in all) d.id: d};
    } catch (_) {
      // Сервер недоступен — пойдёт через demoById ниже
    }

    // Дополняем демо-данными (если серверного Dish нет)
    final demoById = {for (final d in demoDishes) d.id: d};

    return recs.map((r) {
      final full = byId[r.id] ?? demoById[r.id];

      // Если блюда нет ни на сервере, ни в демо — оставляем как пришло.
      // Цена будет 0, но карточка отрисуется.
      if (full == null) return r;

      // Собираем новый Dish: полные данные из full,
      // но id/name из рекомендации.
      return Dish(
        id: r.id,
        name: full.name.isNotEmpty ? full.name : r.name,
        description: full.description,
        price: full.price,
        isAvailable: full.isAvailable,
        categoryName: full.categoryName,
        tags: full.tags,
        alcohol: full.alcohol,
        ageLimit: full.ageLimit,
        icon: full.icon,
      );
    }).toList();
  }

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
            onPressed: () => setState(() => _future = _load()),
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: FutureBuilder<_RecData>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snap.data!;

          // Клиентский фильтр: даже если сервер не отфильтровал —
          // скроем то, что не подходит по аллергиям/18+/диете.
          final filtered =
          data.dishes.where(prefs.isAllowed).toList();

          if (filtered.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Подходящих блюд не найдено.\nИзмените предпочтения в профиле.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Бейдж режима
              Row(
                children: [
                  Icon(
                    data.online ? Icons.cloud_done : Icons.cloud_off,
                    size: 16,
                    color:
                    data.online ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    data.online
                        ? 'Онлайн • с сервера'
                        : 'Демо-режим • локальные данные',
                    style: TextStyle(
                      fontSize: 12,
                      color:
                      data.online ? Colors.green : Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Карточки рекомендаций
              // DishCard показывает цену, описание, теги, кнопку «+».
              // Цена появилась благодаря _enrich().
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
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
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
                          onPressed: () => Navigator.pushNamed(
                              context, '/cart'),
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
    );
  }
}

/// Вспомогательный класс: результат загрузки рекомендаций.
///
/// dishes — список блюд (после _enrich);
/// online — флаг, откуда пришли данные (для бейджа в UI).
class _RecData {
  final List<Dish> dishes;
  final bool online;

  _RecData({required this.dishes, required this.online});
}