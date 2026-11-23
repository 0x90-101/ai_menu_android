// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт провайдера заказов (управление списком заказов)
import '../providers/order_provider.dart';
// Импорт провайдера аутентификации (для получения токена)
import '../providers/auth_provider.dart';

// StatefulWidget экран истории заказов (требует состояние для обновления)
class OrdersHistoryScreen extends StatefulWidget {
  @override
  _OrdersHistoryScreenState createState() => _OrdersHistoryScreenState();
}

// Состояние для экрана истории заказов
class _OrdersHistoryScreenState extends State<OrdersHistoryScreen> {
  // Флаг, показывающий, выполняется ли обновление заказов (для индикатора)
  bool _isRefreshing = false;

  // Приватный метод для обновления статусов всех заказов с сервера
  Future<void> _refreshOrders() async {
    // Получаем провайдеры (listen: false, чтобы не перестраивать виджет)
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final token = authProvider.token;

    // Включаем индикатор обновления
    setState(() => _isRefreshing = true);

    // Если пользователь авторизован (есть токен), обновляем статус каждого заказа
    if (token != null) {
      for (var order in orderProvider.orders) {
        await orderProvider.refreshOrderStatus(order.id, token);
      }
    }

    // Выключаем индикатор обновления
    setState(() => _isRefreshing = false);
  }

  // Приватный метод для подтверждения отмены заказа (диалог)
  Future<void> _confirmCancel(int orderId) async {
    // Показываем диалог подтверждения и получаем результат (true/false)
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Отмена заказа'),
        content: const Text('Вы уверены, что хотите отменить этот заказ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false), // Пользователь отказался
            child: const Text('Нет'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), // Пользователь подтвердил
            child: const Text('Да', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    // Если пользователь подтвердил отмену
    if (confirm == true) {
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      orderProvider.cancelOrder(orderId); // Отменяем заказ через провайдер
      // Показываем уведомление об успехе
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заказ отменён')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Получаем доступ к провайдеру заказов (автоматическое обновление UI)
    final orderProvider = Provider.of<OrderProvider>(context);
    final orders = orderProvider.orders; // Список заказов

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заказы'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1B4332), // Фирменный тёмно-зелёный цвет
      ),
      body: RefreshIndicator(
        // Позволяет обновлять список свайпом вниз
        onRefresh: _refreshOrders,
        // Если список заказов пуст — показываем информационное сообщение
        child: orders.isEmpty
            ? const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.history, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('У вас пока нет заказов', style: TextStyle(fontSize: 16, color: Colors.grey)),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return _buildOrderCard(order); // Строим карточку заказа
          },
        ),
      ),
    );
  }

  // Приватный метод для построения карточки заказа
  Widget _buildOrderCard(OrderInfo order) {
    // Извлекаем данные из объекта заказа
    final status = order.status;
    final total = order.totalPrice;
    final table = order.tableNumber;
    final date = order.createdAt;

    // Цвета для разных статусов заказа (фон бейджа)
    final Map<String, Color> statusColors = {
      'новый': const Color(0xFFFFD166),      // Жёлтый
      'готовится': Colors.blue,              // Синий
      'готов': Colors.green,                 // Зелёный
      'выдан': Colors.purple,                // Фиолетовый
      'отменён': Colors.red,                 // Красный
    };

    // Иконки (эмодзи) для статусов
    final Map<String, String> statusIcons = {
      'новый': '🟡',
      'готовится': '🔵',
      'готов': '✅',
      'выдан': '🎁',
      'отменён': '❌',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4, // Тень
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Верхняя строка: номер заказа и статус
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Блок с иконкой и номером заказа
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B4332).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.receipt_long, color: Color(0xFF1B4332)),
                    ),
                    const SizedBox(width: 12),
                    Text('Заказ №${order.id}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                // Бейдж со статусом
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColors[status]?.withOpacity(0.2) ?? Colors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(statusIcons[status] ?? '📋', style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text(
                        status.toUpperCase(), // Статус заглавными буквами
                        style: TextStyle(
                          color: statusColors[status] ?? Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Строка с информацией о столе и времени
            Row(
              children: [
                const Icon(Icons.table_restaurant, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Text('Стол $table', style: TextStyle(color: Colors.grey.shade600)),
                const SizedBox(width: 20),
                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  '${date.day}.${date.month}.${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
            const Divider(height: 24, color: Colors.grey), // Разделитель
            // Итоговая сумма
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Итого', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                Text(
                  '$total ₽',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1B4332)),
                ),
              ],
            ),
            // Кнопка отмены заказа (показывается только для неотменённых заказов)
            if (status != 'отменён') ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _confirmCancel(order.id),
                  icon: const Icon(Icons.cancel, size: 18),
                  label: const Text('Отменить заказ'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}