// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт сервиса API для получения деталей заказа
import '../services/api_service.dart';

// Модель данных, представляющая информацию о заказе
class OrderInfo {
  // Уникальный идентификатор заказа
  final int id;

  // Текущий статус заказа (например: "новый", "готовится", "готов", "выдан", "отменён")
  final String status;

  // Общая стоимость заказа
  final double totalPrice;

  // Номер стола, на который сделан заказ
  final int tableNumber;

  // Дата и время создания заказа
  final DateTime createdAt;

  // Конструктор модели заказа
  OrderInfo({
    required this.id,
    required this.status,
    required this.totalPrice,
    required this.tableNumber,
    required this.createdAt,
  });

  // Метод для преобразования объекта заказа в JSON (для отправки на сервер)
  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'total_price': totalPrice,
    'table_number': tableNumber,
    'created_at': createdAt.toIso8601String(), // Преобразуем дату в ISO-строку
  };

  // Фабричный конструктор для создания OrderInfo из JSON (ответ сервера)
  factory OrderInfo.fromJson(Map<String, dynamic> json) {
    return OrderInfo(
      id: json['id'] as int,                      // ID заказа
      status: json['status'] as String,           // Статус
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0, // Цена (безопасное преобразование)
      tableNumber: json['table_number'] as int,   // Номер стола
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal() // Преобразуем в локальное время
          : DateTime.now(), // Если дата отсутствует, используем текущее время
    );
  }
}

// Провайдер для управления заказами (расширяет ChangeNotifier для уведомления виджетов)
class OrderProvider extends ChangeNotifier {
  // Приватный список заказов пользователя
  List<OrderInfo> _orders = [];

  // Геттер для доступа к списку заказов (только чтение)
  List<OrderInfo> get orders => _orders;

  // Добавление нового заказа (в начало списка)
  void addOrder(OrderInfo order) {
    _orders.insert(0, order); // Новый заказ первым в списке
    notifyListeners();        // Уведомляем виджеты об изменении
  }

  // Обновление статуса существующего заказа
  void updateOrderStatus(int orderId, String newStatus) {
    // Ищем индекс заказа с указанным ID
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index != -1) {
      // Создаём новый объект OrderInfo с обновлённым статусом (неизменяемость)
      _orders[index] = OrderInfo(
        id: _orders[index].id,
        status: newStatus,
        totalPrice: _orders[index].totalPrice,
        tableNumber: _orders[index].tableNumber,
        createdAt: _orders[index].createdAt,
      );
      notifyListeners(); // Уведомляем об изменении
    }
  }

  // Отмена заказа (меняем статус на "отменён")
  void cancelOrder(int orderId) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    // Проверяем, что заказ найден и ещё не отменён
    if (index != -1 && _orders[index].status != 'отменён') {
      _orders[index] = OrderInfo(
        id: _orders[index].id,
        status: 'отменён', // Устанавливаем статус "отменён"
        totalPrice: _orders[index].totalPrice,
        tableNumber: _orders[index].tableNumber,
        createdAt: _orders[index].createdAt,
      );
      notifyListeners();
    }
  }

  // Асинхронный метод для обновления статуса заказа с сервера
  Future<void> refreshOrderStatus(int orderId, String token) async {
    try {
      // Получаем детали заказа через API (передаём токен авторизации)
      final details = await ApiService.getOrderDetails(orderId, token);
      final newStatus = details['status'] as String;
      // Обновляем статус локально
      updateOrderStatus(orderId, newStatus);
    } catch (e) {
      // Логируем ошибку, но не прерываем работу приложения
      print('Ошибка обновления статуса заказа $orderId: $e');
    }
  }
}