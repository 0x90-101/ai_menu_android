// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт провайдера аутентификации
import '../providers/auth_provider.dart';
// Импорт провайдера корзины
import '../providers/cart_provider.dart';

// Главный экран приложения (домашний экран)
class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Получаем доступ к провайдерам состояния
    final authProvider = Provider.of<AuthProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context);

    // Возвращаем Scaffold с кастомной прокруткой
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Кастомная верхняя панель (AppBar с расширением)
          SliverAppBar(
            expandedHeight: 280, // Высота в развёрнутом состоянии
            floating: false, // Не всплывает при прокрутке вверх
            pinned: true, // Заголовок закрепляется сверху
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                // Градиентный фон (фирменные цвета приложения)
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF1B4332), const Color(0xFF2D6A4F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea( // Учитываем системные области (статус-бар и т.д.)
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end, // Прижимаем содержимое к низу
                      children: [
                        // Приветственный текст
                        const Text(
                          'Добро пожаловать,',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                            letterSpacing: 0.5, // Межбуквенный интервал
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Имя пользователя (email до символа @) или "Гость"
                        Text(
                          authProvider.isAuthenticated
                              ? (authProvider.email?.split('@').first ?? 'Гость')
                              : 'Гость',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Строка с бейджами (статус и количество в корзине)
                        Row(
                          children: [
                            // Бейдж с количеством товаров в корзине
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.shopping_bag, size: 14, color: Colors.white70),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${cartProvider.itemCount} в корзине',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Кнопки действий в правой части AppBar
            actions: [
              // Кнопка перехода в корзину
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => Navigator.pushNamed(context, '/cart'),
              ),

              // Кнопка перехода в профиль
              IconButton(
                icon: const Icon(Icons.person_outline),
                onPressed: () => Navigator.pushNamed(context, '/profile'),
              ),
            ],
          ),

          // Сетка с карточками категорий (с отступами)
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              // Сетка с фиксированным количеством колонок
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, // 2 колонки
                childAspectRatio: 1.0, // Квадратные ячейки
                crossAxisSpacing: 16, // Горизонтальные отступы между карточками
                mainAxisSpacing: 16, // Вертикальные отступы между карточками
              ),
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  // Данные для четырёх категорий
                      final items = [
                        {'icon': Icons.restaurant_menu, 'title': 'Меню', 'subtitle': 'Все блюда', 'color': Theme.of(context).primaryColor, 'route': '/menu'},
                        {'icon': Icons.recommend, 'title': 'Рекомендации', 'subtitle': 'Для вас', 'color': Theme.of(context).hintColor, 'route': '/survey'},
                        {'icon': Icons.history, 'title': 'Заказы', 'subtitle': 'История', 'color': Theme.of(context).primaryColor.withOpacity(0.7), 'route': '/orders'},
                        {'icon': Icons.local_offer, 'title': 'Акции', 'subtitle': 'Спецпредложения', 'color': Theme.of(context).hintColor.withOpacity(0.7), 'route': null},
                      ];
                  final item = items[index];

                  // Создаём анимированную карточку
                  return _buildAnimatedCard(
                    context,
                    icon: item['icon'] as IconData,
                    title: item['title'] as String,
                    subtitle: item['subtitle'] as String,
                    color: item['color'] as Color,
                    onTap: () {
                      // Если указан маршрут - переходим
                      if (item['route'] != null) {
                        Navigator.pushNamed(context, item['route'] as String);
                      }
                      // Иначе показываем сообщение о разработке
                      else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('В разработке')),
                        );
                      }
                    },
                  );
                },
                childCount: 4, // Всего 4 карточки
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Приватный метод для создания анимированной карточки с эффектом появления
  Widget _buildAnimatedCard(
      BuildContext context, {
        required IconData icon,          // Иконка категории
        required String title,          // Заголовок категории
        required String subtitle,       // Подзаголовок
        required Color color,           // Акцентный цвет
        required VoidCallback onTap,    // Обработчик нажатия
      }) {
    // Анимация трансформации масштаба и прозрачности при появлении
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0.0, end: 1.0), // Анимация от 0 к 1
      duration: const Duration(milliseconds: 400), // Длительность анимации
      curve: Curves.easeOutCubic, // Плавная кривая ускорения
      builder: (context, double value, child) {
        // Применяем масштабирование и прозрачность
        return Transform.scale(
          scale: value, // Масштаб от 0 до 1
          child: Opacity(
            opacity: value, // Прозрачность от 0 до 1
            child: child,
          ),
        );
      },
      child: Card(
        elevation: 1, // Убираем тень (используем градиент вместо тени)
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24), // Скруглённые углы
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24), // Анимация нажатия
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color:  Colors.white.withOpacity(0.85),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // Центрируем содержимое
              children: [
                // Круглый контейнер для иконки
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle, // Круглая форма
                  ),
                  child: Icon(icon, size: 48, color: color),
                ),
                const SizedBox(height: 12),
                // Заголовок категории
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                // Подзаголовок
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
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