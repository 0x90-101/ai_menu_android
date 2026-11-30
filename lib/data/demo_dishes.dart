// Демонстрационный набор блюд (fallback, если сервер недоступен).
// Используется в MenuScreen / BarScreen / RecommendationsScreen,
// когда ApiService не смог получить данные с сервера.
//
// Структура Dish:
//   id            — уникальный ID (для корзины и API)
//   name          — название блюда
//   description   — короткое описание (ингредиенты / подача)
//   price         — цена в рублях
//   isAvailable   — доступно ли сейчас
//   categoryName  — категория ('Блюда', 'Завтрак', 'Бар') — по ней фильтруем
//   tags          — теги для фильтрации аллергий и диет
//                   ('Рыба', 'Молоко', 'Орехи', 'Глютен', 'ПП', 'Вегетарианство')
//   alcohol       — алкогольный напиток (true — попадает в бар, а не в меню)
//   ageLimit      — минимальный возраст (18+ для алкоголя)
//   icon          — иконка Material для карточки

import 'package:flutter/material.dart';
import '../models/dish.dart';

const demoDishes = <Dish>[
  // БЛЮДА
  Dish(
    id: 1,
    name: 'Салат Цезарь',
    description: 'Классический с курицей',
    price: 450,
    isAvailable: true,
    categoryName: 'Блюда',
    tags: ['ПП'], // подходит для диеты «ПП»
    icon: Icons.eco,
  ),
  Dish(
    id: 2,
    name: 'Лосось на гриле',
    description: 'С лимонным соусом',
    price: 900,
    isAvailable: true,
    categoryName: 'Блюда',
    tags: ['Рыба', 'ПП'], // скрывается при аллергии на рыбу
    icon: Icons.set_meal,
  ),
  Dish(
    id: 3,
    name: 'Омлет',
    description: 'Яйца с сыром',
    price: 300,
    isAvailable: true,
    categoryName: 'Завтрак',
    tags: ['Вегетарианство'], // подходит вегетарианцам
    icon: Icons.egg,
  ),
  Dish(
    id: 4,
    name: 'Паста Карбонара',
    description: 'Сливочный соус и сыр',
    price: 520,
    isAvailable: true,
    categoryName: 'Блюда',
    tags: ['Молоко'], // скрывается при непереносимости лактозы
    icon: Icons.dinner_dining,
  ),
  Dish(
    id: 5,
    name: 'Стейк из говядины',
    description: 'С овощами гриль',
    price: 950,
    isAvailable: true,
    categoryName: 'Блюда',
    tags: ['ПП'],
    icon: Icons.lunch_dining,
  ),
  Dish(
    id: 6,
    name: 'Поке боул',
    description: 'Рис, овощи и свежие добавки',
    price: 520,
    isAvailable: true,
    categoryName: 'Блюда',
    tags: ['ПП', 'Рыба'], // и ПП, и аллергия на рыбу
    icon: Icons.rice_bowl,
  ),

  // БАР (18+)
  Dish(
    id: 7,
    name: 'Мохито',
    description: 'Освежающий коктейль с мятой',
    price: 450,
    isAvailable: true,
    categoryName: 'Бар', // отображается только в BarScreen
    alcohol: true,       // скрывается при возрасте < 18
    ageLimit: 18,        // возрастное ограничение
    icon: Icons.local_bar,
  ),
  Dish(
    id: 8,
    name: 'Маргарита',
    description: 'Коктейль с текилой',
    price: 490,
    isAvailable: true,
    categoryName: 'Бар',
    alcohol: true,
    ageLimit: 18,
    icon: Icons.local_bar,
  ),
  Dish(
    id: 9,
    name: 'Апель Шприц',
    description: 'Итальянский аперитив',
    price: 550,
    isAvailable: true,
    categoryName: 'Бар',
    alcohol: true,
    ageLimit: 18,
    icon: Icons.wine_bar,
  ),
];