// Экран «Корзина» и оформление заказа.
//
// Что делает:
//   • показывает список позиций из CartProvider;
//   • позволяет менять количество (+/−) и очищать;
//   • даёт выбрать способ оплаты;
//   • по кнопке «Подтвердить заказ»:
//       1) если авторизован — создаёт заказ через API;
//       2) если нет / сервер упал — оформляет в демо-режиме;
//       3) добавляет заказ в OrderProvider (чтобы он появился в истории);
//       4) чистит корзину;
//       5) переходит на экран «Мои заказы».

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  /// Выбранный способ оплаты. Хранится локально в state,
  /// потому что в заказ уходит только в демо-режиме (на сервер — нет).
  String _paymentMethod = 'Банковская карта';

  @override
  Widget build(BuildContext context) {
    // Подписка: при изменении корзины экран перестроится автоматически.
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Корзина')),

      // Пустая корзина — сразу понятный текст вместо пустого ListView.
      body: cart.items.isEmpty
          ? const Center(child: Text('Корзина пуста. Откройте меню.'))
          : ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Позиции корзины
          // Каждая позиция — ListTile с названием, ценой × количеством
          // и кнопками [−] [N] [+].
          ...cart.items.map((e) => ListTile(
            title: Text(e.dish.name),
            subtitle: Text(
                '${e.dish.price.toStringAsFixed(0)} ₽ × ${e.quantity}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // [−] — updateQuantity(dishId, qty - 1).
                // При qty == 1 → newQuantity = 0 → позиция удалится

                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: () => cart.updateQuantity(
                      e.dish.id, e.quantity - 1),
                ),
                Text('${e.quantity}'),
                // [+] — addToCart(dish) → quantity++.
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => cart.addToCart(e.dish),
                ),
              ],
            ),
          )),

          const Divider(),

          // Итог
          Text('Итого: ${cart.totalPrice.toStringAsFixed(0)} ₽',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold)),

          const SizedBox(height: 16),

          // Способ оплаты
          const Text('Способ оплаты'),
          DropdownButtonFormField<String>(
            value: _paymentMethod,
            items: const [
              'Банковская карта',
              'СБП',
              'Оплата при получении',
            ]
                .map((x) =>
                DropdownMenuItem(value: x, child: Text(x)))
                .toList(),
            onChanged: (v) =>
                setState(() => _paymentMethod = v ?? _paymentMethod),
          ),

          const SizedBox(height: 16),

          // Кнопка оформления
          FilledButton(
            onPressed: () => _placeOrder(context),
            child: Text(
                'Подтвердить заказ • ${cart.totalPrice.toStringAsFixed(0)} ₽'),
          ),
        ],
      ),
    );
  }

  /// Оформление заказа — главный метод экрана.
  ///
  /// Шаги:
  ///   1. Снимок позиций (itemsCopy) ДО очистки корзины — иначе
  ///      ApiService.createOrder получит пустой список.
  ///   2. Если пользователь авторизован — пытаемся создать заказ
  ///      на сервере (POST /orders/). При ошибке (сеть, 4xx, 5xx)
  ///      молча переходим в демо-режим.
  ///   3. ВСЕГДА добавляем OrderInfo в OrderProvider —
  ///      иначе история заказов останется пустой.
  ///   4. Чистим корзину (clearCart).
  ///   5. Навигация: сначала возвращаемся в /home
  ///      (pushNamedAndRemoveUntil), потом пушим /orders.
  ///      Так «back» из истории ведёт стабильно на /home,
  ///      а не в пустую корзину.
  Future<void> _placeOrder(BuildContext context) async {
    // read (не watch) — метод не перестраивает виджет,
    // просто получает доступ к провайдерам.
    final cart = context.read<CartProvider>();
    final auth = context.read<AuthProvider>();
    final orderProv = context.read<OrderProvider>();

    // Снимок итоговой суммы и позиций — до очистки корзины.
    final total = cart.totalPrice;
    final itemsCopy = List.of(cart.items);

    int? orderId;
    bool online = false;

    // 1) Пытаемся оформить на сервере
    // Только если авторизован: гостевые заказы не отправляем на сервер
    // (упрощение — в реальном приложении можно использовать
    // ApiService.registerGuest + createOrder).
    if (auth.isAuthenticated && auth.token != null) {
      try {
        final res = await ApiService.createOrder(
          items: itemsCopy,
          tableNumber: 1, // номер стола — сейчас фиксированный
          token: auth.token!,
          userId: auth.userId ?? 0,
        );
        orderId = res['id'] as int?;
        online = true;
      } catch (e) {
        // Не падаем — работаем в демо.
        // Пользователь всё равно получит подтверждение заказа.
        debugPrint('createOrder failed: $e');
      }
    }

    // 2) ВСЕГДА добавляем заказ в OrderProvider
    // Даже если сервер упал — заказ должен появиться в истории.
    // localId — серверный id, либо сгенерированный локально
    // (уникальный в пределах миллисекунды).
    final localId =
        orderId ?? (DateTime.now().millisecondsSinceEpoch % 100000);

    orderProv.addOrder(OrderInfo(
      id: localId,
      status: 'Принят',
      totalPrice: total,
      tableNumber: 1,
      createdAt: DateTime.now(),
    ));

    // 3) Чистим корзину
    cart.clearCart();

    // 4) Навигация и уведомление
    // Проверяем mounted: между await и синхронным кодом виджет мог
    // быть удалён из дерева (например, пользователь нажал back).
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          online
              ? 'Заказ №$localId отправлен на кухню'
              : 'Заказ №$localId оформлен (демо)',
        ),
      ),
    );

    // Возвращаемся в /home, убирая корзину и всё после неё из стека.
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/home',
          (route) => route.settings.name == '/home' || route.isFirst,
    );

    // И поверх /home пушим историю заказов — back из неё ведёт на /home.
    Navigator.pushNamed(context, '/orders');
  }
}