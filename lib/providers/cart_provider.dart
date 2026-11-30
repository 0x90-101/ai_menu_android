// Провайдер корзины.
//
// Отвечает за:
//   • хранение списка позиций (CartItem);
//   • добавление/удаление/изменение количества блюд;
//   • подсчёт итоговой суммы и количества;
//   • хранение ID «гостевого» заказа (для сценария без аккаунта).
//
// Используется в:
//   • DishCard           — кнопки +/− и добавление в корзину;
//   • CartScreen         — отображение и оформление;
//   • HomeScreen         — бейдж количества на иконке корзины;
//   • MenuScreen / BarScreen / RecommendationsScreen — плашка «в корзине N».
//
// При изменении состояния вызывается notifyListeners() → все подписанные
// виджеты перестраиваются автоматически.

import 'package:flutter/material.dart';
import '../models/dish.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  // Внутреннее состояние

  /// Список позиций в корзине. Хранится в памяти (не в SharedPreferences),
  //  потому что корзина — сессионное состояние: при перезапуске
  //  приложения пользователь, скорее всего, уже не хочет оформлять
  //  прошлый заказ.
  final List<CartItem> _items = [];

  // Публичные геттеры (только для чтения)

  /// Все позиции корзины. Возвращается **сам список**, а не копия,
  /// поэтому виджеты должны читать только (не мутировать!).
  List<CartItem> get items => _items;

  /// Количество **уникальных** позиций (штук блюд, не единиц).
  /// Используется для бейджа на иконке корзины в AppBar.
  /// Пример: 2 Салата + 1 Стейк → itemCount = 2.
  int get itemCount => _items.length;

  /// Итоговая стоимость = сумма totalPrice всех CartItem.
  /// fold — стандартный способ свернуть список в одно значение.
  /// `0.0` — начальное значение, чтобы тип был double.
  double get totalPrice =>
      _items.fold(0.0, (sum, item) => sum + item.totalPrice);

  // Основные операции с корзиной

  /// Добавить блюдо в корзину.
  ///
  /// Логика:
  ///   • если такое блюдо уже есть (по id) — увеличиваем quantity на 1;
  ///   • если нет — создаём новый CartItem с quantity = 1.
  ///
  /// id сравнивается, а не объект Dish — потому что Dish может быть
  /// разными экземплярами (из меню, из бара, из рекомендаций),
  /// но id у них одинаковый.
  void addToCart(Dish dish) {
    final existingIndex =
    _items.indexWhere((item) => item.dish.id == dish.id);

    if (existingIndex >= 0) {
      // Уже в корзине — просто +1
      _items[existingIndex].quantity++;
    } else {
      // Новая позиция — quantity по умолчанию = 1 (см. CartItem)
      _items.add(CartItem(dish: dish));
    }
    notifyListeners(); // обновляем бейджи и CartScreen
  }

  /// Полностью удалить позицию из корзины (независимо от количества).
  /// Используется, если, например, в CartScreen нажать «удалить»
  /// на строке блюда.
  void removeFromCart(int dishId) {
    _items.removeWhere((item) => item.dish.id == dishId);
    notifyListeners();
  }

  /// Установить конкретное количество для блюда.
  ///
  /// Логика:
  ///   • если newQuantity <= 0 — удаляем позицию (это же удаление
  ///     через кнопку «−» в DishCard, когда останавливаемся на 1);
  ///   • иначе — присваиваем новое значение quantity.
  ///
  /// Если блюда нет в корзине — ничего не делает (index = -1 → пропуск).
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

  /// Полностью очистить корзину.
  /// Вызывается в CartScreen после успешного оформления заказа.
  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  // Гостевой заказ (без аккаунта)
  //
  // Зачем это нужно:
  //   Когда гость (без аккаунта) оформляет заказ, сервер возвращает
  //   ID заказа. Если гость потом вернётся и добавит ещё блюда —
  //   нужно обновить **тот же** заказ, а не создавать новый
  //   Для этого храним два ID:
  //     • guestOrderId   — ID, который вернул сервер при создании;
  //     • guestOrderDbId — «внутренний» ID заказа в БД (для истории).
  //   Обычно они совпадают, но бывают разные форматы — оставляем оба.


  int? _guestOrderId;
  int? _guestOrderDbId;

  /// Установить ID гостевого заказа (возвращается сервером).
  void setGuestOrderId(int id) => _guestOrderId = id;

  /// Получить ID гостевого заказа (null, если заказа ещё нет).
  int? get guestOrderId => _guestOrderId;

  /// Установить ID заказа в БД (для истории).
  void setGuestOrderDbId(int id) => _guestOrderDbId = id;

  /// Получить ID заказа в БД.
  int? get guestOrderDbId => _guestOrderDbId;

  /// Сбросить оба ID (например, после успешного оформления или выхода).
  void clearGuestOrderId() {
    _guestOrderId = null;
    _guestOrderDbId = null;
  }
}