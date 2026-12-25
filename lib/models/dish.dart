// Модель блюда (или напитка) из меню ресторана.
//
// Используется:
//   • в MenuScreen          — блюда без категории 'Бар';
//   • в BarScreen           — только категория 'Бар' (алкоголь);
//   • в RecommendationsScreen — рекомендованные блюда;
//   • в CartItem            — ссылка на добавляемое блюдо;
//   • в DishCard            — карточка блюда с кнопками +/−.
//
// Модель умышленно содержит и «серверные» поля (id, price, is_available),
// и «UI-поля» (icon), чтобы не заводить отдельную модель для отображения.
// При получении из JSON icon не приходит — остаётся дефолтный Icons.restaurant.

import 'package:flutter/material.dart';

class Dish {
  /// Уникальный ID блюда. По нему связываются корзина и серверные заказы
  /// (в JSON заказ уходит списком `dish_ids`).
  final int id;

  /// Название блюда — отображается в карточке.
  final String name;

  /// Краткое описание (ингредиенты, подача).
  final String description;

  /// Цена в рублях. В JSON может прийти как `int`, `double` или `String`
  final double price;

  /// Доступно ли блюдо к заказу. Если false — кнопка «+» в DishCard
  /// блокируется, блюдо показывает «Нет в наличии».
  final bool isAvailable;

  /// Категория блюда (например, 'Блюда', 'Завтрак', 'Бар').
  /// По ней фильтруют MenuScreen / BarScreen:
  ///   • MenuScreen — `categoryName != 'Бар'`;
  ///   • BarScreen  — `categoryName == 'Бар'`.
  /// Может быть null, если сервер не передал категорию.
  final String? categoryName;

  /// Относительный или полный URL изображения, пришедший от backend.
  /// Сам файл в мобильное приложение не встраивается: Flutter загружает его по URL.
  final String? imageUrl;

  /// Размеры, заданные администратором. Используются для правильного aspect ratio.
  final int? imageWidth;
  final int? imageHeight;
  final Map<String, String> characteristics;

  // Поля для фильтрации и UI

  /// Теги блюда. Используются `PreferenceProvider.isAllowed`:
  ///   • 'Рыба' / 'Молоко' / 'Орехи' / 'Глютен' — аллергии;
  ///   • 'Вегетарианство' — диета;
  ///   • 'ПП' — режим питания.
  /// Пустой список (по умолчанию) — блюдо не имеет ограничений.
  final List<String> tags;

  /// Алкогольный ли это напиток.
  /// true → показывается только в BarScreen и только если возраст ≥ ageLimit.
  final bool alcohol;

  /// Минимальный возраст для заказа (обычно 18).
  /// Работает только при alcohol == true.
  final int? ageLimit;

  /// Иконка для карточки блюда.
  /// Приходит **не** из JSON (сервер не шлёт иконки) — задаётся в demoDishes
  /// или берётся дефолтная `Icons.restaurant`.
  final IconData icon;

  /// Конструктор.
  ///
  /// Обязательные поля: id, name, description, price, isAvailable.
  /// Остальные опциональны — это позволяет в демо-данных писать
  /// компактные записи, не указывая alcohol/ageLimit/tags для обычных блюд.
  const Dish({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.isAvailable,
    this.categoryName,
    this.imageUrl,
    this.imageWidth,
    this.imageHeight,
    this.characteristics = const {},
    this.tags = const [],
    this.alcohol = false,
    this.ageLimit,
    this.icon = Icons.restaurant,
  });

  /// Создание [Dish] из JSON-ответа сервера.
  ///
  /// Терпим к «грязным» данным, потому что бэкенды часто шлют числа
  /// строками или отсутствующие поля:
  ///   • `id` — int или String → int (0 при ошибке);
  ///   • `price` — int / double / String → double (0.0 при ошибке);
  ///   • `is_available` — нет поля → true (считаем доступным);
  ///   • `tags` — нет поля → пустой список;
  ///   • `alcohol` / `age_limit` — нет поля → false / null.
  factory Dish.fromJson(Map<String, dynamic> json) {
    // id: приводим к int
    int id;
    if (json['id'] is int) {
      id = json['id'];
    } else if (json['id'] is String) {
      // Сервер мог отдать "12" — парсим, при ошибке 0
      id = int.tryParse(json['id']) ?? 0;
    } else {
      // Поля нет или тип неподдерживаемый — 0
      id = 0;
    }

    //  price: приводим к double
    double price = 0.0;
    if (json['price'] is num) {
      // int или double — безопасно приводим к double
      price = (json['price'] as num).toDouble();
    } else if (json['price'] is String) {
      // Терпимо к форматам БД/1С: "450,00 руб.", пробелы и символ ₽.
      final raw =
          json['price']
              .replaceAll('\u00a0', '')
              .replaceAll(' ', '')
              .replaceAll('₽', '')
              .replaceAll('руб.', '')
              .replaceAll(',', '.')
              .trim();
      price = double.tryParse(raw) ?? 0.0;
    }

    return Dish(
      id: id,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      price: price,
      isAvailable: json['is_available'] as bool? ?? true,
      categoryName: json['category_name']?.toString(),
      // Backend обычно возвращает путь вида /static/uploads/dishes/file.png.
      // Полный адрес будет собран в ApiService.mediaUrl перед Image.network.
      imageUrl: json['image_url']?.toString(),
      imageWidth: _toInt(json['image_width']),
      imageHeight: _toInt(json['image_height']),
      characteristics: _toStringMap(json['characteristics']),
      // tags может прийти как List<dynamic> — приводим к List<String>
      tags: (json['tags'] as List?)?.cast<String>() ?? const [],
      alcohol: json['alcohol'] as bool? ?? false,
      ageLimit: json['age_limit'] as int?,
      // icon НЕ приходит из JSON — остаётся дефолтным (Icons.restaurant)
    );
  }

  static int? _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');

  static Map<String, String> _toStringMap(dynamic value) {
    if (value is! Map) return const {};
    return value.map((key, item) => MapEntry(key.toString(), item.toString()));
  }
}
