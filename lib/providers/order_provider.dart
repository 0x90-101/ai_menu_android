// Модель заказа + провайдер заказов.
//
// Файл содержит два класса:
//   • OrderInfo — данные одного заказа (id, статус, сумма, стол, дата);
//   • OrderProvider — ChangeNotifier, хранящий список заказов.
//
// Используется в:
//   • CartScreen          — addOrder() после успешного оформления;
//   • OrdersHistoryScreen — отображение списка, смена статуса, отмена;
//   • HomeScreen          — бейдж активных заказов на иконке;
//   • (потенциально) — фоновое обновление статуса через refreshOrderStatus.

import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Данные одного заказа.
///
/// Модель **иммутабельная** (все поля final) — это упрощает обновление:
/// при смене статуса создаётся новый OrderInfo, а не мутируется старый.
/// Так виджеты, подписанные на провайдер, гарантированно увидят изменение.
class OrderInfo {
  /// Уникальный ID заказа. Приходит с сервера (db_order_id)
  /// или генерируется локально в демо-режиме.
  final int id;

  /// Текущий статус: 'Принят', 'Готовится', 'Готов', 'выдан', 'отменён'.
  /// Строка, а не enum — чтобы принимать значения с сервера без маппинга.
  final String status;

  /// Общая стоимость заказа (сумма всех позиций на момент оформления).
  final double totalPrice;

  /// Номер столика, за которым сидит гость.
  final int tableNumber;

  /// Дата и время создания заказа (локальное время).
  final DateTime createdAt;

  OrderInfo({
    required this.id,
    required this.status,
    required this.totalPrice,
    required this.tableNumber,
    required this.createdAt,
  });

  /// Преобразование в JSON (для кэширования или отправки на сервер).
  /// Сейчас в коде нигде не используется, но полезно иметь —
  /// пригодится, если добавим сохранение заказов в SharedPreferences.
  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'total_price': totalPrice,
    'table_number': tableNumber,
    'created_at': createdAt.toIso8601String(),
  };

  /// Создание OrderInfo из JSON-ответа сервера.
  ///
  /// Терпимость к «грязным» данным:
  ///   • totalPrice — num или null → double (0.0 при ошибке);
  ///   • createdAt — если null → текущее время (чтобы не падать).
  factory OrderInfo.fromJson(Map<String, dynamic> json) => OrderInfo(
    id: json['id'] as int,
    status: json['status'] as String,
    totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
    tableNumber: json['table_number'] as int,
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String).toLocal()
        : DateTime.now(),
  );
}

/// Провайдер заказов.
///
/// Хранит список заказов в памяти. При изменении вызывает notifyListeners() →
/// HomeScreen (бейдж), OrdersHistoryScreen (список) перестраиваются.
///
/// Заказы **не сохраняются** между перезапусками приложения. Если это
/// потребуется — добавьте _load/_save через SharedPreferences по аналогии
/// с PreferenceProvider (OrderInfo уже умеет toJson/fromJson).
class OrderProvider extends ChangeNotifier {
  // Внутреннее состояние

  /// Список заказов. Новые добавляются в начало (insert(0)),
  /// поэтому самые свежие всегда сверху — удобно в истории заказов.
  final List<OrderInfo> _orders = [];

  // Публичный геттер

  /// Все заказы пользователя. Возвращается сам список — читать только.
  List<OrderInfo> get orders => _orders;

  // Основные операции

  /// Добавить новый заказ.
  ///
  /// Вызывается из CartScreen._placeOrder() после успешного оформления
  /// (и в онлайн-, и в демо-режиме). Insert(0) — новый заказ первым.
  void addOrder(OrderInfo order) {
    _orders.insert(0, order);
    notifyListeners();
  }

  /// Обновить статус существующего заказа.
  ///
  /// Заменяем объект целиком (immutability OrderInfo), потому что
  /// все поля final. Ищем по id, если нашли — создаём копию с новым
  /// статусом и notifyListeners().
  ///
  /// Используется:
  ///   • демо-кнопками «→ Готовится» / «→ Готов» в OrdersHistoryScreen;
  ///   • внутри refreshOrderStatus() после ответа сервера.
  void updateOrderStatus(int orderId, String newStatus) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index != -1) {
      _orders[index] = OrderInfo(
        id: _orders[index].id,
        status: newStatus,
        totalPrice: _orders[index].totalPrice,
        tableNumber: _orders[index].tableNumber,
        createdAt: _orders[index].createdAt,
      );
      notifyListeners();
    }
  }

  /// Отменить заказ (статус → 'отменён').
  ///
  /// Защита от повторной отмены: если заказ уже отменён — ничего не делаем.
  /// Аналогично updateOrderStatus() — создаём новый объект.
  void cancelOrder(int orderId) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index != -1 && _orders[index].status != 'отменён') {
      _orders[index] = OrderInfo(
        id: _orders[index].id,
        status: 'отменён',
        totalPrice: _orders[index].totalPrice,
        tableNumber: _orders[index].tableNumber,
        createdAt: _orders[index].createdAt,
      );
      notifyListeners();
    }
  }

  /// Запросить актуальный статус заказа с сервера.
  ///
  /// Асинхронный: обращается к GET /orders/{id}, берёт поле 'status',
  /// и через updateOrderStatus() обновляет локальное состояние.
  ///
  /// При ошибке (нет сети, 4xx, 5xx) — только debugPrint и выход,
  /// без падения приложения. Это правильно для фоновых обновлений
  /// Потенциальное использование:
  ///   • кнопка «Обновить» в OrdersHistoryScreen;
  ///   • таймер/пуш-уведомления о смене статуса.
  Future<void> refreshOrderStatus(int orderId, String token) async {
    try {
      final details = await ApiService.getOrderDetails(orderId, token);
      final newStatus = details['status'] as String;
      updateOrderStatus(orderId, newStatus);
    } catch (e) {
      debugPrint('Ошибка обновления статуса заказа $orderId: $e');
    }
  }
}