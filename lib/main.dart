// Точка входа в приложение.
//
// Что делает:
//   • инициализирует Flutter (ensureInitialized);
//   • загружает сохранённый URL бэкенда (ApiService.loadBaseUrl);
//   • регистрирует провайдеры (CartProvider, OrderProvider, AuthProvider, PreferenceProvider);
//   • настраивает тему Material 3 (палитра, карточки, кнопки, инпуты);
//   • настраивает маршруты (routes) с параметрами для /dish_detail и /recommendations;
//   • выбирает initialRoute в зависимости от авторизации.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Провайдеры состояния
import 'providers/cart_provider.dart';         // корзина
import 'providers/auth_provider.dart';         // вход/токен
import 'providers/order_provider.dart';        // заказы (история)
import 'providers/preference_provider.dart';   // анкета (возраст, аллергии, диета)

// Сервис API (нужен для loadBaseUrl)
import 'services/api_service.dart';

// Экраны
import 'screens/role_screen.dart';             // '/'
import 'screens/survey_screen.dart';           // '/survey'
import 'screens/recommendations_screen.dart';  // '/recommendations'
import 'screens/cart_screen.dart';             // '/cart'
import 'screens/login_screen.dart';            // '/login'
import 'screens/register_screen.dart';         // '/register'
import 'screens/profile_screen.dart';          // '/profile'
import 'screens/home_screen.dart';             // '/home'
import 'screens/menu_screen.dart';             // '/menu'
import 'screens/bar_screen.dart';              // '/bar'
import 'screens/orders_history_screen.dart';   // '/orders'
import 'screens/dish_detail_screen.dart';      // '/dish_detail'

// Модель Dish (для аргумента /dish_detail)
import 'models/dish.dart';

// main() — асинхронный, потому что loadBaseUrl() читает SharedPreferences.
// WidgetsFlutterBinding.ensureInitialized() обязателен, если используем
// плагины (shared_preferences) ДО runApp().

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Загружаем сохранённый URL бэкенда.
  // Если пользователь менял URL ранее — подхватится он.
  // Если нет — остаётся дефолт http://127.0.0.1:8000.
  await ApiService.loadBaseUrl();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MultiProvider
    // Провайдеры доступны всему дереву виджетов.
    // create вызывается один раз при первом обращении.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PreferenceProvider()),
      ],

      //  Consumer<AuthProvider> ─
      // При изменении состояния аутентификации (вход/выход) весь
      // MaterialApp перестраивается. Это нужно, чтобы initialRoute
      // корректно выбирался: гость → '/', авторизованный → '/home'.
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return MaterialApp(
            title: 'Ресторан',
            debugShowCheckedModeBanner: false,

            // Тема Material 3
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,

              // Основные цвета
              primaryColor: const Color(0xFF1B4332),       // тёмно-зелёный
              scaffoldBackgroundColor: const Color(0xFFFBF7EC), // кремовый фон

              // Цветовая схема (генерируется из seed)
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1B4332),
              ),

              // AppBar
              appBarTheme: const AppBarTheme(
                elevation: 0,                              // без тени
                centerTitle: true,                         // заголовок по центру
                backgroundColor: Color(0xFF1B4332),
                foregroundColor: Colors.white,
              ),

              // Карточки
              // Применяется ко всем Card в приложении:
              //   • DishCard;
              //   • карточки заказов;
              //   • карточки статистики.
              cardTheme: CardThemeData(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias, // обрезает содержимое по скруглению
              ),

              // ElevatedButton
              // Скруглённые «pill»-кнопки.
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B4332),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),

              // Поля ввода
              // Белые заливки, скругления, без рамок (только при фокусе).
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 16),
              ),
            ),

            // Начальный маршрут
            // Авторизован → сразу хаб (не показывать онбординг повторно).
            // Гость → '/' (RoleScreen — выбор категории визита).
            initialRoute: auth.isAuthenticated ? '/home' : '/',

            // Маршруты

            routes: {
              '/': (_) => const RoleScreen(),
              '/home': (_) => const HomeScreen(),
              '/survey': (_) => const SurveyScreen(),
              '/cart': (_) => const CartScreen(),
              '/login': (_) => const LoginScreen(),
              '/register': (_) => const RegisterScreen(),
              '/profile': (_) => const ProfileScreen(),
              '/menu': (_) => const MenuScreen(),
              '/bar': (_) => const BarScreen(),
              '/orders': (_) => const OrdersHistoryScreen(),

              // Параметрические маршруты
              // Аргументы передаются через:
              //   Navigator.pushNamed(context, '/dish_detail', arguments: dish)
              //   → ModalRoute.of(ctx)!.settings.arguments as Dish

              '/dish_detail': (ctx) {
                final dish =
                ModalRoute.of(ctx)!.settings.arguments as Dish;
                return DishDetailScreen(dish: dish);
              },

              // /recommendations получает Map с тремя списками.
              // `as List?` + `?.cast<String>()` — безопасный парсинг:
              //   • если поле не передано → пустой список;
              //   • если пришёл List<dynamic> → приводим к List<String>.
              '/recommendations': (ctx) {
                final args =
                ModalRoute.of(ctx)!.settings.arguments as Map;
                return RecommendationsScreen(
                  tags: (args['tags'] as List?)?.cast<String>() ?? [],
                  allergies:
                  (args['allergies'] as List?)?.cast<String>() ?? [],
                  restrictions:
                  (args['restrictions'] as List?)?.cast<String>() ?? [],
                );
              },
            },
          );
        },
      ),
    );
  }
}