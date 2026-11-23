// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт сервиса для API-запросов
import '../services/api_service.dart';
// Импорт модели блюда
import '../models/dish.dart';
// Импорт провайдера корзины
import '../providers/cart_provider.dart';

// StatefulWidget экран рекомендаций (нужно состояние для Future загрузки данных)
class RecommendationsScreen extends StatefulWidget {
  // Список предпочтений (теги) пользователя
  final List<String> tags;
  // Список аллергий пользователя
  final List<String> allergies;
  // Список диетических ограничений
  final List<String> restrictions;

  // Конструктор с обязательными параметрами
  const RecommendationsScreen({
    required this.tags,
    required this.allergies,
    required this.restrictions,
  });

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

// Состояние для экрана рекомендаций
class _RecommendationsScreenState extends State<RecommendationsScreen> {
  // Future, содержащий список загруженных блюд
  late Future<List<Dish>> futureDishes;

  @override
  void initState() {
    super.initState();

    // Загружаем рекомендации и затем дополняем их полными данными (цены, описания)
    futureDishes = ApiService.getRecommendations(
      tags: widget.tags,
      allergies: widget.allergies,
      restrictions: widget.restrictions,
    ).then((recommendedDishes) async {
      // Загружаем полный список всех блюд (с ценами и полными описаниями)
      final allDishes = await ApiService.getAllDishes();
      // Создаём Map для быстрого поиска блюда по ID
      final Map<int, Dish> dishMap = {for (var d in allDishes) d.id: d};
      // Заменяем неполные данные рекомендаций полными (если блюдо есть в общем меню)
      return recommendedDishes.map((rd) => dishMap[rd.id] ?? rd).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Получаем провайдер корзины (для отображения количества и добавления)
    final cartProvider = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рекомендации'),
        centerTitle: true,
        // Кнопка корзины с бейджем количества
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => Navigator.pushNamed(context, '/cart'),
              ),
              // Бейдж с количеством товаров (показываем только если есть)
              if (cartProvider.itemCount > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '${cartProvider.itemCount}',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      // Основное тело с FutureBuilder для асинхронной загрузки
      body: FutureBuilder<List<Dish>>(
        future: futureDishes,
        builder: (context, snapshot) {
          // Состояние загрузки
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Ошибка загрузки
          else if (snapshot.hasError) {
            return Center(child: Text('Ошибка: ${snapshot.error}'));
          }
          // Нет данных или пустой список
          else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Нет рекомендаций'));
          }

          final dishes = snapshot.data!;
          // Список рекомендованных блюд с анимацией появления
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: dishes.length,
            itemBuilder: (context, index) {
              final dish = dishes[index];
              // Анимация появления карточки (сдвиг + прозрачность)
              return TweenAnimationBuilder(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 300 + (index * 50)), // Задержка зависит от индекса
                curve: Curves.easeOutCubic,
                builder: (context, double value, child) {
                  return Transform.translate(
                    offset: Offset(0, 50 * (1 - value)), // Сдвиг снизу вверх
                    child: Opacity(opacity: value, child: child),
                  );
                },
                child: Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        // Иконка блюда (заглушка)
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF1B4332).withOpacity(0.1),
                                const Color(0xFF2D6A4F).withOpacity(0.05)
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.restaurant, size: 36, color: Color(0xFF1B4332)),
                        ),
                        const SizedBox(width: 16),
                        // Информация о блюде: название, описание, цена
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dish.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dish.description,
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              // Блок с ценой
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFD166).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${dish.price} ₽',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B4332),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Кнопка добавления в корзину
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B4332),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
                            onPressed: () {
                              cartProvider.addToCart(dish);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${dish.name} добавлено в корзину'),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}