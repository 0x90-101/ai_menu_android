// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт провайдера аутентификации
import '../providers/auth_provider.dart';

// StatefulWidget экран входа (требует состояние для контроллеров и видимости пароля)
class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

// Состояние для экрана входа
class _LoginScreenState extends State<LoginScreen> {
  // Ключ для валидации формы
  final _formKey = GlobalKey<FormState>();

  // Контроллер для поля ввода email
  final _emailController = TextEditingController();

  // Контроллер для поля ввода пароля
  final _passwordController = TextEditingController();

  // Флаг для скрытия/отображения пароля
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    // Получаем доступ к провайдеру аутентификации
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      // Фоновый цвет экрана (фирменный тёмно-зелёный)
      backgroundColor: const Color(0xFF1B4332),
      // Верхняя панель
      appBar: AppBar(
        title: const Text('Вход'),
        backgroundColor: Colors.transparent, // Прозрачный фон (виден цвет Scaffold)
        elevation: 0, // Убираем тень
      ),
      // Основное содержимое с отступами
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey, // Привязываем ключ для валидации
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center, // Центрируем по вертикали
            children: [
              // Поле ввода email
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress, // Удобная клавиатура для email
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email), // Иконка слева
                  border: OutlineInputBorder(), // Рамка с закруглениями
                ),
                // Валидатор поля email
                validator: (value) {
                  if (value!.isEmpty) return 'Введите email';
                  if (!value.contains('@')) return 'Введите корректный email';
                  return null; // Валидация пройдена
                },
              ),
              SizedBox(height: 16), // Отступ

              // Поле ввода пароля
              TextFormField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Пароль',
                  prefixIcon: Icon(Icons.lock), // Иконка замка слева
                  // Иконка-кнопка для переключения видимости пароля
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  border: OutlineInputBorder(),
                ),
                obscureText: _obscurePassword, // Скрываем пароль точками
                validator: (value) => value!.isEmpty ? 'Введите пароль' : null,
              ),
              SizedBox(height: 24), // Отступ

              // Условный рендеринг: индикатор загрузки или кнопка входа
              if (authProvider.isLoading)
                CircularProgressIndicator() // Кружок загрузки
              else
                ElevatedButton(
                  onPressed: () async {
                    // Валидируем форму перед отправкой
                    if (_formKey.currentState!.validate()) {
                      // Пытаемся выполнить вход
                      final success = await authProvider.login(
                        _emailController.text.trim(), // Удаляем лишние пробелы
                        _passwordController.text,
                      );

                      // Если вход успешен
                      if (success) {
                        // Переходим на главный экран и удаляем текущий из истории
                        Navigator.pushReplacementNamed(context, '/home');
                      }
                      // Если ошибка
                      else {
                        // Показываем всплывающее уведомление об ошибке
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Неверный email или пароль')),
                        );
                      }
                    }
                  },
                  child: Text('Войти'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 50), // Кнопка на всю ширину
                  ),
                ),
              SizedBox(height: 16), // Отступ
            ],
          ),
        ),
      ),
    );
  }
}