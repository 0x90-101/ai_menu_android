import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/auth_request.dart';

class AuthProvider extends ChangeNotifier {
  final SharedPreferences _storage;

  String? _token;
  String? _email;
  String? _birthDate;
  int? _userId;
  String? _accountId;

  bool _isLoading = false;

  AuthProvider(this._storage) {
    _restore();
  }

  String? get token => _token;
  String? get email => _email;
  String? get birthDate => _birthDate;
  int? get userId => _userId;

  bool get isLoading => _isLoading;

  bool get isAuthenticated =>
      _token != null && _token!.isNotEmpty;

  String? get accountKey {
    if (!isAuthenticated) return null;

    final id = _accountId;

    if (id != null && id.isNotEmpty) {
      return '${ApiService.baseUrl}|id:$id';
    }

    final email = _email;

    if (email != null && email.isNotEmpty) {
      return '${ApiService.baseUrl}|email:$email';
    }

    return null;
  }

  void _restore() {
    _token = _storage.getString('auth_token');

    if (!isAuthenticated) return;

    _email = _storage.getString('user_email');
    _birthDate = _storage.getString('user_birth_date');
    _userId = _storage.getInt('user_id');

    _accountId =
        _storage.getString('auth_account_id') ??
            _userId?.toString();
  }

  Future<void> _save(
      AuthResponse response, {
        String? submittedBirthDate,
      }) async {
    final birth =
        response.birthDate ?? submittedBirthDate;

    final id = response.userId;
    final numericId = int.tryParse(id);

    await _storage.setString(
      'auth_token',
      response.accessToken,
    );

    await _storage.setString(
      'user_email',
      response.email,
    );

    if (birth != null && birth.isNotEmpty) {
      await _storage.setString(
        'user_birth_date',
        birth,
      );
    } else {
      await _storage.remove('user_birth_date');
    }

    if (numericId != null) {
      await _storage.setInt('user_id', numericId);
    } else {
      await _storage.remove('user_id');
    }

    if (id.isNotEmpty) {
      await _storage.setString(
        'auth_account_id',
        id,
      );
    } else {
      await _storage.remove('auth_account_id');
    }

    _token = response.accessToken;
    _email = response.email;
    _birthDate = birth;
    _userId = numericId;
    _accountId = id.isEmpty ? null : id;

    notifyListeners();
  }

  Future<bool> login(
      String email,
      String password,
      ) async {
    if (_isLoading) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.login(
        email,
        password,
      );

      if (!response.success ||
          response.accessToken.isEmpty) {
        return false;
      }

      await _save(response);

      return true;
    } catch (e) {
      debugPrint('Login error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register(
      String email,
      String password, {
        String? birthDate,
      }) async {
    if (_isLoading) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.register(
        email,
        password,
        birthDate: birthDate,
      );

      if (!response.success ||
          response.accessToken.isEmpty) {
        return false;
      }

      await _save(
        response,
        submittedBirthDate: birthDate,
      );

      return true;
    } catch (e) {
      debugPrint('Register error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _storage.remove('auth_token');
    await _storage.remove('user_email');
    await _storage.remove('user_birth_date');
    await _storage.remove('user_id');
    await _storage.remove('auth_account_id');

    _token = null;
    _email = null;
    _birthDate = null;
    _userId = null;
    _accountId = null;

    notifyListeners();
  }

  int? get age {
    final value = _birthDate;

    if (value == null) return null;

    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})$',
    ).firstMatch(value);

    if (match == null) return null;

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);

    final birth = DateTime(year, month, day);

    if (birth.year != year ||
        birth.month != month ||
        birth.day != day) {
      return null;
    }

    final now = DateTime.now();
    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    if (birth.isAfter(today)) return null;

    int result = today.year - birth.year;

    if (today.month < birth.month ||
        (today.month == birth.month &&
            today.day < birth.day)) {
      result--;
    }

    if (result < 0 || result > 120) {
      return null;
    }

    return result;
  }

  bool get canOrderAlcohol =>
      isAuthenticated && (age ?? 0) >= 18;
}