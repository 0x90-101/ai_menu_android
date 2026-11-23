//Управление корзиной: добавление/удаление/обновление количества блюд, подсчёт общей суммы.
// Импорт пакета Flutter для виджетов и состояния
import 'package:flutter/material.dart';
// Импорт модели блюда
import '../models/dish.dart';
// Импорт модели позиции корзины
import '../models/cart_item.dart';

// Класс провайдера корзины, расширяющий ChangeNotifier
// Отвечает за управление состоянием корзины покупок
class CartProvider extends ChangeNotifier {
  // Приватный список позиций в корзине
  List<CartItem> _items = [];

  // Геттер для получения всех позиций корзины (только для чтения)
  List<CartItem> get items => _items;

  // Геттер для получения количества уникальных позиций в корзине
  // (без учёта количества каждого блюда)
  int get itemCount => _items.length;

  // Геттер для вычисления общей стоимости всех позиций в корзине
  // Использует метод fold для последовательного суммирования
  double get totalPrice => _items.fold(0, (sum, item) => sum + item.totalPrice);

  // Метод для добавления блюда в корзину
  void addToCart(Dish dish) {
    final existingIndex = _items.indexWhere((item) => item.dish.id == dish.id);
    if (existingIndex >= 0) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem(dish: dish));
    }
    notifyListeners();
  }

  // Метод для полного удаления блюда из корзины
  void removeFromCart(int dishId) {
    _items.removeWhere((item) => item.dish.id == dishId);
    notifyListeners();
  }

  // Метод для обновления количества конкретного блюда
  void updateQuantity(int dishId, int newQuantity) {
    final index = _items.indexWhere((item) => item.dish.id == dishId);
    if (index >= 0) {
      if (newQuantity <= 0) {
        _items.removeAt(index);
      } else {
        _items[index].quantity = newQuantity;
      }
      notifyListeners();
    }
  }

  // Метод для полной очистки корзины
  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  // === Дополнительные поля для работы с гостем ===
  int? _guestOrderId;      // числовой ID заказа гостя (для обновления)
  int? _guestOrderDbId;    // для истории (можно использовать тот же)

  void setGuestOrderId(int id) {
    _guestOrderId = id;
  }

  int? get guestOrderId => _guestOrderId;

  void setGuestOrderDbId(int id) {
    _guestOrderDbId = id;
  }

  int? get guestOrderDbId => _guestOrderDbId;

  void clearGuestOrderId() {
    _guestOrderId = null;
    _guestOrderDbId = null;
  }
}