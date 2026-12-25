import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/dish.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';

class DishCard extends StatelessWidget {
  final Dish dish;
  final int? stock;

  const DishCard({super.key, required this.dish, this.stock});

  static const _forest = Color(0xFF174B38);

  Future<void> _toggleFavorite(BuildContext context) async {
    final prefs = context.read<PreferenceProvider>();

    if (!prefs.canSaveFavorites) {
      final login = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              icon: Icon(
                Icons.favorite_border,
                color: Theme.of(context).colorScheme.primary,
                size: 36,
              ),
              title: Text('Сохраните любимые блюда'),
              content: Text(
                'Войдите в аккаунт, чтобы сохранять '
                'избранные блюда и возвращаться к ним '
                'при следующем посещении ресторана.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Позже'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Войти'),
                ),
              ],
            ),
      );

      if (login == true && context.mounted) {
        Navigator.pushNamed(context, '/login');
      }

      return;
    }

    final wasFavorite = prefs.isFavorite(dish);

    prefs.toggleFavorite(dish);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 1),
          content: Text(
            wasFavorite ? 'Удалено из избранного' : 'Добавлено в избранное',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final prefs = context.watch<PreferenceProvider>();

    final favorite = prefs.isFavorite(dish);

    final qty =
        cart.items
            .firstWhere(
              (item) => item.dish.id == dish.id,
              orElse: () => CartItem(dish: dish, quantity: 0),
            )
            .quantity;

    final available = dish.isAvailable && (stock == null || stock! > 0);

    final allowed = prefs.isAllowed(dish);

    final canAdd = available && allowed && (stock == null || qty < stock!);

    return Card(
      color: Theme.of(context).colorScheme.surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

      child: InkWell(
        onTap:
            () => Navigator.pushNamed(context, '/dish_detail', arguments: dish),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  // Если URL есть, Image.network загружает файл с backend.
                  // errorBuilder показывает иконку, если файл удалён или недоступен.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child:
                        dish.imageUrl != null
                            ? Image.network(
                              ApiService.mediaUrl(dish.imageUrl)!,
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _dishIcon(),
                            )
                            : _dishIcon(),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          dish.name,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          dish.description,
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (!dish.alcohol && dish.id > 0)
                    IconButton(
                      tooltip:
                          favorite
                              ? 'Удалить из избранного'
                              : 'Добавить в избранное',

                      onPressed: () => _toggleFavorite(context),

                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),

                        child: Icon(
                          favorite ? Icons.favorite : Icons.favorite_border,

                          key: ValueKey(favorite),

                          color: favorite ? Colors.red.shade400 : _forest,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              if (!available)
                Text(
                  'Нет в наличии',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                )
              else if (!allowed)
                Text(
                  'Не соответствует вашим ограничениям',
                  style: TextStyle(color: Colors.orange, fontSize: 12),
                )
              else if (stock != null)
                Text(
                  'В наличии: $stock',
                  style: TextStyle(color: Colors.green, fontSize: 12),
                ),

              const Divider(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${dish.price.toStringAsFixed(0)} ₽',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),

                  if (qty > 0) ...[
                    IconButton(
                      onPressed: () => cart.updateQuantity(dish.id, qty - 1),
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),

                    Text(
                      '$qty',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    IconButton(
                      onPressed: canAdd ? () => cart.addToCart(dish) : null,

                      icon: Icon(Icons.add_circle_outline),
                    ),
                  ] else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _forest,
                        foregroundColor: Colors.white,
                      ),

                      onPressed: canAdd ? () => cart.addToCart(dish) : null,

                      icon: Icon(Icons.add_shopping_cart, size: 18),

                      label: Text('Добавить'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dishIcon() => Container(
    width: 58,
    height: 58,
    color: const Color(0xFFE2ECE4),
    child: Icon(dish.icon, color: _forest),
  );
}
