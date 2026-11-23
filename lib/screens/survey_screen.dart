// Импорт основного пакета Flutter для виджетов
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/auth_request.dart';
import '../providers/cart_provider.dart';

class SurveyScreen extends StatefulWidget {
  @override
  _SurveyScreenState createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> {
  List<String> selectedAllergies = [];
  List<String> selectedRestrictions = [];

  final List<Map<String, dynamic>> allAllergies = [
    {'name': 'Глютен', 'icon': Icons.grain, 'color': Colors.orange},
    {'name': 'Орехи', 'icon': Icons.food_bank, 'color': Colors.brown},
    {'name': 'Моллюски', 'icon': Icons.set_meal, 'color': Colors.cyan},
    {'name': 'Молоко', 'icon': Icons.emoji_food_beverage, 'color': Colors.blue},
    {'name': 'Нет аллергии', 'icon': Icons.check_circle, 'color': Colors.green},
  ];

  final List<Map<String, dynamic>> allRestrictions = [
    {'name': 'Веганство', 'icon': Icons.eco, 'color': Colors.green},
    {'name': 'Вегетарианство', 'icon': Icons.eco, 'color': Colors.lightGreen},
    {'name': 'Безлактозное', 'icon': Icons.no_drinks, 'color': Colors.blueGrey},
    {'name': 'Нет ограничений', 'icon': Icons.free_breakfast, 'color': Colors.grey},
  ];

  Future<void> _proceedToRecommendations() async {
    final request = GuestRegisterRequest(
      category: 'Гость',
      allergies: selectedAllergies.contains('Нет аллергии') ? [] : selectedAllergies,
      restrictions: selectedRestrictions.contains('Нет ограничений') ? [] : selectedRestrictions,
      preferences: [],
      tableNumber: 1,
      birthDate: null,
    );

    try {
      final response = await ApiService.registerGuest(request);
      print('registerGuest response: $response');

      final orderId = response['order_id'] as int?;
      if (orderId == null) throw Exception('Не удалось получить ID заказа');

      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      cartProvider.setGuestOrderId(orderId);
      cartProvider.setGuestOrderDbId(orderId);

      Navigator.pushReplacementNamed(
        context,
        '/recommendations',
        arguments: {
          'tags': [],
          'allergies': selectedAllergies.contains('Нет аллергии') ? [] : selectedAllergies,
          'restrictions': selectedRestrictions.contains('Нет ограничений') ? [] : selectedRestrictions,
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки рекомендаций'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: theme.primaryColor
      ),
      body: Container(
        // Убираем градиент, используем прозрачный фон (наследуется от темы)
        color: Colors.transparent,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Заголовок аллергенов
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    Text(
                      'Аллергены',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: allAllergies.map((item) {
                    final isSelected = selectedAllergies.contains(item['name']);
                    return FilterChip(
                      avatar: Icon(
                        item['icon'],
                        size: 18,
                        color: isSelected ? Colors.white : item['color'],
                      ),
                      label: Text(item['name']),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (item['name'] == 'Нет аллергии') {
                            if (selected) {
                              selectedAllergies = ['Нет аллергии'];
                            } else {
                              selectedAllergies = [];
                            }
                          } else {
                            selectedAllergies.remove('Нет аллергии');
                            if (selected) {
                              selectedAllergies.add(item['name']);
                            } else {
                              selectedAllergies.remove(item['name']);
                            }
                          }
                        });
                      },
                      backgroundColor: Colors.grey.shade100,
                      selectedColor: item['color'].withOpacity(0.3),
                      checkmarkColor: item['color'],
                      labelStyle: TextStyle(
                        color: isSelected ? item['color'] : Colors.black87,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: isSelected ? item['color'] : Colors.transparent,
                          width: 1,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 32),

                // Заголовок ограничений
                Row(
                  children: [
                    Icon(Icons.restaurant, color: Colors.teal.shade700),
                    const SizedBox(width: 8),
                    Text(
                      'Ограничения',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: allRestrictions.map((item) {
                    final isSelected = selectedRestrictions.contains(item['name']);
                    return FilterChip(
                      avatar: Icon(
                        item['icon'],
                        size: 18,
                        color: isSelected ? Colors.white : item['color'],
                      ),
                      label: Text(item['name']),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (item['name'] == 'Нет ограничений') {
                            if (selected) {
                              selectedRestrictions = ['Нет ограничений'];
                            } else {
                              selectedRestrictions = [];
                            }
                          } else {
                            selectedRestrictions.remove('Нет ограничений');
                            if (selected) {
                              selectedRestrictions.add(item['name']);
                            } else {
                              selectedRestrictions.remove(item['name']);
                            }
                          }
                        });
                      },
                      backgroundColor: Colors.grey.shade100,
                      selectedColor: item['color'].withOpacity(0.3),
                      checkmarkColor: item['color'],
                      labelStyle: TextStyle(
                        color: isSelected ? item['color'] : Colors.black87,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: isSelected ? item['color'] : Colors.transparent,
                          width: 1,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const Spacer(),

                // Кнопка "Получить рекомендации" – убираем градиент и лишние обёртки
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _proceedToRecommendations,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor, // тёмно-зелёный
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40),
                      ),
                      elevation: 2,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Получить рекомендации',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(width: 12),
                        Icon(Icons.arrow_forward),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
