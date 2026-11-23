// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
// Импорт пакета provider для доступа к состоянию
import 'package:provider/provider.dart';
// Импорт провайдера аутентификации
import '../providers/auth_provider.dart';
// Импорт моделей аутентификации (RegisterRequest и др.)
import '../models/auth_request.dart';

// StatefulWidget экран регистрации (требует состояние для контроллеров, выбора даты и видимости пароля)
class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

// Состояние для экрана регистрации
class _RegisterScreenState extends State<RegisterScreen> {
  // Ключ для валидации формы
  final _formKey = GlobalKey<FormState>();

  // Контроллер для поля ввода email
  final _emailController = TextEditingController();

  // Контроллер для поля ввода пароля
  final _passwordController = TextEditingController();

  // Контроллер для поля подтверждения пароля
  final _confirmController = TextEditingController();

  // Контроллер для поля ввода даты рождения (текстовое поле только для чтения)
  final _birthDateController = TextEditingController();

  // Выбранная дата рождения (объект DateTime)
  DateTime? _selectedBirthDate;

  // Флаг для скрытия/отображения пароля
  bool _obscurePassword = true;

  // Приватный метод для выбора даты рождения через стандартный DatePicker
  Future<void> _selectBirthDate(BuildContext context) async {
    // Показываем диалог выбора даты
    // initialDate: текущая выбранная дата или 18 лет назад (по умолчанию)
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900), // Минимальная дата (1900 год)
      lastDate: DateTime.now(),   // Максимальная дата (сегодня)
    );

    // Если пользователь выбрал дату
    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
        // Записываем в текстовое поле строку в формате YYYY-MM-DD
        _birthDateController.text = picked.toIso8601String().split('T')[0];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Получаем доступ к провайдеру аутентификации
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      // Верхняя панель
      appBar: AppBar(title: const Text('Регистрация')),
      // Основное содержимое с отступами (используем ListView для прокрутки при маленькой клавиатуре)
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey, // Привязываем ключ для валидации формы
          child: ListView(
            children: [
              // Поле ввода email
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress, // Удобная клавиатура для email
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
                // Валидатор email
                validator: (value) {
                  if (value!.isEmpty) return 'Введите email';
                  if (!value.contains('@')) return 'Введите корректный email';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Поле ввода пароля
              TextFormField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Пароль',
                  prefixIcon: const Icon(Icons.lock),
                  // Кнопка переключения видимости пароля
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  border: const OutlineInputBorder(),
                ),
                obscureText: _obscurePassword, // Скрываем пароль точками
                validator: (value) {
                  if (value!.isEmpty) return 'Введите пароль';
                  if (value.length < 6) return 'Пароль не менее 6 символов';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Поле подтверждения пароля
              TextFormField(
                controller: _confirmController,
                decoration: const InputDecoration(
                  labelText: 'Подтверждение пароля',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
                obscureText: _obscurePassword, // Также скрываем ввод
                validator: (value) {
                  if (value != _passwordController.text) return 'Пароли не совпадают';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Поле для выбора даты рождения (необязательное)
              TextFormField(
                controller: _birthDateController,
                readOnly: true, // Только для чтения, редактируется через календарь
                onTap: () => _selectBirthDate(context), // При нажатии открываем DatePicker
                decoration: const InputDecoration(
                  labelText: 'Дата рождения (необязательно)',
                  prefixIcon: Icon(Icons.cake),
                  suffixIcon: Icon(Icons.calendar_today),
                  border: OutlineInputBorder(),
                ),
                // Валидатор для даты рождения (если поле заполнено)
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final date = DateTime.tryParse(value);
                    if (date == null) return 'Некорректная дата';
                    final age = DateTime.now().difference(date).inDays ~/ 365;
                    if (age < 1 || age > 120) return 'Возраст должен быть от 1 до 120 лет';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Условный рендеринг: индикатор загрузки или кнопка регистрации
              if (authProvider.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                ElevatedButton(
                  onPressed: () async {
                    // Валидируем форму перед отправкой
                    if (_formKey.currentState!.validate()) {
                      // Пытаемся зарегистрироваться
                      final success = await authProvider.register(
                        _emailController.text.trim(), // Удаляем лишние пробелы
                        _passwordController.text,
                        birthDate: _birthDateController.text.isNotEmpty ? _birthDateController.text : null,
                      );

                      // Если регистрация успешна
                      if (success) {
                        // Переходим на главный экран и удаляем текущий из истории
                        Navigator.pushReplacementNamed(context, '/home');
                      } else {
                        // Показываем уведомление об ошибке
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Ошибка регистрации. Возможно, email уже существует.')),
                        );
                      }
                    }
                  },
                  child: const Text('Зарегистрироваться'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50), // Кнопка на всю ширину
                  ),
                ),

              // Текстовая кнопка для перехода к экрану входа
              TextButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                child: const Text('Уже есть аккаунт? Войти'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}