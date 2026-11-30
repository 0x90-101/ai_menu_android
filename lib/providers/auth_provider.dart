// Провайдер аутентификации.
//
// Отвечает за:
//   • хранение состояния входа (токен, email, дата рождения, userId);
//   • вызовы ApiService.login / ApiService.register;
//   • сохранение данных в SharedPreferences — чтобы пользователь
//     оставался в системе после перезапуска приложения;
//   • вычисление возраста и проверки 18+.
//
// Всё дерево виджетов подписано через MultiProvider + Consumer<AuthProvider>
// в main.dart — при изменении состояния (вход, выход) MaterialApp
// перестраивается (initialRoute и содержимое экранов).

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/auth_request.dart';

class AuthProvider extends ChangeNotifier {
  // Приватное состояние

  /// JWT-токен доступа. null — пользователь не авторизован.
  /// Передаётся в заголовке `Authorization: Bearer <token>`.
  String? _token;

  /// Email пользователя (он же логин).
  String? _email;

  /// Дата рождения в формате YYYY-MM-DD. Может быть null.
  String? _birthDate;

  /// Числовой ID пользователя (для связи заказов на сервере).
  int? _userId;

  /// Флаг «идёт запрос» — используется в Login/Register экранах,
  /// чтобы показать CircularProgressIndicator и блокировать кнопку.
  bool _isLoading = false;

  /// Флаг «пользователь авторизован» (есть токен).
  /// Дублирует `_token != null`, но удобнее для `context.watch`.
  bool _isAuthenticated = false;

  // Публичные геттеры (только для чтения)

  String? get token => _token;
  String? get email => _email;
  String? get birthDate => _birthDate;
  int? get userId => _userId;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;

  /// При создании провайдера сразу подгружаем сохранённое состояние.
  /// Если пользователь ранее входил — он останется в системе.
  AuthProvider() {
    _loadFromStorage();
  }

  // Восстановление состояния из SharedPreferences

  /// Читает сохранённые данные и обновляет поля.
  /// Вызывается один раз в конструкторе (при старте приложения).
  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    _email = prefs.getString('user_email');
    _birthDate = prefs.getString('user_birth_date');
    _userId = prefs.getInt('user_id');
    _isAuthenticated = _token != null; // есть токен → авторизован
    notifyListeners(); // перестраиваем MaterialApp
  }

  // Сохранение после успешного входа/регистрации

  /// Обновляет поля провайдера из AuthResponse и пишет в SharedPreferences.
  /// Вызывается внутри register() и login().
  Future<void> _saveToStorage(AuthResponse response) async {
    final prefs = await SharedPreferences.getInstance();

    // 1) Обновляем in-memory состояние
    _token = response.accessToken;
    _email = response.email;
    _birthDate = response.birthDate;
    _userId = int.tryParse(response.userId);
    _isAuthenticated = true;

    // 2) Сохраняем в постоянное хранилище
    await prefs.setString('auth_token', response.accessToken);
    await prefs.setString('user_email', response.email);
    if (response.birthDate != null) {
      // birthDate может быть null — тогда не сохраняем (иначе ключ с null)
      await prefs.setString('user_birth_date', response.birthDate!);
    }
    if (_userId != null) {
      // userId может не распарситься из строки — тогда не пишем
      await prefs.setInt('user_id', _userId!);
    }

    notifyListeners(); // сообщаем подписчикам (HomeScreen и т.д.)
  }

  // Очистка при выходе из аккаунта

  /// Удаляет все сохранённые данные и сбрасывает поля в null/false.
  /// Вызывается в logout() (кнопка «Выйти» в ProfileScreen).
  Future<void> _clearStorage() async {
    final prefs = await SharedPreferences.getInstance();

    // 1) Чистим SharedPreferences
    await prefs.remove('auth_token');
    await prefs.remove('user_email');
    await prefs.remove('user_birth_date');
    await prefs.remove('user_id');

    // 2) Сбрасываем in-memory состояние
    _token = null;
    _email = null;
    _birthDate = null;
    _userId = null;
    _isAuthenticated = false;

    notifyListeners(); // → MaterialApp перестроится, initialRoute = '/'
  }

  // Публичные методы: регистрация, вход, выход

  /// Регистрация нового пользователя.
  ///
  /// Возвращает true, если сервер подтвердил регистрацию и токен сохранён.
  /// При ошибке (сеть, 4xx, 5xx) — возвращает false, приложение показывает
  /// сообщение «Не удалось зарегистрироваться».
  Future<bool> register(String email, String password,
      {String? birthDate}) async {
    _isLoading = true;
    notifyListeners(); // → кнопка в RegisterScreen показывает спиннер
    try {
      final response = await ApiService.register(email, password,
          birthDate: birthDate);
      if (response.success) {
        await _saveToStorage(response);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Register error: $e');
      return false;
    } finally {
      // finally — чтобы isLoading сбросился даже при исключении
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Вход существующего пользователя.
  /// Аналогично register(): true — успех, false — неверные данные / сеть.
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
      debugPrint('Login error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Выход из аккаунта — просто очищает сохранённые данные.
  /// Навигация обрабатывается в ProfileScreen (pushNamedAndRemoveUntil('/')).
  Future<void> logout() async {
    await _clearStorage();
  }

  // Вычисляемые свойства

  /// Возраст пользователя, вычисленный из _birthDate.
  /// null, если birthDate отсутствует или невалиден.
  ///
  /// Геттер — потому что возраст меняется каждый год, хранить его
  /// в поле было бы неправильно.
  int? get age {
    if (_birthDate == null) return null;
    final birth = DateTime.tryParse(_birthDate!);
    if (birth == null) return null;
    final today = DateTime.now();
    int age = today.year - birth.year;
    // Если ДР в этом году ещё не наступил — вычитаем 1
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--;
    }
    return age;
  }

  /// Может ли пользователь заказывать алкоголь (18+).
  /// false, если возраст неизвестен — безопасное значение по умолчанию.
  bool get canOrderAlcohol => (age ?? 0) >= 18;
}