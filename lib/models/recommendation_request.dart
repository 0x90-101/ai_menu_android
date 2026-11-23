// Класс, представляющий запрос для получения рекомендаций
class RecommendationRequest {
  // Список тегов для поиска рекомендаций (например: "острая", "вегетарианская", "низкокалорийная")
  final List<String> tags;

  // Список аллергий пользователя для исключения блюд с аллергенами
  // (например: "орехи", "лактоза", "глютен")
  final List<String> allergies;

  // Список диетических ограничений пользователя
  // (например: "веганство", "без сахара", "халяль")
  final List<String> restrictions;

  // Конструктор класса RecommendationRequest
  // Все параметры обязательны для корректного формирования запроса
  RecommendationRequest({
    required this.tags,
    required this.allergies,
    required this.restrictions,
  });

  // Метод для преобразования объекта в формат JSON
  // Используется при отправке запроса на сервер
  Map<String, dynamic> toJson() => {
    // Ключ 'tags' содержит список тегов
    'tags': tags,

    // Ключ 'allergies' содержит список аллергий
    'allergies': allergies,

    // Ключ 'restrictions' содержит список ограничений
    'restrictions': restrictions,
  };
}