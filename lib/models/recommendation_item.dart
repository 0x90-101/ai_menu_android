// Класс, представляющий элемент рекомендации для пользователя
class RecommendationItem {
  // Уникальный идентификатор рекомендуемого объекта (блюда, товара и т.д.)
  final int id;

  // Название рекомендуемого объекта
  final String name;

  // Оценка релевантности или коэффициент соответствия рекомендации
  // (чем выше значение, тем более релевантна рекомендация)
  final double score;

  // Конструктор класса RecommendationItem
  // Все параметры обязательны для создания объекта рекомендации
  RecommendationItem({
    required this.id,
    required this.name,
    required this.score,
  });

  // Фабричный конструктор для создания объекта из JSON-данных
  // Используется при получении списка рекомендаций от сервера
  factory RecommendationItem.fromJson(Map<String, dynamic> json) {
    // Создаем и возвращаем новый объект RecommendationItem
    return RecommendationItem(
      // Извлекаем id из JSON и приводим к типу int
      id: json['id'] as int,

      // Извлекаем name из JSON и приводим к типу String
      name: json['name'] as String,

      // Извлекаем score и приводим к типу double
      // Используем num как промежуточный тип для безопасного преобразования
      score: (json['score'] as num).toDouble(),
    );
  }
}