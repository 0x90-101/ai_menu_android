//Модели для запросов/ответов аутентификации

/// Модель ответа аутентификации (возвращается сервером после успешного входа/регистрации)
class AuthResponse {
  /// Флаг успешности операции (true - успех, false - ошибка)
  final bool success;

  /// Уникальный идентификатор пользователя
  final String userId;

  /// Электронная почта пользователя
  final String email;

  /// Дата рождения пользователя (опционально, формат YYYY-MM-DD)
  final String? birthDate;

  /// Токен доступа (JWT) для авторизации последующих запросов
  final String accessToken;

  /// Тип токена (обычно "bearer")
  final String tokenType;

  /// Конструктор модели ответа аутентификации
  AuthResponse({
    required this.success,
    required this.userId,
    required this.email,
    this.birthDate,
    required this.accessToken,
    required this.tokenType,
  });

  /// Фабричный конструктор для создания объекта из JSON (ответ сервера)
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] ?? false,                    // По умолчанию false
      userId: json['user_id']?.toString() ?? '',            // Преобразуем в строку, если пришло число
      email: json['email'] ?? '',                           // По умолчанию пустая строка
      birthDate: json['birth_date'],                        // Может быть null
      accessToken: json['access_token'] ?? '',              // По умолчанию пустая строка
      tokenType: json['token_type'] ?? 'bearer',            // По умолчанию "bearer"
    );
  }
}

/// Модель запроса регистрации нового пользователя
class RegisterRequest {
  /// Электронная почта пользователя
  final String email;

  /// Пароль пользователя
  final String password;

  /// Дата рождения (опционально, формат YYYY-MM-DD)
  final String? birthDate;

  /// Конструктор запроса регистрации
  RegisterRequest({
    required this.email,
    required this.password,
    this.birthDate,
  });

  /// Преобразование в JSON для отправки на сервер
  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
    'birth_date': birthDate,  // Поле может быть null (не отправится)
  };
}

/// Модель запроса входа пользователя
class LoginRequest {
  /// Электронная почта пользователя
  final String email;

  /// Пароль пользователя
  final String password;

  /// Конструктор запроса входа
  LoginRequest({required this.email, required this.password});

  /// Преобразование в JSON для отправки на сервер
  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
  };
}

/// Модель данных для регистрации гостя (без создания аккаунта)
/// Используется для персонализации рекомендаций и оформления заказа
class GuestRegisterRequest {
  /// Категория предпочтений (например: "Вегетарианец", "Любитель мяса")
  final String category;

  /// Список аллергий пользователя
  final List<String> allergies;

  /// Список диетических ограничений
  final List<String> restrictions;

  /// Список предпочтений (любимые блюда, вкусы)
  final List<String> preferences;

  /// Номер стола в ресторане
  final int tableNumber;

  /// Дата рождения (опционально, для возрастных рекомендаций)
  final String? birthDate;

  /// Конструктор запроса регистрации гостя
  GuestRegisterRequest({
    required this.category,
    required this.allergies,
    required this.restrictions,
    required this.preferences,
    required this.tableNumber,
    this.birthDate,
  });

  /// Преобразование в JSON для отправки на сервер
  Map<String, dynamic> toJson() => {
    'category': category,
    'allergies': allergies,
    'restrictions': restrictions,
    'preferences': preferences,
    'table_number': tableNumber,
    'birth_date': birthDate,
  };
}