import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_input_fields.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _birthCtrl = TextEditingController();

  String? _error;
  bool _submitted = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _birthCtrl.dispose();
    super.dispose();
  }

  Future<void> _register(AuthProvider auth) async {
    if (auth.isLoading) return;

    setState(() {
      _error = null;
      _submitted = true;
    });

    if (!_formKey.currentState!.validate()) return;

    final ok = await auth.register(
      _emailCtrl.text,
      _passCtrl.text,
      birthDate: birthDateForApi(_birthCtrl.text),
    );

    if (!mounted) return;

    if (ok) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
            (_) => false,
      );
    } else {
      setState(() {
        _error = 'Не удалось зарегистрироваться';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Регистрация'),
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
              textInputAction: TextInputAction.next,

              autofillHints: const [
                AutofillHints.newPassword,
              ],

              validator: (value) {
                if ((value ?? '').isEmpty) {
                  return 'Введите пароль';
                }

                if (value!.length < 6) {
                  return 'Минимум 6 символов';
                }

                return null;
              },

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

            const SizedBox(height: 12),

            TextFormField(
              controller: _birthCtrl,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,

              inputFormatters: const [
                BirthDateFormatter(),
              ],

              validator: validateBirthDate,

              onFieldSubmitted: (_) =>
                  _register(auth),

              decoration: const InputDecoration(
                labelText:
                'Дата рождения (необязательно)',
                hintText: 'ДД.ММ.ГГГГ',
                helperText:
                'Введите 8 цифр, например 22.12.2004',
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
                  : () => _register(auth),

              child: auth.isLoading
                  ? const CircularProgressIndicator(
                color: Colors.white,
              )
                  : const Text('Зарегистрироваться'),
            ),

            const SizedBox(height: 8),

            TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(
                    context,
                    '/login',
                  ),

              child: const Text(
                'Уже есть аккаунт? Войти',
              ),
            ),
          ],
        ),
      ),
    );
  }
}