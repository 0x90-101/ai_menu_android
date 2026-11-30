// Провайдер предпочтений пользователя.
//
// Отвечает за:
//   • хранение анкеты: возраст, аллергии, диета, стиль, категория визита;
//   • сохранение в SharedPreferences (переживает перезапуск);
//   • фильтрацию блюд через isAllowed() — единая точка правды
//     для меню, бара, рекомендаций и карточек DishCard.
//
// Почему это ключевой провайдер для персонализации:
//   • MenuScreen / BarScreen / RecommendationsScreen — фильтруют через isAllowed;
//   • DishCard — блокирует кнопку «+» для неподходящих блюд;
//   • BarScreen — скрывает алкоголь, если возраст < 18;
//   • SurveyScreen — редактирует значения через setAge/setDiet/toggleAllergy и т.д.;
//   • HomeScreen / ProfileScreen — показывают текущие значения.
//
// В отличие от AuthProvider, эти настройки — **локальные** (клиентские).
// Они не отправляются на сервер по умолчанию.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/dish.dart';

class PreferenceProvider extends ChangeNotifier {
  // Приватное состояние (значения по умолчанию)

  /// Возраст пользователя. По умолчанию 18 — безопасное значение:
  /// гость без анкеты не увидит алкоголь, но не получит и «0 лет».
  int _age = 18;

  /// Множество аллергий ('Рыба', 'Молоко', 'Орехи', 'Глютен').
  /// Set — потому что уникальность важна, и операции contains/add/remove O(1).
  final Set<String> _allergies = {};

  /// Режим питания: 'Обычное', 'ПП', 'Вегетарианство', 'Сыроедение', 'Другое'.
  String _dietType = 'Обычное';

  /// Стиль приёма пищи: 'Быстрое питание', 'Романтический ужин',
  /// 'Дружеская вечеринка', 'Другое'.
  String _diningStyle = 'Быстрое питание';

  /// Категория визита: 'Завтрак', 'Обед', 'Ужин', … Пустая строка = не выбрана.
  String _visitCategory = '';

  // Публичные геттеры (только для чтения)

  int get age => _age;

  /// Возвращает **неизменяемую** обёртку над Set — защита от мутации
  /// снаружи. Если нужен List — используйте `allergies.toList()`.
  Set<String> get allergies => Set.unmodifiable(_allergies);

  String get dietType => _dietType;
  String get diningStyle => _diningStyle;
  String get visitCategory => _visitCategory;

  /// Может ли пользователь заказывать алкоголь (18+).
  /// Используется в BarScreen и внутри isAllowed().
  bool get canOrderAlcohol => _age >= 18;

  // Инициализация: загрузка сохранённых значений

  /// При создании провайдера сразу подгружаем сохранённые настройки.
  /// Пользователь возвращается → видит свою анкету, не заполняет заново.
  PreferenceProvider() {
    _load();
  }

  /// Читает все ключи из SharedPreferences и обновляет поля.
  /// Вызывается один раз в конструкторе.
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();

    // Для каждого ключа — дефолт на случай первого запуска.
    _age = p.getInt('pref_age') ?? 18;
    _allergies
      ..clear()
      ..addAll(p.getStringList('pref_allergies') ?? const []);
    _dietType = p.getString('pref_diet') ?? 'Обычное';
    _diningStyle = p.getString('pref_style') ?? 'Быстрое питание';
    _visitCategory = p.getString('pref_category') ?? '';

    notifyListeners(); // UI обновится, когда загрузка завершится
  }

  // Сохранение в SharedPreferences

  /// Пишет все текущие значения в SharedPreferences.
  ///
  /// Вызывается из каждого сеттера — то есть при каждом изменении
  /// анкеты (слайдер, чип, dropdown) настройки сразу сохраняются.
  /// При перезапуске приложения анкета восстанавливается.
  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('pref_age', _age);
    await p.setStringList('pref_allergies', _allergies.toList());
    await p.setString('pref_diet', _dietType);
    await p.setString('pref_style', _diningStyle);
    await p.setString('pref_category', _visitCategory);
  }

  // Сеттеры: изменяют поле + сохраняют + уведомляют
  //
  // Шаблон везде одинаковый:
  //   1) присвоить новое значение;
  //   2) сохранить в SharedPreferences (async, не ждём — не критично);
  //   3) notifyListeners() → все подписанные виджеты обновятся.
  //
  // SharedPreferences.setX не блокирует UI: запись идёт в фоне,
  // поэтому не делаем _persist() await перед notifyListeners().
  // Если приложение упадёт сразу после setAge — потеряется только
  // последнее изменение, но не UI.

  void setAge(int v) {
    _age = v;
    _persist();
    notifyListeners();
  }

  void setDiet(String v) {
    _dietType = v;
    _persist();
    notifyListeners();
  }

  void setDiningStyle(String v) {
    _diningStyle = v;
    _persist();
    notifyListeners();
  }

  void setVisitCategory(String v) {
    _visitCategory = v;
    _persist();
    notifyListeners();
  }

  /// Переключить аллергию: если уже есть — убрать, если нет — добавить.
  /// Тернарный оператор для компактности. По сути:
  ///   if (_allergies.contains(a)) _allergies.remove(a);
  ///   else _allergies.add(a);
  void toggleAllergy(String a) {
    _allergies.contains(a) ? _allergies.remove(a) : _allergies.add(a);
    _persist();
    notifyListeners();
  }

  // Главный фильтр: можно ли показывать блюдо пользователю

  /// Проверка, подходит ли блюдо с учётом предпочтений.
  ///
  /// Возвращает false, если блюдо нужно СКРЫТЬ. Логика по порядку:
  ///
  /// 1. Аллергии:
  ///    • есть тег 'Рыба' и аллергия на рыбу → false;
  ///    • есть тег 'Молоко' и аллергия на молоко → false;
  ///    • есть тег 'Орехи' и аллергия на орехи → false;
  ///    • есть тег 'Глютен' и аллергия на глютен → false.
  ///
  /// 2. Алкоголь:
  ///    • если блюдо алкогольное и возраст < ageLimit (обычно 18) → false.
  ///
  /// 3. Вегетарианство:
  ///    • если диета 'Вегетарианство', блюдо НЕ помечено тегом
  ///      'Вегетарианство' и в названии нет 'салат' / 'поке' / 'омлет'
  ///      → false. Это эвристика, чтобы «Салат Цезарь» не скрывался
  ///      в вегетарианском режиме (хотя в нём есть курица — упрощение).
  ///
  /// Используется в:
  ///   • MenuScreen / BarScreen / RecommendationsScreen — фильтрация списка;
  ///   • DishCard — блокировка кнопки «+».
  bool isAllowed(Dish dish) {
    // 1. Аллергии
    if (dish.tags.contains('Рыба') && _allergies.contains('Рыба')) return false;
    if (dish.tags.contains('Молоко') && _allergies.contains('Молоко')) return false;
    if (dish.tags.contains('Орехи') && _allergies.contains('Орехи')) return false;
    if (dish.tags.contains('Глютен') && _allergies.contains('Глютен')) return false;

    // 2. Алкоголь (18+)
    if (dish.alcohol && _age < (dish.ageLimit ?? 18)) return false;

    // 3. Вегетарианство (эвристика по названию)
    if (_dietType == 'Вегетарианство' &&
        !dish.tags.contains('Вегетарианство') &&
        !dish.name.toLowerCase().contains('салат') &&
        !dish.name.toLowerCase().contains('поке') &&
        !dish.name.toLowerCase().contains('омлет')) {
      return false;
    }

    return true;
  }
}