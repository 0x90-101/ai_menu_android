// Экран регистрации.
//
// Что делает:
//   • три поля: email, пароль, дата рождения (опционально);
//   • кнопка «Зарегистрироваться» → AuthProvider.register(email, password, birthDate);
//   • при успехе — переход на /home (с очисткой стека);
//   • при ошибке — красный текст под полями;
//   • кнопка «Уже есть аккаунт? Войти» → /login.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Контроллеры полей
  final _emailCtrl = TextEditingController(); // email
  final _passCtrl = TextEditingController();  // пароль (obscureText)
  final _birthCtrl = TextEditingController(); // дата рождения YYYY-MM-DD

  /// Текст ошибки. null — ошибки нет. Показывается под полями.
  /// Сбрасывается вручную при повторном нажатии «Зарегистрироваться».
  String? _error;

  @override
  void dispose() {
    // Освобождаем все контроллеры, иначе Flutter выдаст warning
    // «A TextEditingController was used after being disposed».
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _birthCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // watch — при _isLoading = true кнопка блокируется и показывает спиннер,
    // при false — снова активна.
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Регистрация')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Email
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),

          // Пароль
          TextField(
            controller: _passCtrl,
            obscureText: true, // точки вместо символов
            decoration: const InputDecoration(labelText: 'Пароль'),
          ),
          const SizedBox(height: 12),

          // Дата рождения
          // Формат YYYY-MM-DD. Если пусто — birthDate = null,
          // сервер примет это как «не указано».
          TextField(
            controller: _birthCtrl,
            decoration: const InputDecoration(
              labelText: 'Дата рождения (YYYY-MM-DD)',
            ),
          ),

          // Сообщение об ошибке
          // if-со-spread: показываем только если _error != null.
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: Colors.red),
            ),
          ],

          const SizedBox(height: 18),

          // Кнопка «Зарегистрироваться»
          FilledButton(
            // Блокируем, пока идёт запрос (auth.isLoading == true)
            onPressed: auth.isLoading
                ? null
                : () async {
              // 1) Сброс старой ошибки — при новой попытке
              setState(() => _error = null);

              // 2) Вызов API
              final ok = await auth.register(
                _emailCtrl.text.trim(), // email — trim
                _passCtrl.text,          // пароль НЕ trim
                // birthDate: пустая строка → null
                // (на сервер уйдёт как отсутствующее поле)
                birthDate: _birthCtrl.text.trim().isEmpty
                    ? null
                    : _birthCtrl.text.trim(),
              );

              // 3) Защита от async-краша: пользователь мог нажать back
              //    пока шёл запрос → LoginScreen удалён из дерева.
              if (!mounted) return;

              // 4) Результат
              if (ok) {
                // Успех — на /home, очищая стек.
                // Back из /home = выход из приложения (Android),
                // а не возврат на форму регистрации.
                Navigator.pushNamedAndRemoveUntil(
                    context, '/home', (_) => false);
              } else {
                setState(
                        () => _error = 'Не удалось зарегистрироваться');
              }
            },

            child: auth.isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Зарегистрироваться'),
          ),

          const SizedBox(height: 8),

          // Ссылка на вход
          // если пользователь пошёл входить. Back из /login → /home или '/'.
          TextButton(
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/login'),
            child: const Text('Уже есть аккаунт? Войти'),
          ),
        ],
      ),
    );
  }
}