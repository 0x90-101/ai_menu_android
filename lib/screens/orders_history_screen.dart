// Экран «Мои заказы» + отправка отзыва.
//
// Что делает:
//   • показывает список заказов из OrderProvider;
//   • каждая карточка: статус-бейдж, сумма, стол, дата;
//   • демо-кнопки «→ Готовится», «→ Готов» для смены статуса;
//   • форма отзыва (звёзды + текст) — уходит на сервер, если авторизован.
//
// Заказы сюда попадают из CartScreen._placeOrder() — он вызывает
// OrderProvider.addOrder() ДО перехода сюда. Поэтому при открытии
// экрана заказ уже в списке.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class OrdersHistoryScreen extends StatefulWidget {
  const OrdersHistoryScreen({super.key});

  @override
  State<OrdersHistoryScreen> createState() => _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends State<OrdersHistoryScreen> {
  /// Текущая оценка (0 = не выбрана, 1..5 = выбрано).
  /// 0 → кнопка «Отправить отзыв» заблокирована.
  int _rating = 0;

  /// Текст отзыва. dispose() обязателен — иначе утечка памяти.
  final _reviewCtrl = TextEditingController();

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Подписка: при добавлении/смене статуса заказа экран обновится.
    // Именно поэтому после обновления статуса через _demoStatusButton
    // карточка сразу показывает новый цвет и бейдж.
    final orders = context.watch<OrderProvider>().orders;

    return Scaffold(
      appBar: AppBar(title: const Text('Мои заказы')),

      // Пустое состояние
      // Понятный текст вместо пустого экрана.
      // Появляется, если пользователь зашёл в историю до оформления заказа.
      body: orders.isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Заказов пока нет.\nОформите что-нибудь в меню.',
            textAlign: TextAlign.center,
          ),
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Карточки заказов
          // Новые заказы сверху — потому что OrderProvider.addOrder
          // вставляет через insert(0). Значит, только что оформленный
          // заказ будет первым в списке.
          ...orders.map(_orderCard),

          const SizedBox(height: 18),

          // Блок отзыва
          const Text(
            'Оставьте отзыв',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          // Звёзды: 5 иконок, тап по любой устанавливает рейтинг.
          // _rating = i + 1, потому что i с нуля.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
                  (i) => IconButton(
                onPressed: () =>
                    setState(() => _rating = i + 1),
                icon: Icon(
                  Icons.star,
                  color: i < _rating
                      ? const Color(0xFFFFD35A) // золотой
                      : Colors.grey.shade300,   // серый
                  size: 32,
                ),
              ),
            ),
          ),

          // Текст отзыва — многострочный
          TextField(
            controller: _reviewCtrl,
            maxLines: 3,
            decoration:
            const InputDecoration(hintText: 'Ваш отзыв...'),
          ),
          const SizedBox(height: 10),

          // Кнопка заблокирована, пока _rating == 0
          FilledButton(
            onPressed: _rating == 0 ? null : _submitReview,
            child: const Text('Отправить отзыв'),
          ),
        ],
      ),
    );
  }

  // Карточка заказа.
  // Содержит: бейдж статуса, номер, сумму, стол, дату и демо-кнопки
  // смены статуса (если заказ активен).

  Widget _orderCard(OrderInfo o) {
    final statusColor = _statusColor(o.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Статус-бейдж + номер заказа
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15), // полупрозрачный
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    o.status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '№${o.id}',
                  style: const TextStyle(
                      color: Color(0xFF817C82), fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Сумма
            Text(
              '${o.totalPrice.toStringAsFixed(0)} ₽',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),

            // Стол и дата
            Text(
              'Стол ${o.tableNumber} · ${_fmtDate(o.createdAt)}',
              style: const TextStyle(
                  color: Color(0xFF817C82), fontSize: 12),
            ),
            const SizedBox(height: 10),

            // Демо-кнопки смены статуса
            // Показываются только для активных заказов (не отменён/не выдан).

            if (o.status != 'отменён' && o.status != 'выдан')
              Row(
                children: [
                  _demoStatusButton(o, 'Готовится'),
                  const SizedBox(width: 8),
                  _demoStatusButton(o, 'Готов'),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // Демо-кнопка смены статуса. Вызывает OrderProvider.updateOrderStatus,
  // который заменяет OrderInfo в списке и делает notifyListeners() →
  // этот же экран перестраивается → бейдж обновляется.
  Widget _demoStatusButton(OrderInfo o, String status) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      onPressed: () => context
          .read<OrderProvider>()
          .updateOrderStatus(o.id, status),
      child: Text('→ $status', style: const TextStyle(fontSize: 12)),
    );
  }

  // Цвет бейджа по статусу. Возвращает Material Color,
  // который используется и для текста, и для фона (через .withOpacity).
  Color _statusColor(String s) {
    switch (s) {
      case 'Принят':
        return Colors.blue;
      case 'Готовится':
        return Colors.orange;
      case 'Готов':
        return Colors.green;
      case 'выдан':
        return Colors.grey;
      case 'отменён':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Форматирование даты: 'дд.мм.гггг чч:мм'.
  // `two()` — добавление ведущего нуля для 1..9 → '01'..'09'.
  String _fmtDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} '
        '${two(d.hour)}:${two(d.minute)}';
  }


  // Отправка отзыва.
  //
  // Логика:
  //   1) Если пользователь авторизован и есть заказы — отправляем
  //      на сервер (POST /reviews/) для ПЕРВОГО заказа в списке
  //      (самый свежий). Если не авторизован — только локально.
  //   2) Сбрасываем форму (звёзды → 0, текст → пусто).

  Future<void> _submitReview() async {
    final auth = context.read<AuthProvider>();
    final orders = context.read<OrderProvider>().orders;

    if (auth.isAuthenticated &&
        auth.token != null &&
        orders.isNotEmpty) {
      try {
        await ApiService.submitReview(
          orders.first.id, // самый свежий заказ (insert(0))
          _rating,
          _reviewCtrl.text,
          auth.token!,
        );
      } catch (_) {
      }
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Спасибо за отзыв!')),
    );

    // Сброс формы
    setState(() {
      _rating = 0;
      _reviewCtrl.clear();
    });
  }
}