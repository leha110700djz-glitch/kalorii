import 'dart:math';
import '../models/meal_plan.dart';

class MealPlanGenerator {
  /// Генерация вариантов рациона. [seed] управляет случайностью —
  /// передайте разный seed для разных наборов блюд.
  static List<MealPlan> generateMealPlans(int targetCalories, {int? seed}) {
    final rng = Random(seed ?? DateTime.now().millisecondsSinceEpoch);
    return [
      _generateBalancedPlan(targetCalories, rng),
      _generateLowCarbPlan(targetCalories, rng),
      _generateHighProteinPlan(targetCalories, rng),
      _generateVegetarianPlan(targetCalories, rng),
      _generateMediterraneanPlan(targetCalories, rng),
    ];
  }

  // ── Breakfast pools ──────────────────────────────────────────────
  static const _breakfastBalanced = [
    _MealTemplate('Овсянка с фруктами и орехами', 0.15, 0.25, 0.60, [
      'Овсяные хлопья 60г', 'Молоко 2.5% 200мл', 'Банан 1шт',
      'Грецкие орехи 20г', 'Мёд 10г',
    ]),
    _MealTemplate('Сырники со сметаной и ягодами', 0.20, 0.25, 0.55, [
      'Творог 9% 200г', 'Яйцо 1шт', 'Мука 30г',
      'Сметана 15% 40г', 'Клубника 60г',
    ]),
    _MealTemplate('Каша рисовая с тыквой и корицей', 0.12, 0.18, 0.70, [
      'Рис круглозёрный 60г', 'Тыква 100г', 'Молоко 2.5% 150мл',
      'Сливочное масло 10г', 'Корица щепотка',
    ]),
    _MealTemplate('Гречневая каша с молоком и мёдом', 0.16, 0.15, 0.69, [
      'Гречка 70г', 'Молоко 2.5% 200мл', 'Мёд 15г',
    ]),
    _MealTemplate('Блинчики с творожной начинкой', 0.18, 0.22, 0.60, [
      'Мука 80г', 'Молоко 200мл', 'Яйцо 1шт',
      'Творог 5% 100г', 'Сахар 10г',
    ]),
    _MealTemplate('Тосты с авокадо и яйцом-пашот', 0.18, 0.30, 0.52, [
      'Цельнозерновой хлеб 2шт', 'Авокадо 1/2шт', 'Яйцо 1шт',
      'Лимонный сок 5мл', 'Соль, перец по вкусу',
    ]),
  ];

  static const _breakfastLowCarb = [
    _MealTemplate('Яичница с авокадо и сыром', 0.35, 0.55, 0.10, [
      'Яйца 3шт', 'Авокадо 1/2шт', 'Сыр чеддер 30г',
      'Шпинат 50г', 'Сливочное масло 10г',
    ]),
    _MealTemplate('Омлет с грибами и зеленью', 0.35, 0.55, 0.10, [
      'Яйца 3шт', 'Шампиньоны 80г', 'Укроп 10г',
      'Сливочное масло 10г', 'Сыр 20г',
    ]),
    _MealTemplate('Творожные маффины без муки', 0.40, 0.45, 0.15, [
      'Творог 9% 200г', 'Яйца 2шт', 'Кокосовая стружка 15г',
      'Разрыхлитель 3г',
    ]),
  ];

  static const _breakfastHighProtein = [
    _MealTemplate('Протеиновый омлет с творогом', 0.45, 0.30, 0.25, [
      'Яйца 4шт', 'Творог 5% 100г', 'Цельнозерновой хлеб 50г',
      'Помидоры черри 50г',
    ]),
    _MealTemplate('Творожная запеканка с изюмом', 0.40, 0.25, 0.35, [
      'Творог 5% 250г', 'Яйца 2шт', 'Манка 20г',
      'Изюм 20г', 'Сметана 15% 30г',
    ]),
    _MealTemplate('Яйца-бенедикт с индейкой', 0.50, 0.30, 0.20, [
      'Яйца 2шт', 'Индейка варёная 80г', 'Маффин цельнозерновой 1шт',
      'Шпинат 30г',
    ]),
  ];

  static const _breakfastVegetarian = [
    _MealTemplate('Смузи-боул с гранолой', 0.15, 0.25, 0.60, [
      'Банан 1шт', 'Замороженные ягоды 100г', 'Миндальное молоко 150мл',
      'Гранола 40г', 'Семена чиа 10г',
    ]),
    _MealTemplate('Овсяноблин с бананом и орехами', 0.15, 0.28, 0.57, [
      'Овсяные хлопья 50г', 'Яйцо 1шт', 'Молоко 50мл',
      'Банан 1шт', 'Кешью 15г',
    ]),
    _MealTemplate('Панкейки на кефире с ягодами', 0.14, 0.20, 0.66, [
      'Мука 80г', 'Кефир 150мл', 'Яйцо 1шт',
      'Сода 3г', 'Черника 60г',
    ]),
  ];

  static const _breakfastMediterranean = [
    _MealTemplate('Греческий йогурт с мёдом и орехами', 0.20, 0.30, 0.50, [
      'Греческий йогурт 200г', 'Мёд 20г', 'Грецкие орехи 25г',
      'Инжир сушёный 30г',
    ]),
    _MealTemplate('Шакшука с томатами и зеленью', 0.25, 0.30, 0.45, [
      'Яйца 2шт', 'Помидоры 150г', 'Перец болгарский 60г',
      'Лук 40г', 'Оливковое масло 10мл',
    ]),
    _MealTemplate('Лабне с оливками и хлебом', 0.18, 0.35, 0.47, [
      'Лабне (цеженый йогурт) 100г', 'Оливки 30г',
      'Цельнозерновой хлеб 60г', 'Оливковое масло 10мл', 'Мята 5г',
    ]),
  ];

  // ── Lunch pools ──────────────────────────────────────────────────
  static const _lunchBalanced = [
    _MealTemplate('Куриная грудка с гречкой и овощами', 0.30, 0.20, 0.50, [
      'Куриная грудка 150г', 'Гречка 80г (сухая)', 'Брокколи 100г',
      'Морковь 80г', 'Оливковое масло 10мл',
    ]),
    _MealTemplate('Борщ с говядиной и сметаной', 0.25, 0.25, 0.50, [
      'Говядина 120г', 'Свёкла 80г', 'Капуста 80г',
      'Картофель 60г', 'Сметана 15% 30г', 'Укроп 5г',
    ]),
    _MealTemplate('Рыба запечённая с картофелем', 0.30, 0.22, 0.48, [
      'Треска 150г', 'Картофель 120г', 'Лук 40г',
      'Сметана 20г', 'Укроп 5г',
    ]),
    _MealTemplate('Плов с курицей', 0.25, 0.25, 0.50, [
      'Рис 80г', 'Куриное бедро 130г', 'Морковь 80г',
      'Лук 40г', 'Масло растительное 10мл', 'Зира, барбарис',
    ]),
    _MealTemplate('Паста с куриным филе и овощами', 0.25, 0.20, 0.55, [
      'Паста 80г', 'Куриное филе 120г', 'Перец болгарский 60г',
      'Помидоры 80г', 'Оливковое масло 10мл',
    ]),
  ];

  static const _lunchLowCarb = [
    _MealTemplate('Стейк из говядины с овощами гриль', 0.45, 0.45, 0.10, [
      'Говяжий стейк 180г', 'Цукини 100г', 'Баклажан 100г',
      'Перец болгарский 80г', 'Оливковое масло 15мл',
    ]),
    _MealTemplate('Запечённая сёмга с цветной капустой', 0.40, 0.50, 0.10, [
      'Сёмга 150г', 'Цветная капуста 150г', 'Сливочное масло 10г',
      'Чеснок 2 зубчика', 'Лимон 1/4шт',
    ]),
    _MealTemplate('Куриные котлеты со шпинатом', 0.50, 0.40, 0.10, [
      'Куриный фарш 180г', 'Шпинат 80г', 'Яйцо 1шт',
      'Сыр 20г', 'Сливочное масло 10г',
    ]),
  ];

  static const _lunchHighProtein = [
    _MealTemplate('Тунец с бурым рисом и овощами', 0.50, 0.15, 0.35, [
      'Тунец консервированный 150г', 'Бурый рис 70г (сухой)',
      'Фасоль стручковая 100г', 'Морковь 60г', 'Оливковое масло 5мл',
    ]),
    _MealTemplate('Куриная грудка с чечевицей и томатами', 0.50, 0.15, 0.35, [
      'Куриная грудка 180г', 'Чечевица красная 60г (сухая)',
      'Помидоры 80г', 'Лук 40г', 'Оливковое масло 5мл',
    ]),
    _MealTemplate('Индейка с булгуром и зеленью', 0.45, 0.18, 0.37, [
      'Филе индейки 170г', 'Булгур 70г', 'Огурец 60г',
      'Петрушка 10г', 'Лимонный сок 10мл',
    ]),
  ];

  static const _lunchVegetarian = [
    _MealTemplate('Фалафель с хумусом и овощами', 0.20, 0.30, 0.50, [
      'Фалафель (нут) 120г', 'Хумус 60г', 'Лаваш цельнозерновой 80г',
      'Огурец 80г', 'Помидор 80г', 'Салат 50г',
    ]),
    _MealTemplate('Крем-суп из брокколи с гренками', 0.18, 0.28, 0.54, [
      'Брокколи 200г', 'Картофель 60г', 'Сливки 10% 50мл',
      'Лук 40г', 'Хлеб 40г',
    ]),
    _MealTemplate('Чечевичный суп с овощами', 0.22, 0.15, 0.63, [
      'Чечевица красная 80г', 'Морковь 60г', 'Лук 40г',
      'Помидоры 80г', 'Оливковое масло 10мл', 'Куркума 3г',
    ]),
  ];

  static const _lunchMediterranean = [
    _MealTemplate('Греческий салат с оливками и фетой', 0.20, 0.40, 0.40, [
      'Помидоры 150г', 'Огурец 100г', 'Перец болгарский 80г',
      'Сыр фета 80г', 'Оливки 40г', 'Оливковое масло 15мл',
      'Цельнозерновой хлеб 60г',
    ]),
    _MealTemplate('Паста с песто и вялеными томатами', 0.18, 0.35, 0.47, [
      'Паста 80г', 'Песто 30г', 'Вяленые томаты 30г',
      'Пармезан 15г', 'Руккола 30г',
    ]),
    _MealTemplate('Кускус с овощами и нутом', 0.18, 0.30, 0.52, [
      'Кускус 70г', 'Нут 60г', 'Цукини 80г',
      'Перец болгарский 60г', 'Оливковое масло 10мл',
    ]),
  ];

  // ── Dinner pools ─────────────────────────────────────────────────
  static const _dinnerBalanced = [
    _MealTemplate('Лосось с киноа и зелёным салатом', 0.35, 0.30, 0.35, [
      'Филе лосося 120г', 'Киноа 60г (сухая)', 'Листья салата 100г',
      'Огурец 80г', 'Оливковое масло 10мл',
    ]),
    _MealTemplate('Тефтели с рисом и томатным соусом', 0.30, 0.25, 0.45, [
      'Фарш говяжий 120г', 'Рис 60г', 'Томатный соус 80г',
      'Лук 30г', 'Яйцо 1шт',
    ]),
    _MealTemplate('Куриное филе с овощным рагу', 0.35, 0.22, 0.43, [
      'Куриное филе 140г', 'Кабачок 100г', 'Баклажан 80г',
      'Помидоры 80г', 'Оливковое масло 10мл',
    ]),
    _MealTemplate('Щи с капустой и мясом', 0.28, 0.25, 0.47, [
      'Говядина 100г', 'Капуста 100г', 'Картофель 60г',
      'Морковь 40г', 'Лук 30г', 'Сметана 20г',
    ]),
  ];

  static const _dinnerLowCarb = [
    _MealTemplate('Курица в сливочном соусе с брокколи', 0.40, 0.50, 0.10, [
      'Куриное филе 160г', 'Сливки 35% 100мл', 'Брокколи 150г',
      'Чеснок 2 зубчика', 'Сыр пармезан 20г',
    ]),
    _MealTemplate('Свиная отбивная с салатом из капусты', 0.38, 0.52, 0.10, [
      'Свиная корейка 150г', 'Капуста пекинская 100г', 'Огурец 60г',
      'Оливковое масло 15мл', 'Лимонный сок 5мл',
    ]),
    _MealTemplate('Лосось гриль со спаржей', 0.40, 0.50, 0.10, [
      'Лосось 150г', 'Спаржа 120г', 'Сливочное масло 10г',
      'Лимон 1/4шт',
    ]),
  ];

  static const _dinnerHighProtein = [
    _MealTemplate('Куриная грудка с чечевицей', 0.50, 0.15, 0.35, [
      'Куриная грудка 180г', 'Чечевица красная 60г (сухая)',
      'Шпинат 100г', 'Лук 50г', 'Томаты 80г',
    ]),
    _MealTemplate('Говядина тушёная с фасолью', 0.48, 0.20, 0.32, [
      'Говядина 160г', 'Фасоль красная 60г', 'Помидоры 80г',
      'Лук 40г', 'Чеснок 2 зубчика',
    ]),
    _MealTemplate('Треска с зелёным горошком', 0.55, 0.15, 0.30, [
      'Треска 180г', 'Горошек зелёный 100г', 'Лимон 1/4шт',
      'Оливковое масло 5мл',
    ]),
  ];

  static const _dinnerVegetarian = [
    _MealTemplate('Овощное карри с тофу и рисом', 0.25, 0.25, 0.50, [
      'Тофу 150г', 'Кокосовое молоко 100мл', 'Карри паста 15г',
      'Рис басмати 70г (сухой)', 'Морковь 60г', 'Брокколи 80г',
    ]),
    _MealTemplate('Запечённые овощи с моцареллой', 0.22, 0.30, 0.48, [
      'Баклажан 100г', 'Цукини 100г', 'Помидоры 80г',
      'Моцарелла 60г', 'Оливковое масло 10мл', 'Базилик 5г',
    ]),
    _MealTemplate('Паста с грибным соусом', 0.18, 0.25, 0.57, [
      'Паста 80г', 'Шампиньоны 120г', 'Сливки 10% 50мл',
      'Лук 30г', 'Чеснок 1 зубчик', 'Пармезан 10г',
    ]),
  ];

  static const _dinnerMediterranean = [
    _MealTemplate('Дорадо с овощами и булгуром', 0.35, 0.30, 0.35, [
      'Дорадо (рыба) 150г', 'Булгур 60г (сухой)', 'Помидоры черри 100г',
      'Цукини 80г', 'Лимон 1/2шт', 'Оливковое масло 10мл',
    ]),
    _MealTemplate('Мусака с баклажанами', 0.28, 0.35, 0.37, [
      'Баклажаны 150г', 'Фарш ягнёнка 100г', 'Помидоры 80г',
      'Сыр 30г', 'Бешамель 40мл',
    ]),
    _MealTemplate('Ризотто с морепродуктами', 0.30, 0.25, 0.45, [
      'Рис арборио 70г', 'Креветки 80г', 'Мидии 60г',
      'Лук 30г', 'Вино белое 20мл', 'Пармезан 15г',
    ]),
  ];

  // ── Snack pools ──────────────────────────────────────────────────
  static const _snackBalanced = [
    _MealTemplate('Греческий йогурт с ягодами', 0.20, 0.15, 0.65, [
      'Греческий йогурт 150г', 'Черника 50г', 'Мёд 5г',
    ]),
    _MealTemplate('Творог с бананом и мёдом', 0.25, 0.10, 0.65, [
      'Творог 5% 100г', 'Банан 1/2шт', 'Мёд 10г',
    ]),
    _MealTemplate('Яблоко с ореховой пастой', 0.12, 0.35, 0.53, [
      'Яблоко 1шт', 'Арахисовая паста 15г',
    ]),
  ];

  static const _snackLowCarb = [
    _MealTemplate('Орехи с сыром', 0.25, 0.70, 0.05, [
      'Миндаль 30г', 'Сыр твёрдый 30г',
    ]),
    _MealTemplate('Авокадо с лимонным соком', 0.10, 0.80, 0.10, [
      'Авокадо 1/2шт', 'Лимонный сок 5мл', 'Соль морская',
    ]),
    _MealTemplate('Рулетики из ветчины с сыром', 0.35, 0.60, 0.05, [
      'Ветчина 40г', 'Сыр сливочный 30г', 'Огурец 30г',
    ]),
  ];

  static const _snackHighProtein = [
    _MealTemplate('Протеиновый коктейль', 0.60, 0.10, 0.30, [
      'Протеиновый порошок 30г', 'Молоко 1.5% 200мл', 'Банан 1/2шт',
    ]),
    _MealTemplate('Варёные яйца с зеленью', 0.55, 0.35, 0.10, [
      'Яйца 2шт', 'Укроп 5г', 'Соль по вкусу',
    ]),
    _MealTemplate('Творог с зеленью и огурцом', 0.50, 0.25, 0.25, [
      'Творог 5% 120г', 'Огурец 50г', 'Укроп 5г',
    ]),
  ];

  static const _snackVegetarian = [
    _MealTemplate('Яблоко с арахисовой пастой', 0.15, 0.40, 0.45, [
      'Яблоко 1шт', 'Арахисовая паста 20г',
    ]),
    _MealTemplate('Хумус с морковными палочками', 0.15, 0.35, 0.50, [
      'Хумус 60г', 'Морковь 80г',
    ]),
    _MealTemplate('Фруктовый салат с йогуртом', 0.12, 0.10, 0.78, [
      'Банан 1/2шт', 'Киви 1шт', 'Апельсин 1/2шт', 'Йогурт 50г',
    ]),
  ];

  static const _snackMediterranean = [
    _MealTemplate('Хумус с овощными палочками', 0.15, 0.35, 0.50, [
      'Хумус 80г', 'Морковь 60г', 'Огурец 60г',
    ]),
    _MealTemplate('Оливки с фетой и зеленью', 0.15, 0.50, 0.35, [
      'Оливки 40г', 'Фета 30г', 'Базилик 3г',
    ]),
    _MealTemplate('Финики с грецкими орехами', 0.10, 0.25, 0.65, [
      'Финики 3шт', 'Грецкие орехи 15г',
    ]),
  ];

  // ── Plan generators ──────────────────────────────────────────────

  static T _pick<T>(List<T> pool, Random rng) => pool[rng.nextInt(pool.length)];

  static MealPlan _generateBalancedPlan(int tc, Random rng) {
    return _buildPlan(
      id: 'balanced_plan',
      name: 'Сбалансированный рацион',
      targetCalories: tc,
      breakfast: _pick(_breakfastBalanced, rng),
      lunch: _pick(_lunchBalanced, rng),
      dinner: _pick(_dinnerBalanced, rng),
      snack: _pick(_snackBalanced, rng),
    );
  }

  static MealPlan _generateLowCarbPlan(int tc, Random rng) {
    return _buildPlan(
      id: 'low_carb_plan',
      name: 'Низкоуглеводный рацион',
      targetCalories: tc,
      breakfast: _pick(_breakfastLowCarb, rng),
      lunch: _pick(_lunchLowCarb, rng),
      dinner: _pick(_dinnerLowCarb, rng),
      snack: _pick(_snackLowCarb, rng),
    );
  }

  static MealPlan _generateHighProteinPlan(int tc, Random rng) {
    return _buildPlan(
      id: 'high_protein_plan',
      name: 'Высокобелковый рацион',
      targetCalories: tc,
      breakfast: _pick(_breakfastHighProtein, rng),
      lunch: _pick(_lunchHighProtein, rng),
      dinner: _pick(_dinnerHighProtein, rng),
      snack: _pick(_snackHighProtein, rng),
    );
  }

  static MealPlan _generateVegetarianPlan(int tc, Random rng) {
    return _buildPlan(
      id: 'vegetarian_plan',
      name: 'Вегетарианский рацион',
      targetCalories: tc,
      breakfast: _pick(_breakfastVegetarian, rng),
      lunch: _pick(_lunchVegetarian, rng),
      dinner: _pick(_dinnerVegetarian, rng),
      snack: _pick(_snackVegetarian, rng),
    );
  }

  static MealPlan _generateMediterraneanPlan(int tc, Random rng) {
    return _buildPlan(
      id: 'mediterranean_plan',
      name: 'Средиземноморский рацион',
      targetCalories: tc,
      breakfast: _pick(_breakfastMediterranean, rng),
      lunch: _pick(_lunchMediterranean, rng),
      dinner: _pick(_dinnerMediterranean, rng),
      snack: _pick(_snackMediterranean, rng),
    );
  }

  static MealPlan _buildPlan({
    required String id,
    required String name,
    required int targetCalories,
    required _MealTemplate breakfast,
    required _MealTemplate lunch,
    required _MealTemplate dinner,
    required _MealTemplate snack,
  }) {
    final bCal = targetCalories * 0.25;
    final lCal = targetCalories * 0.35;
    final dCal = targetCalories * 0.30;
    final sCal = targetCalories * 0.10;

    MealPlanItem item(String mid, String type, _MealTemplate t, double cal) =>
        MealPlanItem(
          id: mid,
          mealType: type,
          recipeName: t.name,
          calories: cal.toInt(),
          protein: cal * t.proteinRatio / 4,
          fat: cal * t.fatRatio / 9,
          carbs: cal * t.carbsRatio / 4,
          ingredients: t.ingredients,
        );

    final meals = [
      item('${id}_b', 'breakfast', breakfast, bCal),
      item('${id}_l', 'lunch', lunch, lCal),
      item('${id}_d', 'dinner', dinner, dCal),
      item('${id}_s', 'snack', snack, sCal),
    ];

    final allIngredients = meals.expand((m) => m.ingredients).toList();
    return MealPlan(
      id: id,
      name: name,
      targetCalories: targetCalories,
      meals: meals,
      shoppingList: allIngredients,
    );
  }
}

/// Internal helper holding a meal template's macro ratios and ingredients.
class _MealTemplate {
  final String name;
  final double proteinRatio; // fraction of meal calories from protein
  final double fatRatio;
  final double carbsRatio;
  final List<String> ingredients;

  const _MealTemplate(
    this.name,
    this.proteinRatio,
    this.fatRatio,
    this.carbsRatio,
    this.ingredients,
  );
}
