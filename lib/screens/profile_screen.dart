import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/dish.dart';
import '../providers/auth_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';
import '../widgets/dish_card.dart';

const _forest = Color(0xFF174B38);
const _darkForest = Color(0xFF0E382A);
const _gold = Color(0xFFFFD35A);
const _cream = Color(0xFFFBF7EC);
const _muted = Color(0xFF817C82);

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _formatDate(String? value) {
    if (value == null) return 'Не указана';

    final date = DateTime.tryParse(value);

    if (date == null) return 'Не указана';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  Future<void> _logout(
      BuildContext context,
      AuthProvider auth,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (ctx) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),

        content: const Text(
          'Ваши предпочтения и избранные блюда '
              'сохранятся на этом устройстве.',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await auth.logout();

    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
            (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final prefs = context.watch<PreferenceProvider>();

    final loggedIn = auth.isAuthenticated;

    return Scaffold(
      backgroundColor: _cream,

      appBar: AppBar(
        title: const Text('Мой профиль'),
        backgroundColor: _forest,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [
          Container(
            padding: const EdgeInsets.all(24),

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_forest, _darkForest],
              ),
              borderRadius: BorderRadius.circular(28),
            ),

            child: Column(
              children: [
                CircleAvatar(
                  radius: 43,

                  backgroundColor:
                  const Color(0xFF386B52),

                  child: Icon(
                    loggedIn
                        ? Icons.verified_user_outlined
                        : Icons.person_outline,

                    color: _gold,
                    size: 44,
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  loggedIn
                      ? auth.email ?? 'Мой аккаунт'
                      : 'Гость',

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),

                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),

                  decoration: BoxDecoration(
                    color: _gold,
                    borderRadius:
                    BorderRadius.circular(30),
                  ),

                  child: Text(
                    loggedIn
                        ? 'Постоянный гость'
                        : 'Гостевой режим',

                    style: const TextStyle(
                      color: _forest,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  loggedIn
                      ? 'Ваше меню — ваши предпочтения'
                      : 'Войдите, чтобы сохранять настройки',

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _statCard(
                  icon: Icons.favorite_border,
                  value: '${prefs.favoritesCount}',
                  label: 'Избранное',

                  onTap: loggedIn
                      ? () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                      const FavoritesScreen(),
                    ),
                  )
                      : () => Navigator.pushNamed(
                    context,
                    '/login',
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _statCard(
                  icon: Icons.health_and_safety_outlined,
                  value: '${prefs.allergies.length}',
                  label: 'Аллергии',

                  onTap: () => Navigator.pushNamed(
                    context,
                    '/survey',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          if (loggedIn) ...[
            _sectionTitle('Личные данные'),

            _panel([
              _infoRow(
                Icons.email_outlined,
                'Электронная почта',
                auth.email ?? 'Не указана',
              ),

              const Divider(height: 1),

              _infoRow(
                Icons.calendar_today_outlined,
                'Дата рождения',
                _formatDate(auth.birthDate),
              ),

              const Divider(height: 1),

              _infoRow(
                Icons.cake_outlined,
                'Возраст',
                prefs.hasKnownAge
                    ? '${prefs.age} лет'
                    : 'Не указан',
              ),
            ]),

            const SizedBox(height: 22),
          ],

          _sectionTitle('Мои предпочтения'),

          _panel([
            if (!loggedIn) ...[
              _infoRow(
                Icons.cake_outlined,
                'Возраст',
                prefs.hasKnownAge
                    ? '${prefs.age} лет'
                    : 'Не указан',
              ),

              const Divider(height: 1),
            ],

            _infoRow(
              Icons.no_food_outlined,
              'Аллергии',
              prefs.allergies.isEmpty
                  ? 'Не указаны'
                  : prefs.allergies.join(', '),
            ),

            const Divider(height: 1),

            _infoRow(
              Icons.eco_outlined,
              'Режим питания',
              prefs.dietType,
            ),

            const Divider(height: 1),

            _infoRow(
              Icons.restaurant_menu,
              'Стиль питания',
              prefs.diningStyle,
            ),

            const Divider(height: 1),

            _infoRow(
              Icons.event_seat_outlined,
              'Цель визита',
              prefs.visitCategory.isEmpty
                  ? 'Не выбрана'
                  : prefs.visitCategory,
            ),
          ]),

          const SizedBox(height: 22),

          _sectionTitle('Действия'),

          _actionCard(
            icon: Icons.tune,
            title: 'Изменить предпочтения',
            subtitle: 'Аллергии, питание и стиль',

            onTap: () => Navigator.pushNamed(
              context,
              '/survey',
            ),
          ),

          const SizedBox(height: 10),

          if (loggedIn) ...[
            _actionCard(
              icon: Icons.favorite_border,
              title: 'Избранные блюда',

              subtitle:
              'Сохранено: ${prefs.favoritesCount}',

              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const FavoritesScreen(),
                ),
              ),
            ),

            const SizedBox(height: 18),

            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                minimumSize:
                const Size.fromHeight(50),

                side: BorderSide(
                  color: Colors.red.shade300,
                ),
              ),

              onPressed: () => _logout(
                context,
                auth,
              ),

              icon: const Icon(Icons.logout),

              label: const Text('Выйти из аккаунта'),
            ),
          ] else ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _forest,
                minimumSize:
                const Size.fromHeight(50),
              ),

              onPressed: () => Navigator.pushNamed(
                context,
                '/login',
              ),

              icon: const Icon(Icons.login),

              label: const Text('Войти в аккаунт'),
            ),

            const SizedBox(height: 8),

            TextButton(
              onPressed: () => Navigator.pushNamed(
                context,
                '/register',
              ),

              child: const Text(
                'Создать аккаунт',
              ),
            ),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 10,
      ),

      child: Text(
        title,

        style: const TextStyle(
          color: _forest,
          fontWeight: FontWeight.bold,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _panel(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(children: children),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.all(16),

      child: Row(
        children: [
          Icon(
            icon,
            color: _forest,
            size: 21,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _forest,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),

      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(18),

          child: Column(
            children: [
              Icon(
                icon,
                color: _forest,
                size: 25,
              ),

              const SizedBox(height: 7),

              Text(
                value,
                style: const TextStyle(
                  color: _forest,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                label,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),

      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Row(
            children: [
              CircleAvatar(
                backgroundColor:
                const Color(0xFFE2ECE4),

                child: Icon(
                  icon,
                  color: _forest,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _forest,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.chevron_right,
                color: _forest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() =>
      _FavoritesScreenState();
}

class _FavoritesScreenState
    extends State<FavoritesScreen> {
  late Future<List<Dish>> _menu;

  @override
  void initState() {
    super.initState();
    _menu = _loadMenu();
  }

  Future<List<Dish>> _loadMenu() {
    return ApiService.getAllDishes().timeout(
      const Duration(seconds: 10),
    );
  }

  void _refresh() {
    setState(() {
      _menu = _loadMenu();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferenceProvider>();

    final entries = prefs.favorites.entries.toList();

    return Scaffold(
      backgroundColor: _cream,

      appBar: AppBar(
        title: const Text('Избранное'),

        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Обновить меню',
          ),
        ],
      ),

      body: entries.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(28),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.favorite_border,
                color: _forest,
                size: 76,
              ),

              const SizedBox(height: 20),

              const Text(
                'Пока ничего не добавлено',

                textAlign: TextAlign.center,

                style: TextStyle(
                  color: _forest,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Нажимайте на сердечки рядом '
                    'с любимыми блюдами, '
                    'чтобы сохранить их здесь.',

                textAlign: TextAlign.center,

                style: TextStyle(
                  color: _muted,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(
                      context,
                      '/menu',
                    ),

                icon: const Icon(
                  Icons.restaurant_menu,
                ),

                label: const Text('Открыть меню'),
              ),
            ],
          ),
        ),
      )
          : FutureBuilder<List<Dish>>(
        future: _menu,

        builder: (context, snapshot) {
          final dishes = <int, Dish>{
            for (final dish
            in snapshot.data ?? <Dish>[])
              dish.id: dish,
          };

          return ListView(
            padding: const EdgeInsets.all(16),

            children: [
              Text(
                'Ваши любимые блюда: '
                    '${entries.length}',

                style: const TextStyle(
                  color: _forest,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),

              const SizedBox(height: 12),

              if (snapshot.connectionState ==
                  ConnectionState.waiting)
                const LinearProgressIndicator(),

              if (snapshot.hasError)
                const Padding(
                  padding:
                  EdgeInsets.only(bottom: 12),

                  child: Text(
                    'Сервер недоступен. '
                        'Сохранённый список доступен, '
                        'но цены и наличие не проверены.',

                    style: TextStyle(
                      color: Colors.orange,
                    ),
                  ),
                ),

              for (final entry in entries)
                if (dishes[entry.key] != null &&
                    dishes[entry.key]!.name ==
                        entry.value &&
                    !dishes[entry.key]!.alcohol &&
                    prefs.isAllowed(
                      dishes[entry.key]!,
                    ))
                  DishCard(
                    dish: dishes[entry.key]!,
                  )
                else
                  Card(
                    color: Colors.white,

                    child: ListTile(
                      leading: const Icon(
                        Icons.restaurant,
                        color: _forest,
                      ),

                      title: Text(entry.value),

                      subtitle: Text(
                        snapshot.connectionState ==
                            ConnectionState.waiting
                            ? 'Проверяем наличие...'
                            : 'Недоступно или не '
                            'соответствует настройкам',
                      ),

                      trailing: IconButton(
                        tooltip:
                        'Удалить из избранного',

                        icon: Icon(
                          Icons.favorite,
                          color: Colors.red.shade400,
                        ),

                        onPressed: () =>
                            prefs.removeFavorite(
                              entry.key,
                            ),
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