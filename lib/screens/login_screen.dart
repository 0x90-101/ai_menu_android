import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_input_fields.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String? _error;
  bool _submitted = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login(AuthProvider auth) async {
    if (auth.isLoading) return;

    setState(() {
      _error = null;
      _submitted = true;
    });

    if (!_formKey.currentState!.validate()) return;

    final ok = await auth.login(
      _emailCtrl.text,
      _passCtrl.text,
    );

    if (!mounted) return;

    if (ok) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
            (_) => false,
      );
    } else {
      setState(() => _error = 'Не удалось войти');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Вход'),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            AuthEmailField(controller: _emailCtrl),

            const SizedBox(height: 12),

            TextFormField(
              controller: _passCtrl,
              obscureText: _hidePassword,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],

              validator: (value) =>
              (value ?? '').isEmpty
                  ? 'Введите пароль'
                  : null,

              onFieldSubmitted: (_) => _login(auth),

              decoration: InputDecoration(
                labelText: 'Пароль',

                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? 'Показать пароль'
                      : 'Скрыть пароль',

                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),

                  onPressed: () {
                    setState(() {
                      _hidePassword = !_hidePassword;
                    });
                  },
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: Colors.red,
                ),
              ),
            ],

            const SizedBox(height: 18),

            FilledButton(
              onPressed: auth.isLoading
                  ? null
                  : () => _login(auth),

              child: auth.isLoading
                  ? const CircularProgressIndicator(
                color: Colors.white,
              )
                  : const Text('Войти'),
            ),

            const SizedBox(height: 8),

            TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(
                    context,
                    '/register',
                  ),

              child: const Text(
                'Нет аккаунта? Зарегистрироваться',
              ),
            ),
          ],
        ),
      ),
    );
  }
}