import 'package:flutter/foundation.dart' show kDebugMode;
// Сервис API — единая точка всех HTTP-запросов к бэкенду.
// Что делает:
//   • хранит baseUrl (можно менять через setBaseUrl);
//   • авторизация: register, login, registerGuest;
//   • меню: getAllDishes, getCategories, getAllDrinks;
//   • рекомендации: getRecommendations;
//   • заказы: createOrder, getOrderDetails, getUserOrders, updateGuestOrder;
//   • оплата: getPaymentQrCode, payOrder;
//   • отзывы: submitReview.

import 'dart:convert'; // jsonEncode/jsonDecode
import 'package:http/http.dart' as http; // GET/POST/PUT
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dish.dart';
import '../models/recommendation_request.dart';
import '../models/auth_request.dart';
import '../models/cart_item.dart';

class RecommendationException implements Exception {
  final String message;
  const RecommendationException(this.message);
}

class ApiService {
  static String _baseUrl = '';
  static String get baseUrl => _baseUrl;

  static String? mediaUrl(String? value) {
    // Пустой URL означает, что у блюда нет изображения.
    if (value == null || value.isEmpty) {
      return null;
    }
    // Полный URL можно использовать напрямую.
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    // Для относительного пути добавляем адрес backend, например:
    // /static/uploads/dishes/a.png → http://10.0.2.2:8000/static/uploads/dishes/a.png
    return '$_baseUrl/${value.replaceFirst(RegExp(r'^/+'), '')}';
  }

  static Future<List<Map<String, String>>> getAllergies() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/allergies'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode != 200) {
      throw Exception('Не удалось загрузить справочник аллергий');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! List) {
      return const [];
    }
    return data
        .whereType<Map>()
        .map(
          (item) => {
            'id': item['id'].toString(),
            'name': item['name']?.toString() ?? '',
            'description': item['description']?.toString() ?? '',
          },
        )
        .where((item) => item['name']!.isNotEmpty)
        .toList();
  }

  static Future<void> loadBaseUrl() async {
    const configured = String.fromEnvironment('API_BASE_URL');
    final prefs = await SharedPreferences.getInstance();
    // Do not reuse the previous build's hardcoded public tunnel.
    final url =
        configured.isNotEmpty
            ? configured
            : prefs.getString('restaurant_api_url') ?? '';
    if (url.isNotEmpty && (kDebugMode || url != 'http://10.0.2.2:8000')) {
      await setBaseUrl(url);
    }
  }

  static Future<void> setBaseUrl(String url) async {
    final value = url.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'http' &&
            !(kDebugMode && value == 'http://10.0.2.2:8000')) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException('Укажите HTTPS-адрес сервера');
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('restaurant_api_url') != value) {
      await prefs.remove('auth_token');
      await prefs.setString('restaurant_api_url', value);
    }
    _baseUrl = value;
  }

  // Рекомендации

  /// POST /recommendations
  /// Отправляет предпочтения, получает список блюд.

  static Future<List<Dish>> getRecommendations({
    required List<String> tags,
    required List<String> allergies,
    required List<String> restrictions,
  }) async {
    final request = RecommendationRequest(
      tags: tags,
      allergies: allergies,
      restrictions: restrictions,
    );

    final response = await http
        .post(
          Uri.parse('$baseUrl/recommendations'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(request.toJson()),
        )
        .timeout(const Duration(seconds: 90));

    if (response.statusCode != 200) {
      if (response.statusCode == 503 &&
          utf8
              .decode(response.bodyBytes, allowMalformed: true)
              .contains('GigaChat не настроен на сервере')) {
        throw const RecommendationException('GigaChat не настроен на сервере.');
      }
      throw const RecommendationException(
        'Сервис рекомендаций временно недоступен.',
      );
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final items = data['items'] as List;
    return items
        .map((item) {
          if (item is! Map) {
            throw const RecommendationException(
              'Некорректное блюдо в ответе сервера.',
            );
          }
          final dish = Dish.fromJson(Map<String, dynamic>.from(item));
          if (dish.id <= 0 || !dish.price.isFinite || dish.price < 0) {
            throw const RecommendationException(
              'Обновите сервер рекомендаций.',
            );
          }
          return dish;
        })
        .where((dish) => dish.isAvailable)
        .toList();
  }

  // Меню

  /// GET /admin/dishes — полный список блюд.
  /// Используется в MenuScreen, BarScreen (фильтр по categoryName == 'Бар')
  static Future<List<Dish>> getAllDishes() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/dishes'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final List<dynamic> data =
          decoded is List
              ? decoded
              : (decoded is Map && decoded['dishes'] is List
                  ? decoded['dishes'] as List
                  : const []);
      return data.map((json) => Dish.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load dishes: ${response.statusCode}');
    }
  }

  // Аутентификация

  /// POST /auth/register — регистрация пользователя.
  /// При 200 — AuthResponse (токен + userId).

  static Future<AuthResponse> register(
    String email,
    String password, {
    String? birthDate,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'birth_date': birthDate,
      }),
    );
    if (response.statusCode == 200) {
      return AuthResponse.fromJson(jsonDecode(response.body));
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? 'Registration failed');
    }
  }

  /// POST /auth/login — вход.

  static Future<AuthResponse> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode == 200) {
      return AuthResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Login failed: ${response.statusCode}');
    }
  }

  /// PUT /user/profile — обновление даты рождения.
  /// Используется, если пользователь залогинен и меняет дату в профиле.
  /// Сейчас в UI не вызывается, но готово к использованию.
  static Future<bool> updateBirthDate(String birthDate, String token) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/user/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'birth_date': birthDate}),
    );
    return response.statusCode == 200;
  }

  /// POST /mobile/guest/register — регистрация гостя без аккаунта.
  /// Возвращает Map с данными гостя (guest_id, db_order_id и т.д.).
  /// Используется в сценарии «гость за столиком».
  static Future<Map<String, dynamic>> registerGuest(
    GuestRegisterRequest request,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/mobile/guest/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(request.toJson()),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? 'Guest registration failed');
    }
  }

  // Категории и напитки

  /// GET /admin/categories — список категорий.

  static Future<List<dynamic>> getCategories() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/categories'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load categories');
  }

  /// GET /admin/bar-items — напитки бара отдельным эндпоинтом.
  /// Сейчас BarScreen использует getAllDishes + фильтр по категории.

  static Future<List<dynamic>> getAllDrinks() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/mobile/menu/drinks'),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Ошибка загрузки бара: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);

    if (data['success'] != true || data['drinks'] is! List) {
      throw Exception('Некорректный ответ сервера');
    }

    return data['drinks'] as List<dynamic>;
  }
  // Заказы

  /// GET /orders/ — история заказов авторизованного пользователя.
  /// Сейчас в UI не используется (OrderProvider хранит заказы в памяти).
  /// Пригодится для «синхронизации истории» после логина.
  static Future<List<dynamic>> getUserOrders(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/orders/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load orders: ${response.statusCode}');
  }

  /// POST /orders/ — создание заказа (только для авторизованных).
  ///
  /// Из items берём только dish.id — это упрощение.
  /// Если сервер должен учитывать количество, надо отправлять:
  ///   [{dish_id: 1, quantity: 2}, …]
  /// или dish_ids: [1, 1, 3] (id повторяется по количеству).
  /// Сейчас шлём уникальные id — сервер сам решает, как обрабатывать.
  /// Возвращает Map с реальным ID заказа (db_order_id).
  static Future<Map<String, dynamic>> createOrder({
    required List<CartItem> items,
    required int tableNumber,
    String? token,
    int? userId,
  }) async {
    final dishIds = <int>[];
    final barItemIds = <int>[];
    final expectedItems = <Map<String, dynamic>>[];

    for (final item in items) {
      final dish = item.dish;

      if (item.quantity <= 0) {
        throw Exception('Некорректное количество');
      }

      final isBar = dish.categoryName == 'Бар';

      if (isBar) {
        if (dish.id >= 0) {
          throw Exception('Обновите меню бара перед заказом');
        }

        barItemIds.addAll(List<int>.filled(item.quantity, dish.id.abs()));
      } else {
        if (dish.id <= 0) {
          throw Exception('Некорректный ID блюда');
        }

        dishIds.addAll(List<int>.filled(item.quantity, dish.id));
      }

      expectedItems.add({
        'kind': isBar ? 'bar' : 'dish',
        'id': dish.id.abs(),
        'name': dish.name,
        'price': dish.price,
      });
    }

    final response = await http
        .post(
          Uri.parse('$_baseUrl/orders/'),

          headers: {
            'Content-Type': 'application/json',

            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },

          body: jsonEncode({
            if (userId != null) 'user_id': userId,

            'table_number': tableNumber,
            'dish_ids': dishIds,
            'bar_item_ids': barItemIds,
            'expected_items': expectedItems,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final data = jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode != 200) {
      throw Exception(
        data is Map
            ? data['detail'] ?? 'Ошибка сервера'
            : 'Ошибка оформления заказа',
      );
    }

    if (data is! Map || data['success'] != true) {
      throw Exception('Заказ не подтверждён сервером');
    }

    final orderId = int.tryParse(data['db_order_id'].toString());

    if (orderId == null) {
      throw Exception('Сервер не вернул ID заказа');
    }

    return {...Map<String, dynamic>.from(data), 'id': orderId};
  }

  /// POST /mobile/guest/order/update — обновление гостевого заказа.
  /// Используется, когда гость (без аккаунта) добавляет новые блюда
  /// к существующему заказу. Сейчас в UI не задействован.
  static Future<void> updateGuestOrder({
    required int orderId,
    required List<int> dishIds,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/mobile/guest/order/update'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'order_id': orderId, 'dish_ids': dishIds}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update guest order');
    }
  }

  /// GET /orders/{id} — детали заказа.
  /// Возвращает статус, сумму, состав — используется в OrderProvider
  /// для refreshOrderStatus (когда нужно обновить статус с сервера).
  static Future<Map<String, dynamic>> getOrderDetails(
    int orderId,
    String token,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/orders/$orderId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load order details');
  }

  //  Оплата

  /// GET /payments/qr/{id} — QR-код для оплаты.
  /// Возвращает строку (base64 картинки или URL).
  static Future<String> getPaymentQrCode(int orderId, String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/payments/qr/$orderId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['qr_code'];
    }
    throw Exception('Failed to get QR code');
  }

  /// POST /payments/pay — подтверждение оплаты.
  /// true = оплачено, false = сервер вернул не 200.
  static Future<bool> payOrder(int orderId, String token) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/payments/pay'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'order_id': orderId}),
    );
    return response.statusCode == 200;
  }

  // Отзывы

  /// POST /reviews/ — отправка отзыва о заказе.
  /// Вызывается из OrdersHistoryScreen._submitReview().
  /// Требует авторизации (Bearer token).
  static Future<void> submitReview(
    int orderId,
    int rating,
    String comment,
    String token,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/reviews/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'order_id': orderId,
        'rating': rating,
        'comment': comment,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to submit review');
    }
  }
}
