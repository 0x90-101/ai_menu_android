// Универсальная карточка блюда.
//
// Используется в трёх экранах:
//   • MenuScreen;
//   • BarScreen;
//   • RecommendationsScreen.
//
// Показывает:
//   • иконку блюда в кружке;
//   • название, описание, цену;
//   • наличие на складе (если передан stock);
//   • кнопки «+» / «−» / «N» — в зависимости от того, есть ли блюдо в корзине.
//
// StatelessWidget — потому что состояние в провайдерах:
//   • CartProvider — количество в корзине;
//   • PreferenceProvider — можно ли добавлять (аллергии, 18+).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dish.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../providers/preference_provider.dart';

class DishCard extends StatelessWidget {
  /// Блюдо для отображения.
  final Dish dish;

  /// Остаток на складе (опционально).
  /// Если null — строка «В наличии» не показывается,
  /// и кнопка «+» не блокируется по остатку.
  final int? stock;

  const DishCard({super.key, required this.dish, this.stock});

  @override
  Widget build(BuildContext context) {
    //  Подписки
    // cart  — при добавлении/удалении блюда карточка перестроится
    //         (обновится счётчик и кнопки);
    // prefs — при смене аллергий/возраста в анкете карточка
    //         перестроится (кнопка «+» заблокируется/разблокируется).
    final cart = context.watch<CartProvider>();
    final prefs = context.watch<PreferenceProvider>();

    // Сколько этого блюда уже в корзине
    // firstWhere ищет CartItem по dish.id. Если не нашли —
    // возвращаем фиктивный CartItem с quantity: 0 (orElse),
    // чтобы не падать с StateError.
    final qty = cart.items
        .firstWhere(
          (e) => e.dish.id == dish.id,
      orElse: () => CartItem(dish: dish, quantity: 0),
    )
        .quantity;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Иконка блюда
            // Пока сервер не отдаёт фото — рисуем иконку из Dish.icon.
            // Когда появится imageUrl — заменим на Image.network
            // с fallback на эту же иконку.
            CircleAvatar(
              radius: 26,
              backgroundColor: const Color(0xFFE4E8E6),
              child: Icon(dish.icon, color: const Color(0xFF174B38)),
            ),
            const SizedBox(width: 12),

            // Название / описание / цена / наличие
            // Expanded — чтобы текст занимал доступную ширину и не вылезал за границы при длинных названиях.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    dish.description,
                    style: const TextStyle(
                        color: Color(0xFF817C82), fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${dish.price.toStringAsFixed(0)} ₽',
                    style: const TextStyle(
                      color: Color(0xFF174B38),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  // Остаток (если передан)
                  if (stock != null)
                    Text(
                      stock! > 0
                          ? 'В наличии: $stock'
                          : 'Нет в наличии',
                      style: TextStyle(
                        fontSize: 11,
                        color: stock! > 0 ? Colors.green : Colors.red,
                      ),
                    ),
                ],
              ),
            ),

            // Кнопки справа
            // Два режима:
            //   1) qty > 0 → «−  N  +» (уже в корзине);
            //   2) qty == 0 → одна кнопка «+» (добавить в корзину).
            if (qty > 0)
              Row(children: [
                // [−] — уменьшает количество. При qty == 1 → newQuantity = 0
                // → CartProvider.updateQuantity удалит позицию.
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      cart.updateQuantity(dish.id, qty - 1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$qty'),
                // [+] — увеличивает количество. Блокируется, если
                // на складе осталось ровно qty (нельзя добавить больше).
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: stock != null && stock! <= qty
                      ? null
                      : () => cart.addToCart(dish),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ])
            else
            // qty == 0 → кнопка «Добавить в корзину».
            // Блокируется, если prefs.isAllowed(dish) == false:
            //   • аллергия на компонент;
            //   • 18+ и возраст < ageLimit;
            //   • вегетарианство, а блюдо не вегетарианское.
              IconButton(
                onPressed: !prefs.isAllowed(dish)
                    ? null
                    : () => cart.addToCart(dish),
                icon: const Icon(
                  Icons.add_shopping_cart,
                  color: Color(0xFF174B38),
                ),
              ),
          ],
        ),
      ),
    );
  }
}