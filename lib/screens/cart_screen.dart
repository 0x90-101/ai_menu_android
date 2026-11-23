// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт провайдеров состояния
import '../providers/cart_provider.dart';   // Корзина
import '../providers/auth_provider.dart';   // Аутентификация
import '../providers/order_provider.dart';  // Заказы
// Импорт сервиса API
import '../services/api_service.dart';

// StatefulWidget экран корзины (требует состояние для выбора стола и флага оформления)
class CartScreen extends StatefulWidget {
  @override
  _CartScreenState createState() => _CartScreenState();
}

// Состояние для экрана корзины
class _CartScreenState extends State<CartScreen> {
  // Выбранный номер стола (по умолчанию 1)
  int _selectedTableNumber = 1;
  // Флаг, показывающий, выполняется ли оформление заказа (блокирует повторные нажатия)
  bool _isOrdering = false;

  // Приватный метод для оформления заказа
  Future<void> _placeOrder() async {
    // Включаем блокировку кнопки
    setState(() => _isOrdering = true);

    // Получаем провайдеры (listen: false, чтобы не перестраивать виджет лишний раз)
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);

    try {
      // Случай 1: пользователь авторизован
      if (authProvider.isAuthenticated) {
        final token = authProvider.token;       // JWT токен
        final userId = authProvider.userId;     // ID пользователя
        if (token == null || userId == null) throw Exception('Не авторизован');

        // Создаём заказ через API
        final orderData = await ApiService.createOrder(
          items: cartProvider.items,
          tableNumber: _selectedTableNumber,
          token: token,
          userId: userId,
        );
        final orderId = orderData['id'] as int?;
        if (orderId == null) throw Exception('Не получен ID заказа');

        // Добавляем заказ в OrderProvider
        orderProvider.addOrder(OrderInfo(
          id: orderId,
          status: 'новый',
          totalPrice: cartProvider.totalPrice,
          tableNumber: _selectedTableNumber,
          createdAt: DateTime.now(),
        ));
      }
      // Случай 2: пользователь гость и уже есть guestOrderId
      else if (cartProvider.guestOrderId != null) {
        final dishIds = cartProvider.items.map((item) => item.dish.id).toList();
        // Обновляем существующий заказ гостя (добавляем блюда)
        await ApiService.updateGuestOrder(
          orderId: cartProvider.guestOrderId!,
          dishIds: dishIds,
        );
        // Добавляем информацию о заказе в OrderProvider (для отображения в истории)
        orderProvider.addOrder(OrderInfo(
          id: cartProvider.guestOrderId!,
          status: 'новый',
          totalPrice: cartProvider.totalPrice,
          tableNumber: _selectedTableNumber,
          createdAt: DateTime.now(),
        ));
        // Очищаем guestOrderId в корзине
        cartProvider.clearGuestOrderId();
      }
      else {
        throw Exception('Нет активного заказа гостя');
      }

      // После успешного оформления очищаем корзину
      cartProvider.clearCart();

      // Показываем уведомление об успехе
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заказ оформлен! Спасибо!')),
      );
      // Возвращаемся на предыдущий экран (обычно меню)
      Navigator.pop(context);
    } catch (e) {
      // В случае ошибки показываем сообщение
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e')),
      );
    } finally {
      // В любом случае снимаем блокировку кнопки
      setState(() => _isOrdering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Получаем провайдеры для чтения состояния (автоматическое обновление UI)
    final cartProvider = Provider.of<CartProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Корзина'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1B4332), // Фирменный тёмно-зелёный цвет
      ),
      // Условный рендеринг: если корзина пуста — показываем информационный экран
      body: cartProvider.items.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('Корзина пуста', style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      )
          : Column(
        children: [
          // Список товаров с прокруткой
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: cartProvider.items.length,
              itemBuilder: (ctx, i) {
                final item = cartProvider.items[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Иконка блюда (заглушка)
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF1B4332).withOpacity(0.1),
                                const Color(0xFF2D6A4F).withOpacity(0.05)
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.restaurant, size: 32, color: Color(0xFF1B4332)),
                        ),
                        const SizedBox(width: 12),
                        // Информация о блюде: название, цена, количество
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.dish.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.dish.price} ₽ × ${item.quantity}',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        // Блок управления количеством: кнопки "-", число, "+"
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove, size: 18),
                                onPressed: () => cartProvider.updateQuantity(item.dish.id, item.quantity - 1),
                              ),
                              SizedBox(
                                width: 30,
                                child: Text(
                                  '${item.quantity}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add, size: 18),
                                onPressed: () => cartProvider.updateQuantity(item.dish.id, item.quantity + 1),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Кнопка полного удаления блюда из корзины
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => cartProvider.removeFromCart(item.dish.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Нижняя панель с выбором стола, итоговой суммой и кнопкой оформления
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Выбор стола (доступен и гостю, и авторизованному)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Стол:', style: TextStyle(fontSize: 16)),
                    DropdownButton<int>(
                      value: _selectedTableNumber,
                      items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}'))),
                      onChanged: (v) => setState(() => _selectedTableNumber = v!),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Итоговая сумма
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Итого', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    Text(
                      '${cartProvider.totalPrice.toStringAsFixed(2)} ₽',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B4332),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Кнопка оформления заказа (блокируется во время отправки)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isOrdering ? null : _placeOrder,
                    icon: _isOrdering
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.payment),
                    label: Text(_isOrdering ? 'Оформление...' : 'Оформить заказ'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B4332),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}