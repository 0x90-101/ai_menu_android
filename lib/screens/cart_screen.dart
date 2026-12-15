import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/preference_provider.dart';
import '../services/api_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() =>
      _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const _forest = Color(0xFF174B38);
  static const _cream = Color(0xFFFBF7EC);

  final _tableController = TextEditingController(
    text: '1',
  );

  bool _isSubmitting = false;

  @override
  void dispose() {
    _tableController.dispose();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text)),
      );
  }

  Future<void> _placeOrder() async {
    if (_isSubmitting) return;

    final cart = context.read<CartProvider>();
    final auth = context.read<AuthProvider>();
    final prefs = context.read<PreferenceProvider>();
    final orders = context.read<OrderProvider>();

    if (cart.items.isEmpty) return;

    final tableNumber = int.tryParse(
      _tableController.text.trim(),
    );

    if (tableNumber == null || tableNumber <= 0) {
      _message('Укажите корректный номер столика');
      return;
    }

    for (final item in cart.items) {
      if (!item.dish.isAvailable ||
          !prefs.isAllowed(item.dish)) {
        _message(
          '${item.dish.name} недоступно для заказа',
        );
        return;
      }

      if (item.dish.alcohol &&
          (!auth.isAuthenticated ||
              !auth.canOrderAlcohol)) {
        _message(
          'Для заказа алкоголя необходим '
              'аккаунт с возрастом 18+',
        );
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final result = await ApiService.createOrder(
        items: List.of(cart.items),
        tableNumber: tableNumber,

        token: auth.isAuthenticated
            ? auth.token
            : null,

        userId: auth.isAuthenticated
            ? auth.userId
            : null,
      );

      final id = result['id'] as int;

      final total = double.tryParse(
        result['total_price'].toString(),
      );

      if (total == null) {
        throw Exception(
          'Сервер не вернул стоимость заказа',
        );
      }

      orders.addOrder(
        OrderInfo(
          id: id,
          status: result['status']?.toString()
              ?? 'В обработке',
          totalPrice: total,
          tableNumber: tableNumber,
          createdAt: DateTime.now(),
        ),
      );

      cart.clearCart();

      if (!mounted) return;

      _message('Заказ №$id отправлен');

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
            (_) => false,
      );

      Navigator.pushNamed(context, '/orders');

    } catch (e) {
      if (!mounted) return;

      _message(
        'Заказ не подтверждён. '
            'Проверьте его наличие на сервере. $e',
      );

    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final prefs = context.watch<PreferenceProvider>();
    final auth = context.watch<AuthProvider>();

    final totalQuantity = cart.items.fold<int>(
      0,
          (sum, item) => sum + item.quantity,
    );

    return PopScope(
      canPop: !_isSubmitting,

      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,

        appBar: AppBar(
          title: Text('Корзина'),

          actions: [
            if (cart.items.isNotEmpty)
              IconButton(
                tooltip: 'Очистить корзину',

                onPressed: _isSubmitting
                    ? null
                    : () => cart.clearCart(),

                icon: Icon(
                  Icons.delete_outline,
                ),
              ),
          ],
        ),

        body: cart.items.isEmpty
            ? Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 78,
                color: Theme.of(context).colorScheme.primary,
              ),

              const SizedBox(height: 18),

              Text(
                'Ваша корзина пуста',

                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Добавьте любимые блюда и напитки',
              ),

              const SizedBox(height: 24),

              FilledButton(
                onPressed: () =>
                    Navigator.pushNamed(
                      context,
                      '/menu',
                    ),

                child: Text(
                  'Перейти в меню',
                ),
              ),
            ],
          ),
        )
            : ListView(
          padding: const EdgeInsets.all(16),

          children: [
            Container(
              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                color: _forest,
                borderRadius:
                BorderRadius.circular(22),
              ),

              child: Row(
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    color: Color(0xFFFFD35A),
                    size: 42,
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [
                        Text(
                          'Ваш заказ',

                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),

                        Text(
                          '$totalQuantity шт.',

                          style: TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            for (final item in cart.items)
              Card(color: Theme.of(context).colorScheme.surface,
                margin: const EdgeInsets.only(
                  bottom: 12,
                ),

                child: Padding(
                  padding:
                  const EdgeInsets.all(14),

                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                            const Color(
                              0xFFE2ECE4,
                            ),

                            child: Icon(
                              item.dish.icon,
                              color: _forest,
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,

                              children: [
                                Text(
                                  item.dish.name,

                                  style:
                                  TextStyle(
                                    fontWeight:
                                    FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),

                                const SizedBox(
                                  height: 4,
                                ),

                                Text(
                                  item.dish.categoryName
                                      == 'Бар'
                                      ? 'Напиток'
                                      : 'Блюдо',

                                  style:
                                  TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Divider(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.totalPrice.toStringAsFixed(2)} ₽',

                              style:
                              TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 18,
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                          ),

                          IconButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => cart
                                .updateQuantity(
                              item.dish.id,
                              item.quantity - 1,
                            ),

                            icon: Icon(
                              Icons.remove_circle_outline,
                            ),
                          ),

                          Text('${item.quantity}'),

                          IconButton(
                            onPressed: _isSubmitting ||
                                !item.dish.isAvailable ||
                                !prefs.isAllowed(
                                  item.dish,
                                ) ||
                                (item.dish.alcohol &&
                                    !auth.canOrderAlcohol)
                                ? null
                                : () => cart.addToCart(
                              item.dish,
                            ),

                            icon: Icon(
                              Icons.add_circle_outline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 10),

            Text(
              'Номер столика',

              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: _tableController,
              enabled: !_isSubmitting,

              keyboardType: TextInputType.number,

              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.table_restaurant,
                ),
                hintText: 'Введите номер столика',
              ),
            ),

            const SizedBox(height: 22),

            Container(
              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface,
                borderRadius:
                BorderRadius.circular(20),
              ),

              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Итого к оплате',

                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 17,
                      ),
                    ),
                  ),

                  Text(
                    '${cart.totalPrice.toStringAsFixed(2)} ₽',

                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _forest,
                foregroundColor: Colors.white,

                minimumSize:
                const Size.fromHeight(54),
              ),

              onPressed: _isSubmitting
                  ? null
                  : _placeOrder,

              icon: _isSubmitting
                  ? const SizedBox(
                width: 20,
                height: 20,

                child:
                CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
                  : Icon(
                Icons.check_circle_outline,
              ),

              label: Text(
                _isSubmitting
                    ? 'Отправляем заказ...'
                    : 'Подтвердить заказ',
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Заказ будет оформлен после '
                  'подтверждения сервером.',

              textAlign: TextAlign.center,

              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}