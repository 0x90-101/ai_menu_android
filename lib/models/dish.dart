// Класс, представляющий блюдо в меню ресторана
class Dish {
  // Уникальный идентификатор блюда (может быть int или String из JSON)
  final int id;

  // Название блюда
  final String name;

  // Описание блюда (ингредиенты, способ приготовления)
  final String description;

  // Цена блюда (может быть целым или дробным числом)
  final double price;

  // Доступно ли блюдо для заказа (true - доступно, false - нет)
  final bool isAvailable;

  // Название категории, к которой относится блюдо (например: "Супы", "Салаты")
  // Может быть null, если категория не указана
  final String? categoryName;

  // Конструктор класса Dish
  // Все параметры обязательны, кроме categoryName (может быть null)
  Dish({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.isAvailable,
    this.categoryName, // опциональное поле
  });

  // Фабричный конструктор для создания объекта Dish из JSON
  factory Dish.fromJson(Map<String, dynamic> json) {
    // Поле id может приходить как int или как String
    int id;
    if (json['id'] is int) {
      // Если значение уже целое число - используем его
      id = json['id'];
    } else if (json['id'] is String) {
      // Если строка - пытаемся преобразовать в int, при ошибке ставим 0
      id = int.tryParse(json['id']) ?? 0;
    } else {
      // Если тип не поддерживается - значение по умолчанию 0
      id = 0;
    }

    // Поле price может быть num (int/double) или String
    double price = 0.0;
    if (json['price'] is num) {
      // Если число - преобразуем в double
      price = (json['price'] as num).toDouble();
    } else if (json['price'] is String) {
      // Если строка - пытаемся распарсить, при ошибке 0.0
      price = double.tryParse(json['price']) ?? 0.0;
    }

    // Создаём объект Dish с извлечёнными значениями
    // Для строковых полей используем значение по умолчанию '' при null
    // isAvailable по умолчанию true, если поле отсутствует
    return Dish(
      id: id,
      name: json['name'] as String? ?? '',           // Название
      description: json['description'] as String? ?? '', // Описание
      price: price,                                   // Цена
      isAvailable: json['is_available'] as bool? ?? true, // Доступность
      categoryName: json['category_name'] as String?,     // Категория (может быть null)
    );
  }
}