import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/preference_provider.dart';

class SurveyScreen extends StatelessWidget {
  const SurveyScreen({super.key});

  static const _forest = Color(0xFF174B38);
  static const _cream = Color(0xFFFBF7EC);

  static const _allergens = [
    'Орехи',
    'Молоко',
    'Рыба',
    'Глютен',
  ];

  static const _diets = [
    'Обычное',
    'ПП',
    'Вегетарианство',
    'Сыроедение',
    'Другое',
  ];

  static const _styles = [
    'Быстрое питание',
    'Романтический ужин',
    'Дружеская вечеринка',
    'Другое',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final prefs =
    context.watch<PreferenceProvider>();

    return Scaffold(
      backgroundColor: _cream,

      appBar: AppBar(
        title: const Text('Мои предпочтения'),
      ),

      body: ListView(
        padding: const EdgeInsets.all(18),

        children: [
          Container(
            padding: const EdgeInsets.all(22),

            decoration: BoxDecoration(
              color: _forest,
              borderRadius:
              BorderRadius.circular(24),
            ),

            child: Column(
              children: [
                const Icon(
                  Icons.tune,
                  size: 38,
                  color: Color(0xFFFFD35A),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Меню специально для вас',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  auth.isAuthenticated
                      ? 'Настройки сохраняются для вашего аккаунта'
                      : 'Настройки действуют в рамках текущего сеанса',

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _sectionTitle(
            Icons.cake_outlined,
            'Возраст',
          ),

          const SizedBox(height: 10),

          Card(
            color: Colors.white,

            child: Padding(
              padding: const EdgeInsets.all(18),

              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          prefs.hasKnownAge
                              ? '${prefs.age} лет'
                              : 'Не указан',

                          style: const TextStyle(
                            color: _forest,
                            fontSize: 24,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ),

                      if (auth.isAuthenticated)
                        const Icon(
                          Icons.lock_outline,
                          color: _forest,
                        ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  if (auth.isAuthenticated)
                    const Text(
                      'Возраст определяется по дате рождения в аккаунте.',
                    )
                  else ...[
                    const Text(
                      'Укажите ваш возраст',
                    ),

                    Slider(
                      value: prefs.age
                          .clamp(0, 120)
                          .toDouble(),

                      min: 0,
                      max: 120,
                      divisions: 120,

                      label: prefs.age == 0
                          ? 'Не указан'
                          : '${prefs.age}',

                      onChanged: (value) {
                        prefs.setAge(
                          value.round(),
                        );
                      },
                    ),
                  ],

                  if (!prefs.canOrderAlcohol)
                    const Text(
                      'Алкогольные позиции скрыты.',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          _sectionTitle(
            Icons.health_and_safety_outlined,
            'Аллергии и ограничения',
          ),

          const SizedBox(height: 6),

          const Text(
            'Отметьте продукты, которые вам нельзя употреблять.',
            style: TextStyle(
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,

            children: [
              for (final item in _allergens)
                FilterChip(
                  label: Text(item),

                  selected:
                  prefs.allergies.contains(item),

                  selectedColor:
                  const Color(0xFFE2ECE4),

                  backgroundColor: Colors.white,

                  checkmarkColor: _forest,

                  onSelected: (_) {
                    prefs.toggleAllergy(item);
                  },
                ),
            ],
          ),

          const SizedBox(height: 24),

          _sectionTitle(
            Icons.eco_outlined,
            'Режим питания',
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            value: prefs.dietType,

            items: [
              for (final diet in _diets)
                DropdownMenuItem(
                  value: diet,
                  child: Text(diet),
                ),
            ],

            onChanged: (value) {
              if (value != null) {
                prefs.setDiet(value);
              }
            },
          ),

          const SizedBox(height: 24),

          _sectionTitle(
            Icons.restaurant_menu,
            'Стиль приёма пищи',
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            value: prefs.diningStyle,

            isExpanded: true,

            items: [
              for (final style in _styles)
                DropdownMenuItem(
                  value: style,
                  child: Text(style),
                ),
            ],

            onChanged: (value) {
              if (value != null) {
                prefs.setDiningStyle(value);
              }
            },
          ),

          const SizedBox(height: 30),

          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _forest,
              minimumSize:
              const Size.fromHeight(52),
            ),

            icon: const Icon(Icons.check),

            label: const Text(
              'Сохранить предпочтения',
            ),

            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/home',
                    (_) => false,
              );
            },
          ),

          const SizedBox(height: 10),

          OutlinedButton.icon(
            icon: const Icon(Icons.auto_awesome),

            label: const Text(
              'Подобрать блюда для меня',
            ),

            onPressed: () {
              Navigator.pushNamed(
                context,
                '/recommendations',

                arguments: {
                  'tags': <String>[],
                  'allergies':
                  prefs.allergies.toList(),
                  'restrictions': [
                    prefs.dietType,
                  ],
                },
              );
            },
          ),

          const SizedBox(height: 10),

          TextButton(
            onPressed: () {
              Navigator.pushNamed(
                context,
                '/bar',
              );
            },

            child: const Text('Перейти в бар'),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
      IconData icon,
      String title,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: _forest,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            title,

            style: const TextStyle(
              color: _forest,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}