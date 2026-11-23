// Класс, представляющий пользователя системы
class User {
  // Уникальный идентификатор пользователя
  final int id;

  // Электронная почта пользователя (используется для входа)
  final String email;

  // Дата рождения пользователя в формате YYYY-MM-DD (ГГГГ-ММ-ДД)
  // Может быть null, если пользователь не указал дату рождения
  final String? birthDate;

  // Тип диеты пользователя (например: "вегетарианская", "кето", "безглютеновая")
  // Может быть null, если не указан
  final String? dietType;

  // Стиль питания пользователя (например: "домашняя", "ресторанная", "быстрое питание")
  // Может быть null, если не указан
  final String? mealStyle;

  // Конструктор класса User
  // id и email обязательны, остальные поля опциональны (могут быть null)
  User({
    required this.id,
    required this.email,
    this.birthDate,
    this.dietType,
    this.mealStyle,
  });

  // Фабричный конструктор для создания пользователя из JSON-данных
  // Используется при получении данных о пользователе с сервера
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      birthDate: json['birth_date'],
      dietType: json['diet_type'],
      mealStyle: json['meal_style'],
    );
  }

  // Геттер для вычисления возраста пользователя на основе даты рождения
  // Возвращает null, если дата рождения не указана или имеет неверный формат
  int? get age {
    // Если дата рождения не указана, возвращаем null
    if (birthDate == null) return null;

    // Пытаемся преобразовать строку с датой в объект DateTime
    final birth = DateTime.tryParse(birthDate!);

    // Если преобразование не удалось (неверный формат), возвращаем null
    if (birth == null) return null;

    // Получаем текущую дату
    final today = DateTime.now();

    // Вычисляем примерный возраст (разница в годах)
    int age = today.year - birth.year;

    // Корректируем возраст, если день рождения еще не наступил в этом году
    // Проверяем: если текущий месяц меньше месяца рождения ИЛИ
    // (текущий месяц равен месяцу рождения И текущий день меньше дня рождения)
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--; // Уменьшаем возраст на 1, так как день рождения еще не был
    }

    // Возвращаем вычисленный возраст
    return age;
  }
}