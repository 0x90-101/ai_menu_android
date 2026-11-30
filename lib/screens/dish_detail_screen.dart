// Экран детальной карточки блюда.
//
// Открывается, если пользователь тапнул по блюду (сейчас нигде не вызывается,
// но маршрут /dish_detail зарегистрирован в main.dart).
//
// Что показывает:
//   • крупную иконку блюда;
//   • название, описание, цену;
//   • теги (Chip'ы — «ПП», «Рыба», «Вегетарианство»);
//   • пометку 18+ для алкоголя;
//   • кнопку «Добавить в корзину».

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dish.dart';
import '../providers/cart_provider.dart';

class DishDetailScreen extends StatelessWidget {
  /// Блюдо, которое показываем.
  /// Передаётся через arguments при переходе:
  /// Navigator.pushNamed(context, '/dish_detail', arguments: dish);
  /// В main.dart: ModalRoute.of(context)!.settings.arguments as Dish.
  final Dish dish;

  const DishDetailScreen({super.key, required this.dish});

  @override
  Widget build(BuildContext context) {
    // Подписка на корзину — но используется только для addToCart.
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(dish.name)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Крупная иконка блюда
          // Пока сервер не отдаёт фото блюд — показываем иконку.
          // Когда появится imageUrl — заменим на Image.network с fallback на иконку.
          Center(
            child: CircleAvatar(
              radius: 60,
              backgroundColor: const Color(0xFFE4E8E6),
              child: Icon(
                dish.icon,
                size: 60,
                color: const Color(0xFF174B38),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Название
          Text(
            dish.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),

          // Описание
          Text(
            dish.description,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF817C82),
            ),
          ),
          const SizedBox(height: 12),

          // Цена
          Text(
            '${dish.price.toStringAsFixed(0)} ₽',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF174B38),
            ),
          ),

          //  Теги (если есть)
          // Показываются как Chip'ы: 'ПП', 'Рыба', 'Вегетарианство'.
          // Если тегов нет — блок полностью скрыт (if с spread).
          if (dish.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: dish.tags
                  .map((t) => Chip(label: Text(t)))
                  .toList(),
            ),
          ],

          // 18+ (только для алкоголя)
          if (dish.alcohol) ...[
            const SizedBox(height: 12),
            Text(
              '18+ Только для совершеннолетних',
              style: TextStyle(color: Colors.orange.shade800),
            ),
          ],

          // Кнопка «Добавить в корзину»
          // После добавления — SnackBar с подтверждением.
          // Если блюдо уже в корзине — CartProvider.addToCart просто
          // увеличит quantity (стандартное поведение).
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              cart.addToCart(dish);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${dish.name} добавлено в корзину'),
                ),
              );
            },
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Добавить в корзину'),
          ),
        ],
      ),
    );
  }
}