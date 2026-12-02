import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/cart_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/order_provider.dart';
import 'providers/preference_provider.dart';

import 'services/api_service.dart';

import 'screens/role_screen.dart';
import 'screens/survey_screen.dart';
import 'screens/recommendations_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/bar_screen.dart';
import 'screens/orders_history_screen.dart';
import 'screens/dish_detail_screen.dart';

import 'models/dish.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ApiService.loadBaseUrl();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final Future<SharedPreferences> _storage;

  @override
  void initState() {
    super.initState();

    _storage = SharedPreferences.getInstance();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: _storage,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text(
                  'Не удалось загрузить настройки',
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: Color(0xFF174B38),
              body: Center(
                child: CircularProgressIndicator(
                  color: Color(0xFFFFD35A),
                ),
              ),
            ),
          );
        }

        final storage = snapshot.data!;

        return MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AuthProvider(storage),
            ),

            ChangeNotifierProvider(
              create: (_) => CartProvider(),
            ),

            ChangeNotifierProvider(
              create: (_) => OrderProvider(),
            ),

            ChangeNotifierProvider(
              create: (context) => PreferenceProvider(
                storage,
                context.read<AuthProvider>(),
              ),
            ),
          ],

          child: Consumer<AuthProvider>(
            builder: (context, auth, _) {
              return MaterialApp(
                title: 'Ресторан',
                debugShowCheckedModeBanner: false,

                theme: ThemeData(
                  useMaterial3: true,
                  brightness: Brightness.light,

                  primaryColor:
                  const Color(0xFF1B4332),

                  scaffoldBackgroundColor:
                  const Color(0xFFFBF7EC),

                  colorScheme: ColorScheme.fromSeed(
                    seedColor:
                    const Color(0xFF1B4332),
                  ),

                  appBarTheme: const AppBarTheme(
                    elevation: 0,
                    centerTitle: true,
                    backgroundColor:
                    Color(0xFF1B4332),
                    foregroundColor: Colors.white,
                  ),

                  cardTheme: CardThemeData(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(18),
                    ),
                    clipBehavior: Clip.antiAlias,
                  ),

                  elevatedButtonTheme:
                  ElevatedButtonThemeData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      const Color(0xFF1B4332),
                      foregroundColor: Colors.white,

                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),

                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(30),
                      ),
                    ),
                  ),

                  inputDecorationTheme:
                  InputDecorationTheme(
                    filled: true,
                    fillColor: Colors.white,

                    border: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),

                    contentPadding:
                    const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),

                initialRoute:
                auth.isAuthenticated
                    ? '/home'
                    : '/',

                routes: {
                  '/': (_) => const RoleScreen(),

                  '/home': (_) =>
                  const HomeScreen(),

                  '/survey': (_) =>
                  const SurveyScreen(),

                  '/cart': (_) =>
                  const CartScreen(),

                  '/login': (_) =>
                  const LoginScreen(),

                  '/register': (_) =>
                  const RegisterScreen(),

                  '/profile': (_) =>
                  const ProfileScreen(),

                  '/menu': (_) =>
                  const MenuScreen(),

                  '/bar': (_) =>
                  const BarScreen(),

                  '/orders': (_) =>
                  const OrdersHistoryScreen(),

                  '/dish_detail': (ctx) {
                    final dish =
                    ModalRoute.of(ctx)!
                        .settings.arguments as Dish;

                    return DishDetailScreen(
                      dish: dish,
                    );
                  },

                  '/recommendations': (ctx) {
                    final args =
                    ModalRoute.of(ctx)!
                        .settings.arguments as Map;

                    return RecommendationsScreen(
                      tags: (args['tags'] as List?)
                          ?.cast<String>() ??
                          [],

                      allergies:
                      (args['allergies'] as List?)
                          ?.cast<String>() ??
                          [],

                      restrictions:
                      (args['restrictions'] as List?)
                          ?.cast<String>() ??
                          [],
                    );
                  },
                },
              );
            },
          ),
        );
      },
    );
  }
}