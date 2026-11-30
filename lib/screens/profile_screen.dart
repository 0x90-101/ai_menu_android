// Экран «Профиль».
//
// Что показывает:
//   • шапку с градиентом: аватар, email (или «Гость»), статус;
//   • блок «Предпочтения»: возраст, аллергии, диета, стиль, категория визита;
//   • действия: «Изменить предпочтения», «Войти» / «Выйти».
//
// Используется из:
//   • HomeScreen — иконка в AppBar;
//   • любой экран через Navigator.pushNamed('/profile').


import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/preference_provider.dart';

// Палитра — локальные константы файла.

const _forest = Color(0xFF174B38);   // основной тёмно-зелёный
const _forest2 = Color(0xFF0E382A);  // для градиента
const _gold = Color(0xFFFFD35A);     // акцент (бейджи)
const _cream = Color(0xFFFBF7EC);    // фон экрана
const _muted = Color(0xFF817C82);    // серый текст

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch — экран перестроится при:
    //   • входе/выходе из аккаунта (auth);
    //   • изменении анкеты в SurveyScreen (prefs).
    final auth = context.watch<AuthProvider>();
    final prefs = context.watch<PreferenceProvider>();

    return Scaffold(
      backgroundColor: _cream,

      // extendBodyBehindAppBar — градиентная шапка уходит под AppBar.
      // AppBar прозрачный, контент читается на градиенте.
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Профиль'),
      ),

      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Градиентная шапка
          Container(
            padding: EdgeInsets.only(
              // отступ сверху = статус-бар + AppBar + 12px
              top: MediaQuery.of(context).padding.top +
                  kToolbarHeight +
                  12,
              left: 20,
              right: 20,
              bottom: 28,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_forest, _forest2],
              ),
              borderRadius:
              BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              children: [
                // Аватар: verified_user если авторизован, иначе person_outline
                CircleAvatar(
                  radius: 44,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  child: Icon(
                    auth.isAuthenticated
                        ? Icons.verified_user
                        : Icons.person_outline,
                    color: _gold,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 12),

                // Email или «Гость»
                Text(
                  auth.email ?? 'Гость',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),

                // Подпись статуса
                Text(
                  auth.isAuthenticated
                      ? 'Аккаунт активен'
                      : 'Не авторизован',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13,
                  ),
                ),

                // Золотой бейдж «Профиль» — только для авторизованных
                if (auth.isAuthenticated)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: _gold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Профиль',
                        style: TextStyle(
                          color: _forest,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Секция «Предпочтения»
          // Все данные — из PreferenceProvider (заполняется в SurveyScreen).
          const _SectionTitle('Предпочтения'),
          _infoCard([
            _row(Icons.cake_outlined, 'Возраст', '${prefs.age} лет'),
            _row(
              Icons.no_food_outlined,
              'Аллергии',
              prefs.allergies.isEmpty
                  ? 'нет'
                  : prefs.allergies.join(', '),
            ),
            _row(Icons.eco_outlined, 'Диета', prefs.dietType),
            _row(Icons.restaurant_outlined, 'Стиль',
                prefs.diningStyle),
            _row(
              Icons.event_seat,
              'Категория визита',
              prefs.visitCategory.isEmpty
                  ? 'не выбрана'
                  : prefs.visitCategory,
            ),
          ]),

          const SizedBox(height: 6),

          // Секция «Действия»
          const _SectionTitle('Действия'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                // Изменить предпочтения → /survey
                _actionButton(
                  context,
                  icon: Icons.edit_note,
                  label: 'Изменить предпочтения',
                  onTap: () =>
                      Navigator.pushNamed(context, '/survey'),
                ),

                const SizedBox(height: 10),

                // Выйти / Войти — в зависимости от auth.isAuthenticated
                if (auth.isAuthenticated)
                  _actionButton(
                    context,
                    icon: Icons.logout,
                    label: 'Выйти из аккаунта',
                    color: Colors.red.shade600,
                    onTap: () async {
                      // Диалог подтверждения — стандартный UX для logout.
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Выйти из аккаунта?'),
                          content: const Text(
                              'Вы сможете войти снова в любой момент.'),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, false),
                              child: const Text('Отмена'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, true),
                              child: const Text('Выйти'),
                            ),
                          ],
                        ),
                      );

                      // Если подтвердил — чистим токен и на первый экран.
                      if (confirmed == true) {
                        await auth.logout();
                        if (context.mounted) {
                          Navigator.pushNamedAndRemoveUntil(
                              context, '/', (_) => false);
                        }
                      }
                    },
                  )
                else
                  _actionButton(
                    context,
                    icon: Icons.login,
                    label: 'Войти в аккаунт',
                    onTap: () =>
                        Navigator.pushNamed(context, '/login'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }


  // Белая карточка с набором строк (без скролла — просто Column).
  // Тень лёгкая (4% чёрного) — карточка «парит» над фоном.

  Widget _infoCard(List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(children: children),
      ),
    );
  }

  // Строка «иконка / подпись / значение»
  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: _forest, size: 20),
          const SizedBox(width: 14),
          // Expanded — чтобы label мог сжаться, если value длинный
          Expanded(
            child: Text(
              label,
              style:
              const TextStyle(color: _muted, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: _forest,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // Кнопка-действие (пастельная плашка)
  // `color` — по умолчанию зелёный, для «Выйти» — красный.
  // 8% прозрачности — мягкий фон, текст и иконка — полного цвета.
  Widget _actionButton(
      BuildContext context, {
        required IconData icon,
        required String label,
        required VoidCallback onTap,
        Color color = _forest,
      }) {
    return SizedBox(
      width: double.infinity, // на всю ширину
      child: Material(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Заголовок секции: маленький, uppercase-стиль, серый.
// Используется для «Предпочтения» / «Действия».

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2, // разрядка — как «ПРЕДПОЧТЕНИЯ»
          color: _muted,
        ),
      ),
    );
  }
}