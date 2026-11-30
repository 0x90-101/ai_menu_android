// Модели для аутентификации и регистрации.
//
// Содержит:
//   User               — профиль пользователя (приходит с сервера)
//   AuthResponse       — ответ сервера после login / register
//   RegisterRequest    — тело запроса POST /auth/register
//   LoginRequest       — тело запроса POST /auth/login
//   GuestRegisterRequest — тело запроса POST /mobile/guest/register
//                          (гость без аккаунта — для столика в ресторане)

/// Профиль пользователя.
///
/// Используется, когда сервер возвращает данные о пользователе
/// (например, при запросе профиля). Для аутентификации сам по себе
/// не нужен — там используется [AuthResponse].
class User {
  /// Уникальный ID пользователя (выдаёт сервер при регистрации).
  final int id;

  /// Email — он же логин.
  final String email;

  /// Дата рождения в формате YYYY-MM-DD (может быть null).
  /// Нужна для:
  ///   • вычисления возраста ([age]);
  ///   • проверки 18+ (алкоголь в баре);
  ///   • возрастных рекомендаций.
  final String? birthDate;

  /// Тип диеты (например: 'Вегетарианство', 'ПП', 'Сыроедение').
  /// Может быть null, если пользователь не заполнил анкету.
  final String? dietType;

  /// Предпочитаемый стиль приёма пищи
  /// ('Быстрое питание', 'Романтический ужин', 'Дружеская вечеринка').
  final String? mealStyle;

  User({
    required this.id,
    required this.email,
    this.birthDate,
    this.dietType,
    this.mealStyle,
  });

  /// Создание [User] из JSON-ответа сервера.
  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    email: json['email'],
    birthDate: json['birth_date'],
    dietType: json['diet_type'],
    mealStyle: json['meal_style'],
  );

  /// Вычисляемый возраст (в годах) на основе [birthDate].
  ///
  /// Возвращает null, если [birthDate] нет или формат невалидный.
  /// Логика: разница в годах минус 1, если день рождения ещё не наступил.
  int? get age {
    if (birthDate == null) return null;
    final birth = DateTime.tryParse(birthDate!);
    if (birth == null) return null;
    final today = DateTime.now();
    int age = today.year - birth.year;
    // Корректировка: если месяц/день рождения ещё не наступил в этом году
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--;
    }
    return age;
  }
}

/// Ответ сервера на успешный login или register.
///
/// Именно из этого объекта `AuthProvider` берёт токен и сохраняет
/// его в `SharedPreferences`, чтобы пользователь оставался в системе
/// после перезапуска приложения.
class AuthResponse {
  /// true — операция успешна, false — ошибка.
  final bool success;

  /// ID пользователя (сервер может отдать числом или строкой —
  /// приводим к строке для единообразия).
  final String userId;

  /// Email пользователя.
  final String email;

  /// Дата рождения (может отсутствовать, если не передавалась).
  final String? birthDate;

  /// JWT-токен для авторизации последующих запросов.
  /// Хранится в AuthProvider и передаётся в заголовке `Authorization: Bearer …`.
  final String accessToken;

  /// Тип токена — обычно 'bearer'.
  final String tokenType;

  AuthResponse({
    required this.success,
    required this.userId,
    required this.email,
    this.birthDate,
    required this.accessToken,
    required this.tokenType,
  });

  /// Парсинг ответа сервера.
  ///
  /// Все поля опциональны на уровне JSON: если сервер что-то не прислал —
  /// подставляем безопасные значения по умолчанию (false, '', 'bearer').
  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
    success: json['success'] ?? false,
    // user_id может прийти как int — приводим к строке, чтобы не падать
    userId: json['user_id']?.toString() ?? '',
    email: json['email'] ?? '',
    birthDate: json['birth_date'],
    accessToken: json['access_token'] ?? '',
    tokenType: json['token_type'] ?? 'bearer',
  );
}

/// Тело запроса на регистрацию (POST /auth/register).
///
/// Минимальный набор, который принимает сервер.
/// Если бэкенд поддерживает расширенные поля (аллергии, диета),
/// сюда можно добавить `allergies`, `diet_type`, `meal_style`
/// — тогда регистрация сразу заполнит анкету.
class RegisterRequest {
  final String email;
  final String password;

  /// Необязательная дата рождения (YYYY-MM-DD).
  final String? birthDate;

  RegisterRequest({
    required this.email,
    required this.password,
    this.birthDate,
  });

  /// Преобразование в JSON для отправки.
  /// `birth_date: null` в jsonEncode просто не отправится,
  /// поэтому сервер получит его как отсутствующее поле.
  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
    'birth_date': birthDate,
  };
}

/// Тело запроса на вход (POST /auth/login).
class LoginRequest {
  final String email;
  final String password;

  LoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

/// Тело запроса на регистрацию гостя (POST /mobile/guest/register).
///
/// Используется, когда пользователь НЕ создаёт аккаунт, а просто
/// садится за столик и хочет персонализированные рекомендации
/// + оформление заказа. Сервер по этому запросу создаёт временного
/// «гостя» и привязывает к нему заказ и анкету.
class GuestRegisterRequest {
  /// Категория визита ('Завтрак', 'Обед', 'Ужин', …).
  final String category;

  /// Аллергии гостя (например: ['Орехи', 'Молоко']).
  final List<String> allergies;

  /// Диетические ограничения (например: ['Вегетарианство']).
  final List<String> restrictions;

  /// Вкусовые предпочтения (например: ['острое', 'без сахара']).
  final List<String> preferences;

  /// Номер столика, за которым сидит гость.
  final int tableNumber;

  /// Опциональная дата рождения.
  final String? birthDate;

  GuestRegisterRequest({
    required this.category,
    required this.allergies,
    required this.restrictions,
    required this.preferences,
    required this.tableNumber,
    this.birthDate,
  });

  Map<String, dynamic> toJson() => {
    'category': category,
    'allergies': allergies,
    'restrictions': restrictions,
    'preferences': preferences,
    'table_number': tableNumber,
    'birth_date': birthDate,
  };
}