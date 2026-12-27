import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dish.dart';
import 'auth_provider.dart';

class PreferenceProvider extends ChangeNotifier {
  final SharedPreferences _storage;
  final AuthProvider _auth;

  bool get darkMode => _storage.getBool('restaurant_dark') ?? false;

  Future<void> toggleTheme() async {
    await _storage.setBool('restaurant_dark', !darkMode);
    notifyListeners();
  }

  String? _accountKey;

  int _guestAge = 0;

  final Set<String> _allergies = {};
  final Map<int, String> _favorites = {};

  String _dietType = 'Обычное';
  String _diningStyle = 'Быстрое питание';
  String _visitCategory = '';

  PreferenceProvider(
      this._storage,
      this._auth,
      ) {
    _accountKey = _auth.accountKey;
    _load();
    _auth.addListener(_onAuthChanged);
  }

  bool get isGuest => !_auth.isAuthenticated;

  int get age {
    if (_auth.isAuthenticated) {
      return _auth.age ?? 0;
    }
    return _guestAge;
  }

  bool get hasKnownAge =>
      _auth.isAuthenticated
          ? _auth.age != null
          : _guestAge > 0;

  Set<String> get allergies =>
      Set.unmodifiable(_allergies);

  String get dietType => _dietType;

  String get diningStyle => _diningStyle;

  String get visitCategory => _visitCategory;

  bool get canOrderAlcohol =>
      hasKnownAge && age >= 18;

  bool get canSaveFavorites =>
      _auth.isAuthenticated && _accountKey != null;

  Map<int, String> get favorites =>
      Map.unmodifiable(_favorites);

  int get favoritesCount => _favorites.length;

  String? get _storageKey {
    final key = _accountKey;

    if (key == null) return null;

    return 'preferences_v2_${Uri.encodeComponent(key)}';
  }

  void _reset() {
    _guestAge = 0;
    _allergies.clear();
    _favorites.clear();

    _dietType = 'Обычное';
    _diningStyle = 'Быстрое питание';
    _visitCategory = '';
  }

  void _onAuthChanged() {
    final nextAccount = _auth.accountKey;

    if (_accountKey != nextAccount) {
      _accountKey = nextAccount;
      _reset();
      _load();
    }

    notifyListeners();
  }

  void _load() {
    final key = _storageKey;

    if (key == null) return;

    final raw = _storage.getString(key);

    if (raw == null) return;

    try {
      final data =
      jsonDecode(raw) as Map<String, dynamic>;

      final savedAllergies = data['allergies'];

      if (savedAllergies is List) {
        _allergies
          ..clear()
          ..addAll(savedAllergies.whereType<String>());
      }

      const diets = [
        'Обычное',
        'ПП',
        'Вегетарианство',
        'Сыроедение',
        'Другое',
      ];

      const styles = [
        'Быстрое питание',
        'Романтический ужин',
        'Дружеская вечеринка',
        'Другое',
      ];

      final diet = data['diet'];

      if (diet is String && diets.contains(diet)) {
        _dietType = diet;
      }

      final style = data['style'];

      if (style is String && styles.contains(style)) {
        _diningStyle = style;
      }

      final category = data['category'];

      if (category is String &&
          category != 'Прогулочный перерыв') {
        _visitCategory = category;
      }

      final savedFavorites = data['favorites'];

      if (savedFavorites is Map) {
        _favorites.clear();

        for (final entry in savedFavorites.entries) {
          final id = int.tryParse(entry.key.toString());
          final name = entry.value;

          if (id != null && id > 0 && name is String) {
            _favorites[id] = name;
          }
        }
      }
    } catch (e) {
      debugPrint('Preference load error: $e');
    }
  }

  Future<void> _persist() async {
    final key = _storageKey;

    if (key == null) return;

    final data = jsonEncode({
      'allergies': _allergies.toList(),
      'diet': _dietType,
      'style': _diningStyle,
      'category': _visitCategory,
      'favorites': _favorites.map(
            (id, name) => MapEntry(id.toString(), name),
      ),
    });

    try {
      await _storage.setString(key, data);
    } catch (e) {
      debugPrint('Preference save error: $e');
    }
  }

  void _changed() {
    _persist();
    notifyListeners();
  }

  void setAge(int value) {
    if (_auth.isAuthenticated) return;

    _guestAge = value.clamp(0, 120).toInt();

    notifyListeners();
  }

  void setDiet(String value) {
    _dietType = value;
    _changed();
  }

  void setDiningStyle(String value) {
    _diningStyle = value;
    _changed();
  }

  void setVisitCategory(String value) {
    _visitCategory = value;
    _changed();
  }

  void toggleAllergy(String value) {
    if (_allergies.contains(value)) {
      _allergies.remove(value);
    } else {
      _allergies.add(value);
    }

    _changed();
  }

  bool isFavorite(Dish dish) {
    return _favorites[dish.id] == dish.name;
  }

  void toggleFavorite(Dish dish) {
    if (!canSaveFavorites ||
        dish.id <= 0 ||
        dish.alcohol) {
      return;
    }

    if (isFavorite(dish)) {
      _favorites.remove(dish.id);
    } else {
      _favorites[dish.id] = dish.name;
    }

    _changed();
  }

  void removeFavorite(int dishId) {
    if (!canSaveFavorites) return;

    _favorites.remove(dishId);
    _changed();
  }

  bool isAllowed(Dish dish) {
    final tags = dish.tags
        .map((tag) => tag.trim().toLowerCase())
        .toSet();

    for (final allergy in _allergies) {
      final normalizedAllergy = allergy.trim().toLowerCase();
      // The server returns authoritative safety tags for custom allergies:
      // `без X` and `с X`. Keep the client-side guard consistent with them.
      if (tags.contains(normalizedAllergy) ||
          tags.contains('с $normalizedAllergy') ||
          tags.any((tag) => tag.startsWith('с $normalizedAllergy '))) {
        return false;
      }
    }

    if (dish.alcohol) {
      if (!canOrderAlcohol ||
          age < (dish.ageLimit ?? 18)) {
        return false;
      }
    }

    if (_dietType == 'Вегетарианство' &&
        !tags.contains('вегетарианство')) {
      return false;
    }

    return true;
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
