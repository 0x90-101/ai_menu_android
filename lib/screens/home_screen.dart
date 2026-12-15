// Главный экран-хаб приложения.
//
// Что делает:
//   • показывает приветствие (гость / авторизован) и категорию визита;
//   • даёт быстрый доступ к основным разделам (меню, рекомендации, бар);
//   • в AppBar — кнопки: 🏠 домой, 📋 статус заказа, 🛒 корзина, 👤 профиль;
//   • показывает бейджи активных заказов / корзины;
//   • статистика: позиций в корзине, активных заказов, аллергий.
//
// Используется как:
//   • initialRoute после login/register (auth.isAuthenticated == true);
//   • точка возврата из /menu, /bar, /recommendations, /cart, /orders;
//   • hub после анкеты (SurveyScreen → «Готово»).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/preference_provider.dart';

// Палитра (локальные константы этого файла)
// Используются и в других экранах, но для простоты объявлены здесь.
// Если захотите единый стиль — вынесите в lib/theme.dart → AppColors.forest и т.д.
const _forest = Color(0xFF174B38);   // тёмно-зелёный (основной)
const _forest2 = Color(0xFF0E382A);  // ещё темнее (для градиента)
const _gold = Color(0xFFFFD35A);     // акцент (бейджи, иконки)
const _muted = Color(0xFF817C82);    // серый (второстепенный текст)
const _lilac = Color(0xFFF6F0F8);    // светлый фон карточек статистики
const _cream = Color(0xFFFBF7EC);    // фон экрана

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Подписки на провайдеры
    // watch — при любом изменении состояние экран перестроится:
    //   • добавили блюдо в корзину → бейдж обновится;
    //   • сменили статус заказа → бейдж обновится;
    //   • вошли/вышли из аккаунта → hero-блок обновится;
    //   • изменили аллергии → счётчик «N аллергий» обновится.
    final cart = context.watch<CartProvider>();
    final prefs = context.watch<PreferenceProvider>();
    final auth = context.watch<AuthProvider>();
    final orders = context.watch<OrderProvider>();

    // Активные заказы = все, кроме отменённых и выданных.
    // Используется для бейджа на иконке 📋 в AppBar.
    final activeOrders = orders.orders
        .where((o) => o.status != 'отменён' && o.status != 'выдан')
        .length;

    return Scaffold(
      backgroundColor: prefs.darkMode ? null : _cream,

      // extendBodyBehindAppBar — hero-блок с градиентом уходит под AppBar.
      // AppBar становится прозрачным, текст на градиенте читается.
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const FittedBox(child: Text('Ресторан')),
        actions: [
          IconButton(
            tooltip: prefs.darkMode ? 'Светлая тема' : 'Тёмная тема',
            icon: Icon(prefs.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: prefs.toggleTheme,
          ),
          IconButton(
            tooltip: 'На главный экран',
            icon: const Icon(Icons.home),
            onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false),
          ),
          // Статус заказа (с бейджем активных)
          _badgedIcon(
            icon: Icons.receipt_long,
            tooltip: 'Статус заказа',
            count: activeOrders,
            onTap: () => Navigator.pushNamed(context, '/orders'),
          ),

          // Корзина (с бейджем позиций)
          _badgedIcon(
            icon: Icons.shopping_cart_outlined,
            tooltip: 'Корзина',
            count: cart.itemCount,
            onTap: () => Navigator.pushNamed(context, '/cart'),
          ),

          // Профиль
          IconButton(
            tooltip: 'Профиль',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),

      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Hero-шапка с приветствием и категорией визита
          _heroHeader(context, auth, prefs),

          // Мини-статистика (3 карточки в ряд)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              children: [
                _quickStat(Icons.restaurant_menu, '${cart.itemCount}',
                    'в корзине'),
                const SizedBox(width: 10),
                _quickStat(Icons.receipt_long, '$activeOrders',
                    'активных'),
                const SizedBox(width: 10),
                _quickStat(Icons.no_food_outlined,
                    '${prefs.allergies.length}', 'аллергий'),
              ],
            ),
          ),

          // Раздел «Меню»
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(
              'Меню',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          // Меню блюд — фильтрация внутри MenuScreen
          _navTile(
            context,
            icon: Icons.restaurant_menu,
            title: 'Меню блюд',
            subtitle: 'Полный список с фильтрацией',
            color: const Color(0xFFE2ECE4),
            route: '/menu',
          ),

          // Рекомендации — передаём текущие предпочтения
          _navTile(
            context,
            icon: Icons.auto_awesome,
            title: 'Рекомендации',
            subtitle: 'Персонально под ваш профиль',
            color: const Color(0xFFFFF0D8),
            route: '/recommendations',
            arguments: {
              'tags': [prefs.diningStyle, if (prefs.visitCategory.isNotEmpty) prefs.visitCategory],
              'allergies': prefs.allergies.toList(),
              'restrictions': [prefs.dietType],
            },
          ),

          // Бар 18+ — подпись меняется в зависимости от возраста
          _navTile(
            context,
            icon: Icons.local_bar,
            title: 'Бар 18+',
            subtitle: prefs.canOrderAlcohol
                ? 'Доступно для вашего возраста'
                : 'Скрыто: возраст ${prefs.age} лет',
            color: const Color(0xFFF3E4E4),
            route: '/bar',
          ),

          const SizedBox(height: 12),

          // Кнопка «Войти» для гостя
          // Показывается, только если пользователь не авторизован.
          // Если авторизован — просто отступ снизу.
          if (!auth.isAuthenticated)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, '/login'),
                icon: const Icon(Icons.login),
                label: const Text('Войти в аккаунт'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: _forest),
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
              ),
            )
          else
            const SizedBox(height: 24),
        ],
      ),
    );
  }


  // Hero-шапка: градиент, аватар, приветствие, плашка визита

  Widget _heroHeader(
      BuildContext context,
      AuthProvider auth,
      PreferenceProvider prefs,
      ) {
    return Container(
      padding: EdgeInsets.only(
        // Отступ сверху = статус-бар + высота AppBar + 8px,
        // чтобы контент не налезал на прозрачный AppBar.
        top: MediaQuery.of(context).padding.top + kToolbarHeight + 8,
        left: 20,
        right: 20,
        bottom: 24,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_forest, _forest2],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Аватар + приветствие
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withOpacity(0.15),
                child: Icon(
                  auth.isAuthenticated
                      ? Icons.verified_user
                      : Icons.person_outline,
                  color: _gold,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.isAuthenticated
                          ? 'С возвращением!'
                          : 'Добро пожаловать!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      auth.isAuthenticated
                          ? (auth.email ?? 'Аккаунт')
                          : 'Гостевой режим',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Плашка «Визит: …»
          // Если категория не выбрана — показываем подсказку.
          // Прозрачный белый фон (12%) не отвлекает от градиента.
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.event_seat, color: _gold, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    prefs.visitCategory.isEmpty
                        ? 'Выберите категорию визита в анкете'
                        : 'Визит: ${prefs.visitCategory}',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // Мини-карточка статистики: иконка / значение / подпись

  Widget _quickStat(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: _lilac,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: _forest, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _forest,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ),
      ),
    );
  }

  // Иконка AppBar с бейджем. Если count == 0 — бейдж скрыт.
  Widget _badgedIcon({
    required IconData icon,
    required String tooltip,
    required int count,
    required VoidCallback onTap,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: onTap),
        if (count > 0)
          Positioned(
            right: 4,
            top: 4,
            child: CircleAvatar(
              radius: 9,
              backgroundColor: _gold,
              child: Text(
                '$count',
                style: const TextStyle(fontSize: 10, color: _forest),
              ),
            ),
          ),
      ],
    );
  }


  // Плитка навигации: иконка + заголовок + подпись + chevron.
  // Цвет фона задаётся параметром color — для визуального разделения
  // разделов (меню зелёное, рекомендации золотые, бар розовый).

  Widget _navTile(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required Color color,
        required String route,
        Object? arguments,
        bool enabled = true,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: Theme.of(context).brightness == Brightness.dark ? Color.alphaBlend(color.withAlpha(24), const Color(0xFF18332D)) : color,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: enabled
              ? () => Navigator.pushNamed(context, route,
              arguments: arguments)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Иконка в белом кружке — визуальный акцент
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: _forest, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: _forest),
              ],
            ),
          ),
        ),
      ),
    );
  }
}