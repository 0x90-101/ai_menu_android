// Экран входа в аккаунт.
//
// Что делает:
//   • два поля: email и пароль;
//   • кнопка «Войти» → AuthProvider.login(email, password);
//   • при успехе — переход на /home, при ошибке — красный текст;
//   • кнопка «Нет аккаунта? Зарегистрироваться» → /register.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Контроллеры полей
  // TextEditingController хранит текст в поле, позволяет читать и очищать.
  // dispose() обязателен — иначе утечка памяти.
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  /// Текст ошибки под полями. null — ошибки нет.
  /// Показывается, если login вернул false (неверные данные / сеть).
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Подписка на AuthProvider: при _isLoading → true кнопка показывает
    // спиннер и блокируется. При false — снова активна.
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Вход')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Email
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress, // цифровая раскладка с @
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),

          // Пароль
          TextField(
            controller: _passCtrl,
            obscureText: true, // точки вместо символов
            decoration: const InputDecoration(labelText: 'Пароль'),
          ),

          // Сообщение об ошибке
          // if-со-spread: показываем блок только если _error != null
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: Colors.red),
            ),
          ],

          const SizedBox(height: 18),

          // Кнопка «Войти»
          FilledButton(
            // Если идёт загрузка — блокируем кнопку (onPressed: null).
            // Иначе — вызываем _login с текущими значениями полей.
            onPressed: auth.isLoading
                ? null
                : () async {
              final ok = await auth.login(
                _emailCtrl.text.trim(), // trim — убирает пробелы
                _passCtrl.text,          // пароль НЕ trim'им (может содержать пробел)
              );

              // Между await и навигацией — защита от async-краша.
              if (!mounted) return;

              if (ok) {
                // Успех — на /home. pushNamedAndRemoveUntil
                // очищает стек (чтобы back не вёл на /login).
                Navigator.pushNamedAndRemoveUntil(
                    context, '/home', (_) => false);
              } else {
                setState(() => _error = 'Не удалось войти');
              }
            },
            // Спиннер, пока идёт запрос, иначе текст «Войти».
            child: auth.isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Войти'),
          ),

          const SizedBox(height: 8),

          // Ссылка на регистрацию
          // pushReplacementNamed, а не pushNamed: не нужно держать
          // /login в стеке, если пользователь пошёл регистрироваться.
          TextButton(
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/register'),
            child: const Text('Нет аккаунта? Зарегистрироваться'),
          ),
        ],
      ),
    );
  }
}