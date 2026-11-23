// Класс для всех HTTP-запросов к бэкенду: получение блюд, рекомендаций,
// регистрация/вход, создание заказа, регистрация гостя и т.д.

// Импорт пакета для кодирования/декодирования JSON
import 'dart:convert';
// Импорт пакета для HTTP-запросов
import 'package:http/http.dart' as http;
// Импорт модели блюда
import '../models/dish.dart';
// Импорт модели запроса рекомендаций
import '../models/recommendation_request.dart';
// Импорт моделей аутентификации (AuthResponse, RegisterRequest, LoginRequest, GuestRegisterRequest)
import '../models/auth_request.dart';
// Импорт модели позиции корзины
import '../models/cart_item.dart';
// Импорт для работы с локальным хранилищем (URL сервера)
import 'package:shared_preferences/shared_preferences.dart';

// Класс для работы с API-запросами к серверу
// Содержит статические методы
class ApiService {
  // Базовый URL сервера (по умолчанию локальный, но может быть изменён пользователем)
  static String _baseUrl = 'http://127.0.0.1:8000';

  // Геттер для доступа к текущему базовому URL (только чтение)
  static String get baseUrl => _baseUrl;

  // Загрузка сохранённого URL из SharedPreferences при инициализации
  // Этот метод нужно вызвать один раз в main() до выполнения любых запросов
  static Future<void> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('server_url');
    if (saved != null && saved.isNotEmpty) {
      _baseUrl = saved;
    }
  }

  // Сохранение нового URL в SharedPreferences и обновление текущего значения
  static Future<void> setBaseUrl(String url) async {
    _baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', url);
  }

  /// Метод для получения рекомендаций блюд на основе предпочтений пользователя
  /// Параметры:
  ///   tags - список предпочитаемых тегов (например, ["острое", "диетическое"])
  ///   allergies - список аллергий (исключаются блюда с этими аллергенами)
  ///   restrictions - список диетических ограничений (например, "веганство")
  /// Возвращает: Future<List<Dish>> список рекомендованных блюд
  /// Выбрасывает исключение при ошибке HTTP или парсинга
  static Future<List<Dish>> getRecommendations({
    required List<String> tags,
    required List<String> allergies,
    required List<String> restrictions,
  }) async {
    // Формируем тело запроса из модели RecommendationRequest
    final request = RecommendationRequest(
      tags: tags,
      allergies: allergies,
      restrictions: restrictions,
    );

    // Отправляем POST-запрос на эндпоинт /recommendations
    final response = await http.post(
      Uri.parse('$baseUrl/recommendations'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(request.toJson()),
    );

    // Отладочный вывод в консоль (помогает при отладке)
    print(' getRecommendations status: ${response.statusCode}, body: ${response.body}');

    if (response.statusCode == 200) {
      // Парсим JSON-ответ
      final data = jsonDecode(response.body);
      final items = data['items'] as List;
      // Преобразуем каждый элемент в объект Dish
      return items.map((item) => Dish.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load recommendations: ${response.statusCode}');
    }
  }

  /// Метод для получения всех блюд из меню (админский эндпоинт)
  /// Возвращает: Future<List<Dish>> полный список блюд
  static Future<List<Dish>> getAllDishes() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/dishes'),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Dish.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load dishes: ${response.statusCode}');
    }
  }

  /// Регистрация нового пользователя
  /// Параметры:
  ///   email - электронная почта
  ///   password - пароль
  ///   birthDate - опциональная дата рождения в формате YYYY-MM-DD
  /// Возвращает: Future<AuthResponse> объект с токеном, userId и другой информацией
  static Future<AuthResponse> register(String email, String password, {String? birthDate}) async {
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

  /// Вход пользователя в систему
  /// Параметры: email, password
  /// Возвращает: Future<AuthResponse> объект с токеном доступа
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

  /// Обновление даты рождения пользователя (требует токен авторизации)
  /// Параметры: birthDate - новая дата рождения, token - JWT токен
  static Future<bool> updateBirthDate(String birthDate, String token) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/user/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'birth_date': birthDate}),
    );

    if (response.statusCode == 200) {
      return true;
    } else {
      throw Exception('Failed to update birth date: ${response.statusCode}');
    }
  }

  /// Регистрация гостя (без создания полноценного аккаунта)
  /// Используется для персонализации рекомендаций и создания заказа
  /// Параметры: request - объект GuestRegisterRequest
  /// Возвращает: Map<String, dynamic> с данными гостя (например, guest_id)
  static Future<Map<String, dynamic>> registerGuest(GuestRegisterRequest request) async {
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

  /// Получение списка категорий блюд (админский эндпоинт)
  static Future<List<dynamic>> getCategories() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/categories'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load categories');
    }
  }

  /// Получение всех напитков (барная карта) - админский эндпоинт
  static Future<List<dynamic>> getAllDrinks() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/bar-items'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load drinks');
    }
  }

  /// Получение истории заказов авторизованного пользователя
  /// Параметры: token - JWT токен пользователя
  /// Возвращает: List<dynamic> список заказов в JSON-формате
  static Future<List<dynamic>> getUserOrders(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/orders/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load orders: ${response.statusCode}');
    }
  }

  /// Создание заказа для авторизованного пользователя
  /// Параметры:
  ///   items - список позиций в корзине (CartItem)
  ///   tableNumber - номер стола
  ///   token - JWT токен пользователя
  ///   userId - ID пользователя
  /// Возвращает: Map<String, dynamic> с данными созданного заказа (включая orderId)
  static Future<Map<String, dynamic>> createOrder({
    required List<CartItem> items,
    required int tableNumber,
    required String token,
    required int userId,
  }) async {
    // Извлекаем ID блюд из позиций корзины
    final dishIds = items.map((item) => item.dish.id).toList();
    final response = await http.post(
      Uri.parse('$_baseUrl/orders/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'user_id': userId,
        'table_number': tableNumber,
        'dish_ids': dishIds,
      }),
    );
    if (response.statusCode != 200) throw Exception('Failed to create order');
    final Map<String, dynamic> data = jsonDecode(response.body);
    print('createOrder response: $data');
    // Ожидаем поле db_order_id - числовой ID заказа в базе данных
    final orderId = data['db_order_id'] as int?;
    if (orderId == null) throw Exception('Order ID not found in response');
    return {'id': orderId, ...data};
  }

  /// Обновление заказа гостя (добавление новых блюд)
  /// Параметры:
  ///   orderId - ID существующего заказа гостя
  ///   dishIds - список ID добавляемых блюд
  static Future<void> updateGuestOrder({
    required int orderId,
    required List<int> dishIds,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/mobile/guest/order/update'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'order_id': orderId,
        'dish_ids': dishIds,
      }),
    );
    print('updateGuestOrder response: ${response.statusCode}, body: ${response.body}');
    if (response.statusCode != 200) {
      throw Exception('Failed to update guest order: ${response.statusCode}');
    }
  }

  /// Получение деталей конкретного заказа (требует токен)
  /// Параметры:
  ///   orderId - ID заказа
  ///   token - JWT токен пользователя
  static Future<Map<String, dynamic>> getOrderDetails(int orderId, String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/orders/$orderId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load order details');
    }
  }

  /// Получение QR-кода для оплаты заказа
  /// Параметры:
  ///   orderId - ID заказа
  ///   token - JWT токен пользователя
  /// Возвращает: String - данные QR-кода (например, ссылка или base64)
  static Future<String> getPaymentQrCode(int orderId, String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/payments/qr/$orderId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['qr_code'];
    } else {
      throw Exception('Failed to get QR code');
    }
  }

  /// Выполнение оплаты заказа
  /// Параметры:
  ///   orderId - ID заказа
  ///   token - JWT токен пользователя
  /// Возвращает: true при успешной оплате, иначе выбрасывает исключение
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

  /// Отправка отзыва о заказе
  /// Параметры:
  ///   orderId - ID заказа
  ///   rating - оценка (например, от 1 до 5)
  ///   comment - текст отзыва
  ///   token - JWT токен пользователя
  static Future<void> submitReview(int orderId, int rating, String comment, String token) async {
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
    if (response.statusCode != 200) throw Exception('Failed to submit review');
  }
}