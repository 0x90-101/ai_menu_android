// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';

// Экран выбора роли (гость или авторизованный пользователь)
// Это стартовый экран приложения
class RoleScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Основной контейнер с градиентным фоном
      body: Container(
        decoration: BoxDecoration(
          // Градиент из трёх оттенков зелёного (фирменные цвета приложения)
          gradient: LinearGradient(
            colors: [
              const Color(0xFF1B4332),  // Тёмно-зелёный
              const Color(0xFF2D6A4F),  // Средне-зелёный
              const Color(0xFF081C15)   // Почти чёрный с оттенком зелёного
            ],
            begin: Alignment.topLeft,     // Градиент начинается сверху слева
            end: Alignment.bottomRight,   // Заканчивается снизу справа
          ),
        ),
        // SafeArea учитывает системные области (статус-бар, вырез экрана)
        child: SafeArea(
          child: Column(
            children: [
              // Верхняя декоративная часть с логотипом и названием (занимает 2/3 высоты)
              Expanded(
                flex: 2,  // Коэффициент растяжения (2 части из 3)
                child: Center(
                  child: TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, double value, child) {
                      return Transform.scale(
                        scale: value,      // Анимация масштаба от 0 к 1
                        child: Opacity(
                          opacity: value,  // Анимация прозрачности
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Круглый контейнер с иконкой ресторана
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD166).withOpacity(0.15), // Полупрозрачный золотистый
                            shape: BoxShape.circle, // Круглая форма
                          ),
                          child: const Icon(
                            Icons.restaurant,
                            size: 70,
                            color: Color(0xFFFFD166), // Золотистый цвет
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Название приложения "РЕСТОРАН"
                        const Text(
                          'РЕСТОРАН',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 4,  // Межбуквенный интервал
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Декоративная полоска под названием
                        Container(
                          width: 60,
                          height: 3,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD166),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Нижняя часть с кнопками выбора роли (занимает 1/3 высоты)
              Expanded(
                flex: 1,  // Коэффициент растяжения (1 часть из 3)
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      // Кнопка "Я гость" (основная, с золотистым фоном)
                      TweenAnimationBuilder(
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, double value, child) {
                          return Transform.translate(
                            offset: Offset(0, 50 * (1 - value)), // Сдвиг снизу вверх
                            child: Opacity(
                              opacity: value, // Плавное появление
                              child: child,
                            ),
                          );
                        },
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              // Переход на главный экран (режим гостя)
                              Navigator.pushReplacementNamed(context, '/home');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD166), // Золотистый фон
                              foregroundColor: const Color(0xFF1B4332),  // Тёмно-зелёный текст
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30), // Сильное скругление
                              ),
                              elevation: 8,          // Тень
                              shadowColor: const Color(0xFFFFD166).withOpacity(0.5), // Цвет тени
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.people_outline, size: 24),
                                const SizedBox(width: 12),
                                Text(
                                  'Я гость',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Кнопка "Войти в аккаунт" (контурная, прозрачная)
                      TweenAnimationBuilder(
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, double value, child) {
                          return Transform.translate(
                            offset: Offset(0, 50 * (1 - value)),
                            child: Opacity(
                              opacity: value,
                              child: child,
                            ),
                          );
                        },
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () {
                              // Переход на экран входа
                              Navigator.pushNamed(context, '/login');
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white, width: 1.5), // Белая рамка
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              foregroundColor: Colors.white, // Белый текст и иконка
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.account_circle_outlined, size: 24),
                                const SizedBox(width: 12),
                                Text(
                                  'Войти в аккаунт',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Декоративные линии с текстом "Нет аккаунта?"
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Левая линия
                          Container(
                            width: 30,
                            height: 1,
                            color: Colors.white.withOpacity(0.3),
                          ),
                          const SizedBox(width: 12),
                          // Текст
                          Text(
                            'Нет аккаунта?',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Правая линия
                          Container(
                            width: 30,
                            height: 1,
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Ссылка на регистрацию (подчёркнутая)
                      TextButton(
                        onPressed: () {
                          // Переход на экран регистрации
                          Navigator.pushNamed(context, '/register');
                        },
                        child: Text(
                          'Зарегистрироваться',
                          style: TextStyle(
                            color: const Color(0xFFFFD166), // Золотистый цвет
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline, // Подчёркивание
                            decorationColor: const Color(0xFFFFD166),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20), // Нижний отступ
            ],
          ),
        ),
      ),
    );
  }
}