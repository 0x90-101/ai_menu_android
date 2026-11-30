// Первый экран приложения (RoleScreen).
//
// Что делает:
//   • приветственная шапка с логотипом «РЕСТОРАН» и подсказкой;
//   • список категорий визита: завтрак, обед, ужин, корпоратив, друзья, прогулка;
//   • кнопка «Другое» — выбрать «нестандартную» категорию;
//   • кнопка «Перейти к меню» — пропустить анкету и сразу в /menu
//     (или /home, в зависимости от версии);
//   • кнопка «У меня есть аккаунт» → /login.
//
// Используется как:
//   • initialRoute для неавторизованного пользователя;
//   • экран после logout (ProfileScreen  Navigator.pushNamedAndRemoveUntil('/'));
//   • экран после нажатия в HomeScreen.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/preference_provider.dart';

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  /// Список категорий визита.
  /// Формат: (название, иконка, часы работы).
  /// Пустая строка для часов = не показывать subtitle.
  /// «Завтрак / Обед / Ужин» имеют часы, потому что это типовые
  /// ресторанные слоты. «Корпоратив / Друзья / Прогулка» — без часов,
  /// они не привязаны к времени.
  static const _categories = [
    ('Завтрак', Icons.coffee, '07:00–11:00'),
    ('Обед', Icons.room_service, '12:00–16:00'),
    ('Ужин', Icons.nightlight_round, '18:00–23:00'),
    ('Корпоративное мероприятие', Icons.business_center, ''),
    ('Встреча друзей', Icons.groups, ''),
    ('Прогулочный перерыв', Icons.directions_walk, ''),
  ];

  @override
  Widget build(BuildContext context) {
    // watch — при смене visitCategory (через setVisitCategory)
    // этот экран перестроится и подсветит выбранный пункт.
    final prefs = context.watch<PreferenceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Добро пожаловать!')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Приветственная шапка
          // Градиент + иконка ресторана + название + подсказка.

          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF174B38), Color(0xFF0E382A)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Color(0xFF386B52),
                  child: Icon(
                    Icons.restaurant,
                    color: Color(0xFFFFD35A),
                    size: 38,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'РЕСТОРАН',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    letterSpacing: 4, // разрядка для «премиум»-вида
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Выберите категорию вашего визита',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Категории визита
          // Разворачиваем список кортежей в набор Card'ов.
          // c.$1 = название, c.$2 = иконка, c.$3 = часы.
          // Records (Dart 3) — альтернатива классам для простых пар/троек.
          ..._categories.map(
                (c) => _categoryTile(context, prefs, c.$1, c.$2, c.$3),
          ),

          // «Другое»
          // OutlinedButton, чтобы визуально отличалась от основных
          OutlinedButton.icon(
            onPressed: () => _select(context, prefs, 'Другое'),
            icon: const Icon(Icons.grid_view),
            label: const Text('Другое'),
          ),

          const SizedBox(height: 10),

          // «Перейти к меню»
          // Пропускает анкету и сразу в меню.
          // Вёдет  в /menu — сразу к блюдам.
          // Это допустимо: пользователь может вернуться в анкету
          // через /survey (например, из HomeScreen).
          FilledButton(
            onPressed: () => Navigator.pushNamed(context, '/menu'),
            child: const Text('Перейти к меню'),
          ),

          const SizedBox(height: 8),

          // «У меня есть аккаунт»
          // Для уже зарегистрированных пользователей — прямой путь в /login.
          // После успешного входа — /home.
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/login'),
            child: const Text('У меня есть аккаунт'),
          ),
        ],
      ),
    );
  }

  /// Плитка категории визита.
  ///
  /// Подсвечивается зелёным, если выбрана (prefs.visitCategory == name).
  /// Часы показываются как subtitle.
  /// Иконка справа: check_circle если выбрана, chevron_right иначе.
  Widget _categoryTile(
      BuildContext context,
      PreferenceProvider prefs,
      String name,
      IconData icon,
      String hours,
      ) {
    final selected = prefs.visitCategory == name;

    return Card(
      // Лёгкий зелёный фон для выбранной категории,
      // белый — для остальных.
      color: selected ? const Color(0xFFE2ECE4) : Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE4E9DE),
          child: Icon(icon, color: const Color(0xFF174B38)),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        // Если hours пустой — subtitle = null (не показывается).
        subtitle: hours.isEmpty ? null : Text(hours),
        // Галочка для выбранной, стрелка — для остальных.
        trailing: Icon(
          selected ? Icons.check_circle : Icons.chevron_right,
          color: const Color(0xFF174B38),
        ),
        // При тапе — сохраняем категорию и открываем анкету.
        onTap: () => _select(context, prefs, name),
      ),
    );
  }

  /// Обработка выбора категории.
  /// 1) Сохраняем visitCategory в PreferenceProvider (→ SharedPreferences);
  /// 2) Переходим на /survey (анкета).
  /// После анкеты пользователь попадёт на /home — там уже видны
  /// меню, бар, рекомендации и т.д.
  void _select(
      BuildContext context, PreferenceProvider prefs, String name) {
    prefs.setVisitCategory(name);
    Navigator.pushNamed(context, '/survey');
  }
}