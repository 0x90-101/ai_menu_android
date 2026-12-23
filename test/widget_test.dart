import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:rest_app/main.dart';
import 'package:rest_app/providers/auth_provider.dart';
import 'package:rest_app/providers/cart_provider.dart';
import 'package:rest_app/providers/preference_provider.dart';
import 'package:rest_app/screens/recommendations_screen.dart';
import 'package:rest_app/services/api_service.dart';
import 'package:rest_app/widgets/dish_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'auth_token': 'old'});
  });

  testWidgets('rejects insecure server address', (tester) async {
    await tester.pumpWidget(const ServerSetup());
    await tester.enterText(find.byType(TextField), 'http://example.org');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Укажите HTTPS-адрес сервера'), findsOneWidget);
  });

  test('changing the server clears the previous session', () async {
    await ApiService.setBaseUrl('https://example.org/');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(ApiService.baseUrl, 'https://example.org');
    await prefs.setString('auth_token', 'new');
    await ApiService.loadBaseUrl();
    expect(prefs.getString('auth_token'), 'new');
  });

  test('uses the real price from a single request', () async {
    await ApiService.setBaseUrl('https://example.org');
    var calls = 0;
    final dishes = await http.runWithClient(
      () => ApiService.getRecommendations(
        tags: ['Ужин'],
        allergies: [],
        restrictions: ['Обычное'],
      ),
      () => MockClient((req) async {
        calls++;
        expect(req.url.path, '/recommendations');
        expect(jsonDecode(req.body)['tags'], ['Ужин']);
        return http.Response.bytes(
          utf8.encode(
            '{"items":[{"id":2,"price":450,"name":"Салат","score":0.8}]}',
          ),
          200,
        );
      }),
    );
    expect(calls, 1);
    expect(dishes.single.name, 'Салат');
    expect(dishes.single.price, 450);
  });

  testWidgets('budget keeps each affordable recommendation without allergies', (
    tester,
  ) async {
    await ApiService.setBaseUrl('http://10.0.2.2:8000');
    final prefs = await SharedPreferences.getInstance();
    var calls = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => CartProvider()),
              ChangeNotifierProvider(
                create: (_) => PreferenceProvider(prefs, AuthProvider(prefs)),
              ),
            ],
            child: const MaterialApp(
              home: RecommendationsScreen(
                tags: [],
                allergies: [],
                restrictions: [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Суп'), findsOneWidget);
        expect(find.text('Салат'), findsOneWidget);
        expect(find.text('Стейк'), findsOneWidget);

        await tester.tap(find.text('500 ₽').first);
        await tester.pumpAndSettle();
        expect(find.text('Суп'), findsOneWidget);
        expect(find.text('Салат'), findsOneWidget);
        expect(find.text('Стейк'), findsNothing);
        expect(calls, 1);
      },
      () => MockClient((req) async {
        calls++;
        return http.Response.bytes(
          utf8.encode(
            '{"items":[{"id":1,"name":"Суп","price":350},{"id":2,"name":"Салат","price":500},{"id":3,"name":"Стейк","price":501}]}',
          ),
          200,
        );
      }),
    );
  });

  for (final code in [200, 503]) {
    testWidgets('no demo dishes on empty or unavailable response ($code)', (
      tester,
    ) async {
      await ApiService.setBaseUrl('https://example.org');
      final prefs = await SharedPreferences.getInstance();
      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => CartProvider()),
              ChangeNotifierProvider(
                create: (_) => PreferenceProvider(prefs, AuthProvider(prefs)),
              ),
            ],
            child: const MaterialApp(
              home: RecommendationsScreen(
                tags: [],
                allergies: [],
                restrictions: [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DishCard), findsNothing);
        expect(
          find.textContaining(code == 200 ? 'Нет блюд' : 'Повторить'),
          findsOneWidget,
        );
      }, () => MockClient((_) async => http.Response('{"items":[]}', code)));
    });
  }
}
