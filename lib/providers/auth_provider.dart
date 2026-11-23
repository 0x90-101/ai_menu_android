// Управление состоянием аутентификации
// Импорт пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт для работы с локальным хранилищем (SharedPreferences)
import 'package:shared_preferences/shared_preferences.dart';
// Импорт сервиса для API-запросов
import '../services/api_service.dart';
// Импорт моделей аутентификации (включая AuthResponse, RegisterRequest, LoginRequest)
import '../models/auth_request.dart';

// Провайдер аутентификации, расширяющий ChangeNotifier для уведомления виджетов об изменениях
class AuthProvider extends ChangeNotifier {
  // Приватные поля состояния аутентификации
  String? _token;           // Токен доступа (JWT)
  String? _email;           // Email пользователя
  String? _birthDate;       // Дата рождения в формате YYYY-MM-DD
  int? _userId;             // ID пользователя (числовой)
  bool _isLoading = false;  // Флаг загрузки (выполняется запрос к API)
  bool _isAuthenticated = false; // Флаг авторизации (true - пользователь вошёл)

  // Геттеры для доступа к приватным полям извне (только для чтения)
  String? get token => _token;
  String? get email => _email;
  String? get birthDate => _birthDate;
  int? get userId => _userId;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;

  // Конструктор провайдера
  AuthProvider() {
    // При создании загружаем сохранённые данные из локального хранилища
    _loadFromStorage();
  }

  // Приватный метод: загрузка данных из SharedPreferences
  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    _email = prefs.getString('user_email');
    _birthDate = prefs.getString('user_birth_date');
    _userId = prefs.getInt('user_id');
    _isAuthenticated = _token != null; // Авторизован, если токен есть
    notifyListeners(); // Уведомляем подписчиков (виджеты обновятся)
  }

  // Приватный метод: сохранение данных после успешной аутентификации
  Future<void> _saveToStorage(AuthResponse response) async {
    final prefs = await SharedPreferences.getInstance();
    // Обновляем поля провайдера
    _token = response.accessToken;
    _email = response.email;
    _birthDate = response.birthDate;
    _userId = int.tryParse(response.userId);
    _isAuthenticated = true;
    // Сохраняем в постоянное хранилище
    await prefs.setString('auth_token', response.accessToken);
    await prefs.setString('user_email', response.email);
    if (response.birthDate != null) {
      await prefs.setString('user_birth_date', response.birthDate!);
    }
    if (_userId != null) {
      await prefs.setInt('user_id', _userId!);
    }
    notifyListeners(); // Уведомляем об изменении состояния
  }

  // Приватный метод: очистка данных при выходе из аккаунта
  Future<void> _clearStorage() async {
    final prefs = await SharedPreferences.getInstance();
    // Удаляем ключи из хранилища
    await prefs.remove('auth_token');
    await prefs.remove('user_email');
    await prefs.remove('user_birth_date');
    await prefs.remove('user_id');
    // Сбрасываем состояние провайдера
    _token = null;
    _email = null;
    _birthDate = null;
    _userId = null;
    _isAuthenticated = false;
    notifyListeners(); // Уведомляем об изменении
  }

  // Публичный метод: регистрация нового пользователя
  // Принимает email, пароль и опционально дату рождения
  Future<bool> register(String email, String password, {String? birthDate}) async {
    _isLoading = true;    // Включаем индикатор загрузки
    notifyListeners();

    try {
      // Вызываем API регистрации
      final response = await ApiService.register(email, password, birthDate: birthDate);
      if (response.success) {
        // Если регистрация успешна, сохраняем данные
        await _saveToStorage(response);
        return true;
      }
      return false;
    } catch (e) {
      print('Register error: $e');
      return false;
    } finally {
      _isLoading = false; // В любом случае выключаем загрузку
      notifyListeners();
    }
  }

  // Публичный метод: вход существующего пользователя
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.login(email, password);
      if (response.success) {
        await _saveToStorage(response);
        return true;
      }
      return false;
    } catch (e) {
      print('Login error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Публичный метод: выход из аккаунта
  Future<void> logout() async {
    await _clearStorage(); // Очищаем все данные
  }

  // Геттер: возраст пользователя (вычисляется из даты рождения)
  int? get age {
    if (_birthDate == null) return null;
    final birth = DateTime.tryParse(_birthDate!);
    if (birth == null) return null;
    final today = DateTime.now();
    int age = today.year - birth.year;
    // Корректировка, если день рождения ещё не наступил в этом году
    if (today.month < birth.month || (today.month == birth.month && today.day < birth.day)) age--;
    return age;
  }

  // Геттер: может ли пользователь заказывать алкоголь (возраст 18+)
  bool get canOrderAlcohol => (age ?? 0) >= 18;
}