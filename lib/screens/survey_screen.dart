// Экран анкеты — «Расскажите о себе».
// Что делает:
//   • слайдер возраста (1–100);
//   • чипы аллергий (Орехи, Молоко, Рыба, Глютен);
//   • dropdown «Режим питания» (Обычное, ПП, Вегетарианство, Сыроедение, Другое);
//   • dropdown «Стиль приёма пищи» (Быстрое питание, Романтический ужин, …);
//   • три кнопки: «Готово» → /home, «Рекомендации» → /recommendations, «Бар» → /bar.
//
// Используется из:
//   • RoleScreen — после выбора категории визита;
//   • ProfileScreen — «Изменить предпочтения»;
//   • HomeScreen — плитка «Анкета».

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/preference_provider.dart';

class SurveyScreen extends StatelessWidget {
  const SurveyScreen({super.key});

  //Справочники для UI

  /// Список аллергенов для чипов.
  /// Совпадает с тегами в Dish.tags ('Рыба', 'Молоко', 'Орехи', 'Глютен') —
  /// поэтому фильтрация в PreferenceProvider.isAllowed работает.
  static const _allergens = ['Орехи', 'Молоко', 'Рыба', 'Глютен'];

  /// Варианты режима питания.
  /// Значение «Вегетарианство» особое — включает фильтрацию по тегу
  /// в isAllowed
  static const _diets = [
    'Обычное',
    'ПП',
    'Вегетарианство',
    'Сыроедение',
    'Другое',
  ];

  /// Варианты стиля приёма пищи.
  /// Сохраняется в diningStyle, отображается в MenuScreen и
  /// RecommendationsScreen (заголовок «Стиль: …»).
  static const _styles = [
    'Быстрое питание',
    'Романтический ужин',
    'Дружеская вечеринка',
    'Другое',
  ];

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferenceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Расскажите о себе')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Возраст
          Text(
            'Возраст: ${prefs.age} лет',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Slider(
            value: prefs.age.toDouble(), // Slider требует double
            min: 1,
            max: 100,
            divisions: 99, // шаг = 1 год (100 − 1 = 99 делений)
            label: '${prefs.age}', // подсказка при перетаскивании
            onChanged: (v) => prefs.setAge(v.round()),
          ),

          // Предупреждение для тех, кому меньше 18:
          // в баре алкоголь будет скрыт.
          if (prefs.age < 18)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '18+ Алкогольные позиции будут скрыты.',
                style: TextStyle(
                    fontSize: 12, color: Colors.orange),
              ),
            ),

          const SizedBox(height: 8),

          // Аллергии
          // 4 FilterChip'а в Wrap — переносятся на новую строку,
          const Text(
            'Диетические ограничения',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,    // между чипами по горизонтали
            runSpacing: 8, // между строками
            children: _allergens.map((item) {
              final selected = prefs.allergies.contains(item);
              return FilterChip(
                label: Text('Аллергия: $item'),
                selected: selected,
                onSelected: (_) => prefs.toggleAllergy(item),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Режим питания
          const Text(
            'Режим питания',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: prefs.dietType,
            items: _diets
                .map((x) =>
                DropdownMenuItem(value: x, child: Text(x)))
                .toList(),
            // v может быть null — тогда оставляем текущее значение.
            onChanged: (v) => prefs.setDiet(v ?? prefs.dietType),
          ),

          const SizedBox(height: 16),

          // Стиль приёма пищи
          const Text(
            'Стиль приёма пищи',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: prefs.diningStyle,
            items: _styles
                .map((x) =>
                DropdownMenuItem(value: x, child: Text(x)))
                .toList(),
            onChanged: (v) =>
                prefs.setDiningStyle(v ?? prefs.diningStyle),
          ),

          const SizedBox(height: 24),

          //  Кнопки навигации
          // Три кнопки — три пути:
          //   1) «Готово» /home (хаб, дальше пользователь сам выберет);
          //   2) «Рекомендации» /recommendations с текущими prefs;
          //   3) «Бар» /bar (алкоголь отфильтруется по возрасту).

          // 1) Главная кнопка — в хаб. pushNamedAndRemoveUntil
          //    очищает стек: back из /home = выход из приложения.
          FilledButton.icon(
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/home',
                    (_) => false, // false = убрать всё до /home
              );
            },
            icon: const Icon(Icons.check),
            label: const Text('Готово, продолжить'),
          ),

          const SizedBox(height: 8),

          // 2) Прямой переход в рекомендации с текущими предпочтениями.
          //    pushNamed — пользователь может нажать back
          //    и вернуться на анкету, чтобы поправить настройки.
          OutlinedButton.icon(
            onPressed: () => Navigator.pushNamed(
              context,
              '/recommendations',
              arguments: {
                'tags': <String>[], // пока не используем теги
                'allergies': prefs.allergies.toList(), // Set → List
                'restrictions': [prefs.dietType],       // один элемент
              },
            ),
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Показать рекомендации'),
          ),

          const SizedBox(height: 8),

          // 3) Переход в бар.
          //    Если возраст < 18, BarScreen покажет «18+ скрыто».
          //    Аллергии здесь не критичны (в баре мало блюд с рыбой/молоком),
          //    но isAllowed применяется и там.
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/bar'),
            child: const Text('Перейти в бар'),
          ),
        ],
      ),
    );
  }
}