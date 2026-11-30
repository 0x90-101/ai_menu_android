// Экран «Бар» (18+).
//
// Что делает:
//   • получает список напитков с сервера (GET /admin/dishes);
//   • фильтрует по categoryName == 'Бар' (алкоголь);
//   • применяет PreferenceProvider.isAllowed — скрывает 18+,
//     если возраст < ageLimit;
//   • fallback на demoDishes, если сервер недоступен (демо-режим);
//   • показывает предупреждение о возрастных ограничениях.
//
// Используется из:
//   • HomeScreen — плитка «Бар 18+»;
//   • SurveyScreen — кнопка «Перейти в бар».

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/demo_dishes.dart';
import '../models/dish.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';
import '../widgets/dish_card.dart';

class BarScreen extends StatefulWidget {
  const BarScreen({super.key});

  @override
  State<BarScreen> createState() => _BarScreenState();
}

class _BarScreenState extends State<BarScreen> {
  /// Будущий результат загрузки. Хранится в state, чтобы:
  ///   • не запускать _load() на каждом build;
  ///   • можно было перезагрузить через setState → FutureBuilder перезапустится.
  late Future<_BarData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load(); // запускаем загрузку один раз при открытии экрана
  }

  /// Загрузка данных о напитках.
  ///
  /// Логика:
  ///   1) Пытаемся получить ВСЁ меню с сервера (GET /admin/dishes);
  ///   2) Если получилось — берём только 'Бар';
  ///   3) Если сервер недоступен или бар пустой — fallback на demoDishes.
  ///
  /// Возвращает _BarData с флагом online, чтобы UI показал
  /// «Онлайн» / «Демо-режим».
  Future<_BarData> _load() async {
    try {
      // Берём напитки с сервера (эндпоинт /admin/bar-items или /admin/dishes)
      final dishes = await ApiService.getAllDishes();
      final bar = dishes.where((d) => d.categoryName == 'Бар').toList();
      if (bar.isNotEmpty) {
        return _BarData(dishes: bar, online: true);
      }
    } catch (_) {
      // Молча игнорируем — сработает fallback ниже.
      // В реальном приложении можно показать SnackBar «Сервер недоступен»,
      // но для UX лучше тихо переключиться на демо-режим.
    }
    return _BarData(
      dishes: demoDishes.where((d) => d.categoryName == 'Бар').toList(),
      online: false,
    );
  }

  /// Перезагрузка — по кнопке в AppBar.
  /// setState → build → FutureBuilder заново запрашивает _future.
  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    // Подписка на предпочтения: возраст, аллергии, диета.
    // При изменении (например, в SurveyScreen) экран перестроится.
    final prefs = context.watch<PreferenceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Бар'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
            tooltip: 'Обновить с сервера',
          ),
        ],
      ),
      body: FutureBuilder<_BarData>(
        future: _future,
        builder: (context, snap) {
          // Пока грузится — показываем спиннер
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snap.data!;

          // Главный фильтр: 18+ и аллергии.
          // Если возраст < 18 — isAllowed вернёт false для всех алкогольных,
          // и список будет пустым.
          final items = data.dishes.where(prefs.isAllowed).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Бейдж режима (Онлайн / Демо)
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
                        ? 'Онлайн • данные с сервера'
                        : 'Демо-режим • локальные данные',
                    style: TextStyle(
                      fontSize: 12,
                      color:
                      data.online ? Colors.green : Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Плашка 18+
              // Показывает пользователю, почему он видит / не видит алкоголь.
              // prefs.canOrderAlcohol = (age >= 18).
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0D8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  prefs.canOrderAlcohol
                      ? '18+ Алкогольные предложения доступны совершеннолетним.'
                      : '18+ Алкогольные позиции скрыты: возраст ${prefs.age} лет.',
                ),
              ),
              const SizedBox(height: 12),

              // Список напитков
              // Если items пуст (все скрыты по возрасту) — DishCard
              // просто не отрисуется, но текст ниже объяснит ситуацию.
              ...items.map((d) => DishCard(dish: d)),

              // Пояснение для < 18 ─
              if (prefs.age < 18)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Для вашего возраста доступны только безалкогольные напитки.',
                    style: TextStyle(color: Color(0xFF817C82)),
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
///
/// dishes — список напитков (серверных или демо);
/// online — флаг, откуда пришли данные (для бейджа в UI).
class _BarData {
  final List<Dish> dishes;
  final bool online;

  _BarData({required this.dishes, required this.online});
}