//Точка входа. Настройка темы, провайдеров (CartProvider, AuthProvider), маршрутизация (/, /home, /survey, /recommendations, /cart, /login и т.д.).

// Импорт основного пакета Flutter
import 'package:flutter/material.dart';
// Импорт пакета provider для управления состоянием
import 'package:provider/provider.dart';

// Импорт провайдеров состояния
import 'providers/cart_provider.dart';      // Управление корзиной
import 'providers/auth_provider.dart';      // Управление аутентификацией

// Импорт экранов приложения
import 'screens/role_screen.dart';           // Экран выбора роли (гость/аккаунт)
import 'screens/survey_screen.dart';         // Экран опроса настроек
import 'screens/recommendations_screen.dart'; // Экран рекомендаций
import 'screens/cart_screen.dart';           // Экран корзины
import 'screens/login_screen.dart';          // Экран входа
import 'screens/register_screen.dart';       // Экран регистрации
import 'screens/profile_screen.dart';        // Экран профиля
import 'screens/home_screen.dart';           // Главный экран
import 'screens/menu_screen.dart';           // Экран меню
import 'screens/orders_history_screen.dart'; // Экран истории заказов
import 'screens/dish_detail_screen.dart';    // Экран деталей блюда

// Импорт модели блюда (для передачи аргументов)
import 'models/dish.dart';
import 'providers/order_provider.dart';
// Точка входа в приложение
void main() {
  runApp(MyApp()); // Запускаем главный виджет приложения
}

// Главный виджет приложения
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // MultiProvider предоставляет несколько провайдеров всему дереву виджетов
    return MultiProvider(
      providers: [
        // Провайдер корзины (отслеживает изменения состояния корзины)
        ChangeNotifierProvider(create: (context) => CartProvider()),

        ChangeNotifierProvider(create: (context) => OrderProvider()),

        // Провайдер аутентификации (отслеживает состояние авторизации)
        ChangeNotifierProvider(create: (context) => AuthProvider()),
      ],

      // Consumer подписывается на изменения AuthProvider
      // При изменении состояния аутентификации перестраивает MaterialApp
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return MaterialApp(
            title: 'Ресторан', // Название приложения

            // НАСТРОЙКА ТЕМЫ ПРИЛОЖЕНИЯ
            theme: ThemeData(
              brightness: Brightness.light,        // Светлая тема
              primaryColor: const Color(0xFF1B4332), // Основной цвет (тёмно-зелёный)
              hintColor: const Color(0xFFFFD166),    // Акцентный цвет (золотистый)
              scaffoldBackgroundColor: const Color(0xFFE8D5F5), // Фон экранов
              fontFamily: 'Poppins',                 // Шрифт (должен быть добавлен в pubspec.yaml)
              useMaterial3: true,                   // Использовать Material Design 3


              // Стиль верхней панели (AppBar)
              appBarTheme: const AppBarTheme(
                elevation: 0,                        // Убираем тень
                centerTitle: true,                   // Заголовок по центру
                backgroundColor: Color(0xFF1B4332),  // Цвет фона
                foregroundColor: Colors.white,       // Цвет текста и иконок
                titleTextStyle: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,                  // Межбуквенный интервал
                ),
              ),

              // Стиль карточек
              cardTheme: CardThemeData(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20), // Скруглённые углы
                ),
                clipBehavior: Clip.antiAlias,        // Обрезаем содержимое по форме
              ),

              // Стиль кнопок
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B4332),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 2,
                ),
              ),

              // Стиль полей ввода
              inputDecorationTheme: InputDecorationTheme(
                filled: true,                        // Заливка фона
                fillColor: Colors.white,             // Цвет заливки
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,       // Убираем рамку
                ),
                enabledBorder: OutlineInputBorder(   // Рамка в обычном состоянии
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(   // Рамка при фокусе
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFF1B4332), width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),

              // Стиль нижней навигационной панели
              bottomNavigationBarTheme: const BottomNavigationBarThemeData(
                backgroundColor: Color(0xFFFFD166),
                selectedItemColor: Color(0xFF1B4332),
                unselectedItemColor: Colors.grey,
                type: BottomNavigationBarType.fixed, // Всегда показывать иконки
                elevation: 8,
              ),
            ),

            // Начальный маршрут: если пользователь авторизован → на главный экран
            // Если нет → на экран выбора роли
            initialRoute: authProvider.isAuthenticated ? '/home' : '/',

            //ТАБЛИЦА МАРШРУТОВ
            routes: {
              '/': (context) => RoleScreen(),                    // Экран выбора роли
              '/home': (context) => HomeScreen(),                // Главный экран
              '/survey': (context) => SurveyScreen(),            // Опрос (аллергии и ограничения)
              '/cart': (context) => CartScreen(),                // Корзина
              '/login': (context) => LoginScreen(),              // Вход
              '/register': (context) => RegisterScreen(),        // Регистрация
              '/profile': (context) => ProfileScreen(),          // Профиль пользователя
              '/menu': (context) => MenuScreen(),                // Меню блюд
              '/orders': (context) => OrdersHistoryScreen(),     // История заказов

              // Маршрут с параметром (передаём объект Dish)
              '/dish_detail': (context) {
                // Извлекаем аргументы из маршрута (объект блюда)
                final dish = ModalRoute.of(context)!.settings.arguments as Dish;
                return DishDetailScreen(dish: dish);
              },

              // Маршрут с параметрами для рекомендаций
              '/recommendations': (context) {
                // Извлекаем словарь с параметрами
                final args = ModalRoute.of(context)!.settings.arguments as Map;

                // Преобразуем списки в нужный тип
                final tags = (args['tags'] as List<dynamic>?)?.cast<String>() ?? [];
                final allergies = (args['allergies'] as List<dynamic>?)?.cast<String>() ?? [];
                final restrictions = (args['restrictions'] as List<dynamic>?)?.cast<String>() ?? [];

                // Возвращаем экран рекомендаций с переданными параметрами
                return RecommendationsScreen(
                  tags: tags,
                  allergies: allergies,
                  restrictions: restrictions,
                );
              },
            },
          );
        },
      ),
    );
  }
}