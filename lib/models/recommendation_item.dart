// Модель одного элемента рекомендации.
//
// Используется только для парсинга ответа POST /recommendations.
// Сервер возвращает список таких элементов, например:
//
// {
//   "items": [
//     { "id": 1, "name": "Салат Цезарь",   "score": 0.92 },
//     { "id": 5, "name": "Стейк из говядины", "score": 0.87 }
//   ]
// }
//
// Важно: RecommendationItem — это НЕ полноценное блюдо (Dish).
// У него нет цены, описания, тегов. Это «ссылка» на блюдо + оценка
// релевантности. Полные данные (цена, описание) подтягиваются
// отдельно по id в RecommendationsScreen

class RecommendationItem {
  /// ID блюда, к которому относится рекомендация.
  /// По этому ID RecommendationsScreen находит полный Dish
  /// в полном меню (/admin/dishes) или в demoDishes.
  final int id;

  /// Название блюда — дублируется, чтобы можно было показать рекомендацию,
  /// даже если полные данные блюда по каким-то причинам не найдены.
  final String name;

  /// Оценка релевантности (обычно 0..1).
  /// Чем больше — тем выше рекомендация. Может использоваться для сортировки,
  /// хотя сейчас сервер уже возвращает список в нужном порядке.
  final double score;

  RecommendationItem({
    required this.id,
    required this.name,
    required this.score,
  });

  /// Парсинг одного элемента из JSON.
  ///
  /// Здесь приведение «жёсткое» (as int / as String), потому что сервер
  /// по контракту гарантирует эти типы. Если понадобится устойчивость
  /// к «грязному» JSON — замените на tryParse по аналогии с Dish.fromJson:
  ///
  ///   id: (json['id'] is int) ? json['id'] : int.tryParse('${json['id']}') ?? 0,
  factory RecommendationItem.fromJson(Map<String, dynamic> json) =>
      RecommendationItem(
        id: json['id'] as int,
        name: json['name'] as String,
        // score может прийти int (1) или double (0.92) — приводим к double
        score: (json['score'] as num).toDouble(),
      );
}