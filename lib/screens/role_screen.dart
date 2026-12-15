import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/preference_provider.dart';

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  static const _forest = Color(0xFF174B38);
  static const _darkForest = Color(0xFF0E382A);
  static const _cream = Color(0xFFFBF7EC);
  static const _gold = Color(0xFFFFD35A);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight > 48
                      ? constraints.maxHeight - 48
                      : 0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Align(alignment: Alignment.centerRight, child: IconButton(
                      tooltip: 'Сменить тему',
                      icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode : Icons.dark_mode),
                      onPressed: context.read<PreferenceProvider>().toggleTheme,
                    )),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 38,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_forest, _darkForest],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: _forest.withOpacity(0.20),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: Color(0xFF386B52),
                            child: Icon(
                              Icons.restaurant,
                              color: _gold,
                              size: 48,
                            ),
                          ),
                          SizedBox(height: 24),
                          Text(
                            'РЕСТОРАН',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 5,
                            ),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'ВАШ ВКУС. ВАШ ВЫБОР.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _gold,
                              fontSize: 11,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 38),

                    Text(
                      auth.isAuthenticated
                          ? 'С возвращением!'
                          : 'Добро пожаловать!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      auth.isAuthenticated
                          ? 'Рады видеть вас снова'
                          : 'Откройте для себя меню нашего ресторана',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF77766E),
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 32),

                    if (auth.isAuthenticated) ...[
                      _actionCard(
                        context,
                        icon: Icons.restaurant_menu,
                        title: 'Перейти к меню',
                        subtitle: 'Ваш личный раздел',
                        route: '/home',
                        primary: true,
                      ),
                    ] else ...[
                      _actionCard(
                        context,
                        icon: Icons.person_outline,
                        title: 'Войти в аккаунт',
                        subtitle: 'Персональные рекомендации',
                        route: '/login',
                        primary: true,
                      ),

                      const SizedBox(height: 14),

                      _actionCard(
                        context,
                        icon: Icons.restaurant_menu,
                        title: 'Продолжить как гость',
                        subtitle: 'Посмотреть меню без регистрации',
                        route: '/home',
                        primary: false,
                      ),

                      const SizedBox(height: 20),

                      TextButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          '/register',
                        ),
                        child: Text(
                          'Нет аккаунта? Зарегистрироваться',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),

                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                          const VisitCategoryScreen(),
                        ),
                      ),
                      icon: Icon(
                        Icons.auto_awesome,
                        size: 18,
                      ),
                      label: Text(
                        'Подобрать меню по предпочтениям',
                        textAlign: TextAlign.center,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor:
                        const Color(0xFF77766E),
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Приятного аппетита!',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF99978E),
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _actionCard(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required String route,
        required bool primary,
      }) {
    return Material(
      color: primary ? _forest : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: _forest,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushNamed(
          context,
          route,
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primary
                      ? Colors.white.withOpacity(0.12)
                      : const Color(0xFFE2ECE4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: primary ? _gold : _forest,
                  size: 26,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: primary
                            ? Colors.white
                            : _forest,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: primary
                            ? Colors.white70
                            : const Color(0xFF77766E),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right,
                color: primary ? Colors.white : _forest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class VisitCategoryScreen extends StatelessWidget {
  const VisitCategoryScreen({super.key});

  static const _forest = Color(0xFF174B38);

  static const _categories = [
    ('Завтрак', Icons.coffee, '07:00–11:00'),
    ('Обед', Icons.room_service, '12:00–16:00'),
    ('Ужин', Icons.nightlight_round, '18:00–23:00'),
    (
    'Корпоративное мероприятие',
    Icons.business_center,
    '',
    ),
    ('Встреча друзей', Icons.groups, ''),
    ('Другое', Icons.grid_view, ''),
  ];

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferenceProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Цель визита'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: _forest,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.restaurant,
                  color: Color(0xFFFFD35A),
                  size: 42,
                ),
                SizedBox(height: 14),
                Text(
                  'Какой повод для визита?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Подберём блюда с учётом ваших предпочтений',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          for (final category in _categories)
            Card(
              color: prefs.visitCategory == category.$1
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surface,
              child: ListTile(
                contentPadding:
                const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: CircleAvatar(
                  backgroundColor:
                  const Color(0xFFE4E9DE),
                  child: Icon(
                    category.$2,
                    color: _forest,
                  ),
                ),
                title: Text(
                  category.$1,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: category.$3.isEmpty
                    ? null
                    : Text(category.$3),
                trailing: Icon(
                  prefs.visitCategory == category.$1
                      ? Icons.check_circle
                      : Icons.chevron_right,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onTap: () {
                  prefs.setVisitCategory(category.$1);
                  Navigator.pushNamed(context, '/survey');
                },
              ),
            ),

          const SizedBox(height: 16),

          FilledButton(
            onPressed: () => Navigator.pushNamed(
              context,
              '/home',
            ),
            child: Text(
              'Пропустить и перейти к меню',
            ),
          ),
        ],
      ),
    );
  }
}