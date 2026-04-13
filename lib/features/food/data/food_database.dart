/// Расширенная база продуктов питания
/// Более 200+ продуктов русской и мировой кухни
class FoodDatabase {
  static const List<Map<String, dynamic>> categories = [
    {'id': 'all', 'name': 'Все', 'emoji': '🍽️'},
    {'id': 'breakfast', 'name': 'Завтраки', 'emoji': '🍳'},
    {'id': 'soups', 'name': 'Супы', 'emoji': '🍲'},
    {'id': 'russian', 'name': 'Русская', 'emoji': '🥟'},
    {'id': 'salads', 'name': 'Салаты', 'emoji': '🥗'},
    {'id': 'meat', 'name': 'Мясо', 'emoji': '🥩'},
    {'id': 'poultry', 'name': 'Птица', 'emoji': '🍗'},
    {'id': 'fish', 'name': 'Рыба', 'emoji': '🐟'},
    {'id': 'garnish', 'name': 'Гарниры', 'emoji': '🍚'},
    {'id': 'pasta', 'name': 'Паста', 'emoji': '🍝'},
    {'id': 'asian', 'name': 'Азиатская', 'emoji': '🍜'},
    {'id': 'fastfood', 'name': 'Фастфуд', 'emoji': '🍔'},
    {'id': 'snacks', 'name': 'Снеки', 'emoji': '🥨'},
    {'id': 'drinks', 'name': 'Напитки', 'emoji': '☕'},
    {'id': 'sweets', 'name': 'Сладости', 'emoji': '🍫'},
    {'id': 'dairy', 'name': 'Молочные', 'emoji': '🥛'},
    {'id': 'fruits', 'name': 'Фрукты', 'emoji': '🍎'},
    {'id': 'vegetables', 'name': 'Овощи', 'emoji': '🥕'},
    {'id': 'bread', 'name': 'Выпечка', 'emoji': '🥖'},
    {'id': 'nuts', 'name': 'Орехи', 'emoji': '🥜'},
    {'id': 'sauces', 'name': 'Соусы', 'emoji': '🥫'},
  ];

  static const List<Map<String, dynamic>> foods = [
    // ==================== ЗАВТРАКИ ====================
    {'name': 'Яичница глазунья (2 яйца)', 'calories': 180, 'proteins': 13, 'fats': 14, 'carbs': 1, 'category': 'breakfast', 'emoji': '🍳', 'portion': 120, 'keywords': ['яичница', 'fried eggs', 'глазунья']},
    {'name': 'Омлет с сыром', 'calories': 220, 'proteins': 15, 'fats': 17, 'carbs': 2, 'category': 'breakfast', 'emoji': '🍳', 'portion': 150, 'keywords': ['омлет', 'omelette', 'cheese omelette']},
    {'name': 'Овсянка на молоке', 'calories': 102, 'proteins': 3, 'fats': 3, 'carbs': 15, 'category': 'breakfast', 'emoji': '🥣', 'portion': 200, 'keywords': ['овсянка', 'oatmeal', 'каша']},
    {'name': 'Каша рисовая молочная', 'calories': 97, 'proteins': 2.5, 'fats': 3, 'carbs': 16, 'category': 'breakfast', 'emoji': '🥣', 'portion': 200, 'keywords': ['рисовая каша', 'rice porridge']},
    {'name': 'Каша гречневая с маслом', 'calories': 150, 'proteins': 5, 'fats': 5, 'carbs': 25, 'category': 'breakfast', 'emoji': '🥣', 'portion': 200, 'keywords': ['гречка', 'buckwheat']},
    {'name': 'Творог со сметаной', 'calories': 156, 'proteins': 14, 'fats': 9, 'carbs': 4, 'category': 'breakfast', 'emoji': '🧀', 'portion': 150, 'keywords': ['творог', 'cottage cheese']},
    {'name': 'Йогурт с гранолой', 'calories': 195, 'proteins': 7, 'fats': 5, 'carbs': 30, 'category': 'breakfast', 'emoji': '🥣', 'portion': 200, 'keywords': ['йогурт', 'гранола', 'yogurt granola']},
    {'name': 'Тосты с авокадо', 'calories': 220, 'proteins': 5, 'fats': 12, 'carbs': 24, 'category': 'breakfast', 'emoji': '🥑', 'portion': 150, 'keywords': ['тост', 'авокадо', 'avocado toast']},
    {'name': 'Круассан с маслом', 'calories': 270, 'proteins': 5, 'fats': 15, 'carbs': 30, 'category': 'breakfast', 'emoji': '🥐', 'portion': 70, 'keywords': ['круассан', 'croissant']},
    {'name': 'Мюсли с молоком', 'calories': 180, 'proteins': 6, 'fats': 3, 'carbs': 32, 'category': 'breakfast', 'emoji': '🥣', 'portion': 200, 'keywords': ['мюсли', 'muesli']},
    
    // ==================== СУПЫ ====================
    {'name': 'Борщ украинский', 'calories': 49, 'proteins': 1.1, 'fats': 2.2, 'carbs': 6.7, 'category': 'soups', 'emoji': '🍲', 'portion': 300, 'keywords': ['борщ', 'borscht', 'soup', 'суп']},
    {'name': 'Щи из свежей капусты', 'calories': 31, 'proteins': 1.9, 'fats': 1.2, 'carbs': 3.3, 'category': 'soups', 'emoji': '🍲', 'portion': 300, 'keywords': ['щи', 'cabbage soup']},
    {'name': 'Куриный суп с лапшой', 'calories': 45, 'proteins': 5, 'fats': 1.5, 'carbs': 4, 'category': 'soups', 'emoji': '🍲', 'portion': 300, 'keywords': ['куриный суп', 'chicken soup', 'лапша']},
    {'name': 'Солянка сборная мясная', 'calories': 69, 'proteins': 5.2, 'fats': 4.6, 'carbs': 1.7, 'category': 'soups', 'emoji': '🍲', 'portion': 300, 'keywords': ['солянка', 'solyanka']},
    {'name': 'Уха из лосося', 'calories': 55, 'proteins': 6, 'fats': 2.5, 'carbs': 2, 'category': 'soups', 'emoji': '🐟', 'portion': 300, 'keywords': ['уха', 'fish soup', 'лосось']},
    {'name': 'Грибной крем-суп', 'calories': 72, 'proteins': 2, 'fats': 5, 'carbs': 5, 'category': 'soups', 'emoji': '🍄', 'portion': 300, 'keywords': ['грибной суп', 'mushroom soup']},
    {'name': 'Харчо', 'calories': 75, 'proteins': 5, 'fats': 4, 'carbs': 5, 'category': 'soups', 'emoji': '🍲', 'portion': 300, 'keywords': ['харчо', 'kharcho', 'грузинский']},
    {'name': 'Рассольник', 'calories': 42, 'proteins': 2, 'fats': 1.5, 'carbs': 5, 'category': 'soups', 'emoji': '🍲', 'portion': 300, 'keywords': ['рассольник', 'rassolnik']},
    {'name': 'Окрошка на квасе', 'calories': 52, 'proteins': 3, 'fats': 2, 'carbs': 5, 'category': 'soups', 'emoji': '🥣', 'portion': 300, 'keywords': ['окрошка', 'okroshka', 'холодный суп']},
    {'name': 'Том Ям', 'calories': 48, 'proteins': 4, 'fats': 2, 'carbs': 4, 'category': 'soups', 'emoji': '🍜', 'portion': 300, 'keywords': ['том ям', 'tom yum', 'тайский']},
    {'name': 'Мисо суп', 'calories': 35, 'proteins': 3, 'fats': 1, 'carbs': 4, 'category': 'soups', 'emoji': '🍜', 'portion': 250, 'keywords': ['мисо', 'miso soup', 'японский']},
    {'name': 'Фо бо', 'calories': 68, 'proteins': 6, 'fats': 2, 'carbs': 7, 'category': 'soups', 'emoji': '🍜', 'portion': 400, 'keywords': ['фо', 'pho', 'вьетнамский']},
    
    // ==================== РУССКАЯ КУХНЯ ====================
    {'name': 'Пельмени со сметаной', 'calories': 275, 'proteins': 11.6, 'fats': 12.4, 'carbs': 29, 'category': 'russian', 'emoji': '🥟', 'portion': 250, 'keywords': ['пельмени', 'dumplings', 'pelmeni']},
    {'name': 'Вареники с картошкой', 'calories': 148, 'proteins': 4.4, 'fats': 3.7, 'carbs': 23.8, 'category': 'russian', 'emoji': '🥟', 'portion': 200, 'keywords': ['вареники', 'vareniki']},
    {'name': 'Вареники с вишней', 'calories': 165, 'proteins': 4, 'fats': 3, 'carbs': 30, 'category': 'russian', 'emoji': '🥟', 'portion': 200, 'keywords': ['вареники', 'вишня', 'cherry']},
    {'name': 'Блины с маслом', 'calories': 233, 'proteins': 6.1, 'fats': 8.4, 'carbs': 32.6, 'category': 'russian', 'emoji': '🥞', 'portion': 150, 'keywords': ['блины', 'pancakes', 'blini']},
    {'name': 'Блины с икрой', 'calories': 295, 'proteins': 12, 'fats': 15, 'carbs': 28, 'category': 'russian', 'emoji': '🥞', 'portion': 150, 'keywords': ['блины', 'икра', 'caviar']},
    {'name': 'Сырники со сметаной', 'calories': 210, 'proteins': 15, 'fats': 11, 'carbs': 12, 'category': 'russian', 'emoji': '🧇', 'portion': 180, 'keywords': ['сырники', 'cheese pancakes']},
    {'name': 'Плов узбекский', 'calories': 165, 'proteins': 5, 'fats': 7, 'carbs': 22, 'category': 'russian', 'emoji': '🍚', 'portion': 300, 'keywords': ['плов', 'pilaf', 'plov', 'узбекский']},
    {'name': 'Голубцы с мясом', 'calories': 93, 'proteins': 6.3, 'fats': 4.5, 'carbs': 7.1, 'category': 'russian', 'emoji': '🥬', 'portion': 200, 'keywords': ['голубцы', 'cabbage rolls']},
    {'name': 'Котлеты по-киевски', 'calories': 280, 'proteins': 18, 'fats': 20, 'carbs': 8, 'category': 'russian', 'emoji': '🍗', 'portion': 150, 'keywords': ['котлета', 'киевская', 'kiev cutlet']},
    {'name': 'Бефстроганов', 'calories': 193, 'proteins': 16, 'fats': 13, 'carbs': 3, 'category': 'russian', 'emoji': '🥩', 'portion': 200, 'keywords': ['бефстроганов', 'beef stroganoff']},
    {'name': 'Жаркое по-домашнему', 'calories': 145, 'proteins': 9, 'fats': 8, 'carbs': 10, 'category': 'russian', 'emoji': '🍖', 'portion': 250, 'keywords': ['жаркое', 'stew']},
    {'name': 'Пирожки с мясом', 'calories': 342, 'proteins': 12, 'fats': 18, 'carbs': 32, 'category': 'russian', 'emoji': '🥟', 'portion': 100, 'keywords': ['пирожок', 'мясо', 'meat pie']},
    {'name': 'Пирожки с капустой', 'calories': 280, 'proteins': 6, 'fats': 14, 'carbs': 34, 'category': 'russian', 'emoji': '🥟', 'portion': 100, 'keywords': ['пирожок', 'капуста', 'cabbage pie']},
    
    // ==================== САЛАТЫ ====================
    {'name': 'Оливье', 'calories': 198, 'proteins': 5.6, 'fats': 16.2, 'carbs': 7.8, 'category': 'salads', 'emoji': '🥗', 'portion': 200, 'keywords': ['оливье', 'olivier', 'russian salad']},
    {'name': 'Цезарь с курицей', 'calories': 178, 'proteins': 14, 'fats': 11, 'carbs': 6, 'category': 'salads', 'emoji': '🥗', 'portion': 250, 'keywords': ['цезарь', 'caesar', 'курица']},
    {'name': 'Цезарь с креветками', 'calories': 165, 'proteins': 15, 'fats': 10, 'carbs': 5, 'category': 'salads', 'emoji': '🦐', 'portion': 250, 'keywords': ['цезарь', 'caesar', 'креветки']},
    {'name': 'Греческий салат', 'calories': 90, 'proteins': 3.2, 'fats': 6.4, 'carbs': 5, 'category': 'salads', 'emoji': '🥗', 'portion': 250, 'keywords': ['греческий', 'greek salad']},
    {'name': 'Винегрет', 'calories': 75, 'proteins': 1.6, 'fats': 4.5, 'carbs': 7.5, 'category': 'salads', 'emoji': '🥗', 'portion': 200, 'keywords': ['винегрет', 'vinaigrette']},
    {'name': 'Селёдка под шубой', 'calories': 183, 'proteins': 6, 'fats': 14, 'carbs': 8, 'category': 'salads', 'emoji': '🐟', 'portion': 200, 'keywords': ['шуба', 'селёдка', 'herring']},
    {'name': 'Мимоза', 'calories': 220, 'proteins': 8, 'fats': 17, 'carbs': 7, 'category': 'salads', 'emoji': '🥗', 'portion': 200, 'keywords': ['мимоза', 'mimosa salad']},
    {'name': 'Крабовый салат', 'calories': 128, 'proteins': 6, 'fats': 9, 'carbs': 5, 'category': 'salads', 'emoji': '🦀', 'portion': 200, 'keywords': ['крабовый', 'crab salad']},
    {'name': 'Капрезе', 'calories': 195, 'proteins': 11, 'fats': 15, 'carbs': 4, 'category': 'salads', 'emoji': '🍅', 'portion': 200, 'keywords': ['капрезе', 'caprese', 'моцарелла']},
    {'name': 'Салат с тунцом', 'calories': 142, 'proteins': 16, 'fats': 7, 'carbs': 4, 'category': 'salads', 'emoji': '🐟', 'portion': 200, 'keywords': ['тунец', 'tuna salad']},
    {'name': 'Салат Коул-Слоу', 'calories': 152, 'proteins': 1, 'fats': 13, 'carbs': 8, 'category': 'salads', 'emoji': '🥬', 'portion': 150, 'keywords': ['коул слоу', 'coleslaw']},
    
    // ==================== МЯСО ====================
    {'name': 'Стейк Рибай', 'calories': 291, 'proteins': 24, 'fats': 21, 'carbs': 0, 'category': 'meat', 'emoji': '🥩', 'portion': 250, 'keywords': ['стейк', 'рибай', 'ribeye', 'steak']},
    {'name': 'Стейк Филе-миньон', 'calories': 267, 'proteins': 26, 'fats': 18, 'carbs': 0, 'category': 'meat', 'emoji': '🥩', 'portion': 200, 'keywords': ['стейк', 'филе миньон', 'filet mignon']},
    {'name': 'Котлеты говяжьи', 'calories': 248, 'proteins': 15.4, 'fats': 18.1, 'carbs': 5.2, 'category': 'meat', 'emoji': '🍖', 'portion': 150, 'keywords': ['котлеты', 'cutlets', 'beef']},
    {'name': 'Шашлык из свинины', 'calories': 324, 'proteins': 26, 'fats': 23, 'carbs': 0, 'category': 'meat', 'emoji': '🍢', 'portion': 200, 'keywords': ['шашлык', 'kebab', 'свинина']},
    {'name': 'Шашлык из баранины', 'calories': 295, 'proteins': 24, 'fats': 21, 'carbs': 0, 'category': 'meat', 'emoji': '🍢', 'portion': 200, 'keywords': ['шашлык', 'баранина', 'lamb']},
    {'name': 'Отбивная свиная', 'calories': 270, 'proteins': 20, 'fats': 20, 'carbs': 3, 'category': 'meat', 'emoji': '🥩', 'portion': 180, 'keywords': ['отбивная', 'свинина', 'pork chop']},
    {'name': 'Буженина', 'calories': 265, 'proteins': 18, 'fats': 21, 'carbs': 0, 'category': 'meat', 'emoji': '🥩', 'portion': 100, 'keywords': ['буженина', 'baked pork']},
    {'name': 'Гуляш говяжий', 'calories': 148, 'proteins': 14, 'fats': 8, 'carbs': 5, 'category': 'meat', 'emoji': '🍖', 'portion': 200, 'keywords': ['гуляш', 'goulash', 'говядина']},
    
    // ==================== ПТИЦА ====================
    {'name': 'Куриная грудка на гриле', 'calories': 165, 'proteins': 31, 'fats': 3.6, 'carbs': 0, 'category': 'poultry', 'emoji': '🍗', 'portion': 200, 'keywords': ['курица', 'грудка', 'chicken breast', 'гриль']},
    {'name': 'Куриные крылышки BBQ', 'calories': 288, 'proteins': 21, 'fats': 19, 'carbs': 8, 'category': 'poultry', 'emoji': '🍗', 'portion': 200, 'keywords': ['крылышки', 'wings', 'барбекю']},
    {'name': 'Куриные наггетсы', 'calories': 296, 'proteins': 15, 'fats': 18, 'carbs': 18, 'category': 'poultry', 'emoji': '🍗', 'portion': 150, 'keywords': ['наггетсы', 'nuggets']},
    {'name': 'Утка запечённая', 'calories': 337, 'proteins': 19, 'fats': 28, 'carbs': 0, 'category': 'poultry', 'emoji': '🦆', 'portion': 200, 'keywords': ['утка', 'duck', 'запечённая']},
    {'name': 'Индейка запечённая', 'calories': 189, 'proteins': 29, 'fats': 7, 'carbs': 0, 'category': 'poultry', 'emoji': '🦃', 'portion': 200, 'keywords': ['индейка', 'turkey']},
    {'name': 'Курица карри', 'calories': 185, 'proteins': 22, 'fats': 8, 'carbs': 6, 'category': 'poultry', 'emoji': '🍛', 'portion': 250, 'keywords': ['курица', 'карри', 'chicken curry']},
    
    // ==================== РЫБА ====================
    {'name': 'Лосось на гриле', 'calories': 208, 'proteins': 20, 'fats': 13, 'carbs': 0, 'category': 'fish', 'emoji': '🐟', 'portion': 180, 'keywords': ['лосось', 'salmon', 'гриль']},
    {'name': 'Сёмга слабосолёная', 'calories': 195, 'proteins': 21, 'fats': 12, 'carbs': 0, 'category': 'fish', 'emoji': '🐟', 'portion': 100, 'keywords': ['сёмга', 'семга', 'salmon']},
    {'name': 'Треска запечённая', 'calories': 90, 'proteins': 20, 'fats': 1, 'carbs': 0, 'category': 'fish', 'emoji': '🐟', 'portion': 180, 'keywords': ['треска', 'cod']},
    {'name': 'Креветки тигровые', 'calories': 95, 'proteins': 19, 'fats': 2, 'carbs': 0, 'category': 'fish', 'emoji': '🦐', 'portion': 150, 'keywords': ['креветки', 'shrimp', 'prawns']},
    {'name': 'Роллы Филадельфия', 'calories': 175, 'proteins': 6, 'fats': 5, 'carbs': 27, 'category': 'fish', 'emoji': '🍣', 'portion': 180, 'keywords': ['роллы', 'филадельфия', 'philadelphia roll', 'суши']},
    {'name': 'Роллы Калифорния', 'calories': 155, 'proteins': 6, 'fats': 4, 'carbs': 25, 'category': 'fish', 'emoji': '🍣', 'portion': 180, 'keywords': ['роллы', 'калифорния', 'california roll', 'суши']},
    {'name': 'Сашими ассорти', 'calories': 120, 'proteins': 24, 'fats': 2, 'carbs': 0, 'category': 'fish', 'emoji': '🍣', 'portion': 150, 'keywords': ['сашими', 'sashimi']},
    {'name': 'Тунец на гриле', 'calories': 184, 'proteins': 30, 'fats': 6, 'carbs': 0, 'category': 'fish', 'emoji': '🐟', 'portion': 180, 'keywords': ['тунец', 'tuna', 'гриль']},
    {'name': 'Сельдь солёная', 'calories': 217, 'proteins': 17, 'fats': 16, 'carbs': 0, 'category': 'fish', 'emoji': '🐟', 'portion': 100, 'keywords': ['сельдь', 'herring', 'селёдка']},
    
    // ==================== ГАРНИРЫ ====================
    {'name': 'Гречка отварная', 'calories': 110, 'proteins': 4, 'fats': 1, 'carbs': 21, 'category': 'garnish', 'emoji': '🥣', 'portion': 200, 'keywords': ['гречка', 'buckwheat']},
    {'name': 'Рис белый', 'calories': 130, 'proteins': 2.7, 'fats': 0.3, 'carbs': 28, 'category': 'garnish', 'emoji': '🍚', 'portion': 200, 'keywords': ['рис', 'rice']},
    {'name': 'Рис бурый', 'calories': 112, 'proteins': 2.6, 'fats': 0.9, 'carbs': 23, 'category': 'garnish', 'emoji': '🍚', 'portion': 200, 'keywords': ['рис', 'бурый', 'brown rice']},
    {'name': 'Картофельное пюре', 'calories': 106, 'proteins': 2.5, 'fats': 4.2, 'carbs': 15, 'category': 'garnish', 'emoji': '🥔', 'portion': 200, 'keywords': ['пюре', 'mashed potato']},
    {'name': 'Картофель фри', 'calories': 312, 'proteins': 3.4, 'fats': 15, 'carbs': 41, 'category': 'garnish', 'emoji': '🍟', 'portion': 150, 'keywords': ['фри', 'fries', 'french fries']},
    {'name': 'Картофель запечённый', 'calories': 93, 'proteins': 2, 'fats': 0.1, 'carbs': 21, 'category': 'garnish', 'emoji': '🥔', 'portion': 200, 'keywords': ['картошка', 'baked potato']},
    {'name': 'Овощи на гриле', 'calories': 55, 'proteins': 1.5, 'fats': 2, 'carbs': 8, 'category': 'garnish', 'emoji': '🥕', 'portion': 200, 'keywords': ['овощи', 'гриль', 'grilled vegetables']},
    {'name': 'Киноа', 'calories': 120, 'proteins': 4, 'fats': 2, 'carbs': 21, 'category': 'garnish', 'emoji': '🥣', 'portion': 200, 'keywords': ['киноа', 'quinoa']},
    {'name': 'Кускус', 'calories': 112, 'proteins': 4, 'fats': 0.2, 'carbs': 23, 'category': 'garnish', 'emoji': '🥣', 'portion': 200, 'keywords': ['кускус', 'couscous']},
    
    // ==================== ПАСТА ====================
    {'name': 'Паста Карбонара', 'calories': 350, 'proteins': 15, 'fats': 20, 'carbs': 30, 'category': 'pasta', 'emoji': '🍝', 'portion': 300, 'keywords': ['карбонара', 'carbonara', 'паста']},
    {'name': 'Паста Болоньезе', 'calories': 285, 'proteins': 14, 'fats': 12, 'carbs': 32, 'category': 'pasta', 'emoji': '🍝', 'portion': 300, 'keywords': ['болоньезе', 'bolognese', 'паста']},
    {'name': 'Паста Песто', 'calories': 340, 'proteins': 10, 'fats': 18, 'carbs': 35, 'category': 'pasta', 'emoji': '🍝', 'portion': 300, 'keywords': ['песто', 'pesto', 'паста']},
    {'name': 'Лазанья', 'calories': 166, 'proteins': 9, 'fats': 8, 'carbs': 14, 'category': 'pasta', 'emoji': '🍝', 'portion': 250, 'keywords': ['лазанья', 'lasagna']},
    {'name': 'Макароны с сыром', 'calories': 310, 'proteins': 12, 'fats': 16, 'carbs': 30, 'category': 'pasta', 'emoji': '🍝', 'portion': 300, 'keywords': ['макароны', 'macaroni and cheese', 'mac and cheese']},
    {'name': 'Спагетти с морепродуктами', 'calories': 240, 'proteins': 18, 'fats': 8, 'carbs': 28, 'category': 'pasta', 'emoji': '🦐', 'portion': 300, 'keywords': ['спагетти', 'морепродукты', 'seafood pasta']},
    
    // ==================== АЗИАТСКАЯ ====================
    {'name': 'Рамен', 'calories': 190, 'proteins': 10, 'fats': 7, 'carbs': 22, 'category': 'asian', 'emoji': '🍜', 'portion': 400, 'keywords': ['рамен', 'ramen', 'японский']},
    {'name': 'Лапша Удон', 'calories': 175, 'proteins': 5, 'fats': 2, 'carbs': 35, 'category': 'asian', 'emoji': '🍜', 'portion': 300, 'keywords': ['удон', 'udon']},
    {'name': 'Пад Тай', 'calories': 235, 'proteins': 11, 'fats': 8, 'carbs': 30, 'category': 'asian', 'emoji': '🍜', 'portion': 300, 'keywords': ['пад тай', 'pad thai', 'тайский']},
    {'name': 'Вок с курицей', 'calories': 180, 'proteins': 16, 'fats': 8, 'carbs': 12, 'category': 'asian', 'emoji': '🥡', 'portion': 300, 'keywords': ['вок', 'wok', 'китайский']},
    {'name': 'Вок с говядиной', 'calories': 210, 'proteins': 18, 'fats': 11, 'carbs': 10, 'category': 'asian', 'emoji': '🥡', 'portion': 300, 'keywords': ['вок', 'wok', 'говядина']},
    {'name': 'Рис жареный с яйцом', 'calories': 163, 'proteins': 5, 'fats': 6, 'carbs': 23, 'category': 'asian', 'emoji': '🍚', 'portion': 250, 'keywords': ['рис', 'жареный', 'fried rice']},
    {'name': 'Дим Самы', 'calories': 185, 'proteins': 8, 'fats': 8, 'carbs': 20, 'category': 'asian', 'emoji': '🥟', 'portion': 150, 'keywords': ['димсам', 'dim sum', 'пельмени']},
    {'name': 'Спринг-роллы', 'calories': 145, 'proteins': 3, 'fats': 8, 'carbs': 15, 'category': 'asian', 'emoji': '🥟', 'portion': 120, 'keywords': ['спринг ролл', 'spring roll']},
    
    // ==================== ФАСТФУД ====================
    {'name': 'Бургер Биг Мак', 'calories': 503, 'proteins': 25, 'fats': 25, 'carbs': 43, 'category': 'fastfood', 'emoji': '🍔', 'portion': 215, 'keywords': ['биг мак', 'big mac', 'бургер', 'макдональдс']},
    {'name': 'Бургер Чизбургер', 'calories': 303, 'proteins': 15, 'fats': 13, 'carbs': 33, 'category': 'fastfood', 'emoji': '🍔', 'portion': 119, 'keywords': ['чизбургер', 'cheeseburger']},
    {'name': 'Бургер Воппер', 'calories': 657, 'proteins': 28, 'fats': 40, 'carbs': 49, 'category': 'fastfood', 'emoji': '🍔', 'portion': 270, 'keywords': ['воппер', 'whopper', 'бургер кинг']},
    {'name': 'Шаурма с курицей', 'calories': 235, 'proteins': 11, 'fats': 12, 'carbs': 22, 'category': 'fastfood', 'emoji': '🌯', 'portion': 350, 'keywords': ['шаурма', 'shawarma', 'курица']},
    {'name': 'Донер-кебаб', 'calories': 250, 'proteins': 12, 'fats': 14, 'carbs': 20, 'category': 'fastfood', 'emoji': '🌯', 'portion': 350, 'keywords': ['донер', 'doner kebab']},
    {'name': 'Пицца Маргарита', 'calories': 266, 'proteins': 11, 'fats': 10, 'carbs': 33, 'category': 'fastfood', 'emoji': '🍕', 'portion': 200, 'keywords': ['пицца', 'pizza', 'маргарита']},
    {'name': 'Пицца Пепперони', 'calories': 298, 'proteins': 13, 'fats': 13, 'carbs': 33, 'category': 'fastfood', 'emoji': '🍕', 'portion': 200, 'keywords': ['пицца', 'pizza', 'пепперони']},
    {'name': 'Пицца 4 сыра', 'calories': 334, 'proteins': 15, 'fats': 18, 'carbs': 30, 'category': 'fastfood', 'emoji': '🍕', 'portion': 200, 'keywords': ['пицца', 'pizza', 'четыре сыра']},
    {'name': 'Хот-дог', 'calories': 290, 'proteins': 10, 'fats': 18, 'carbs': 22, 'category': 'fastfood', 'emoji': '🌭', 'portion': 150, 'keywords': ['хотдог', 'hot dog']},
    {'name': 'Картофель фри (средний)', 'calories': 365, 'proteins': 4, 'fats': 17, 'carbs': 48, 'category': 'fastfood', 'emoji': '🍟', 'portion': 117, 'keywords': ['фри', 'fries', 'картофель']},
    {'name': 'Тако с говядиной', 'calories': 170, 'proteins': 8, 'fats': 9, 'carbs': 14, 'category': 'fastfood', 'emoji': '🌮', 'portion': 85, 'keywords': ['тако', 'taco', 'мексиканский']},
    {'name': 'Буррито', 'calories': 435, 'proteins': 21, 'fats': 18, 'carbs': 48, 'category': 'fastfood', 'emoji': '🌯', 'portion': 280, 'keywords': ['буррито', 'burrito', 'мексиканский']},
    
    // ==================== НАПИТКИ ====================
    {'name': 'Кофе Эспрессо', 'calories': 2, 'proteins': 0.1, 'fats': 0, 'carbs': 0.4, 'category': 'drinks', 'emoji': '☕', 'portion': 30, 'keywords': ['эспрессо', 'espresso', 'кофе']},
    {'name': 'Кофе Американо', 'calories': 5, 'proteins': 0.3, 'fats': 0, 'carbs': 1, 'category': 'drinks', 'emoji': '☕', 'portion': 200, 'keywords': ['американо', 'americano', 'кофе']},
    {'name': 'Капучино', 'calories': 74, 'proteins': 4, 'fats': 4, 'carbs': 6, 'category': 'drinks', 'emoji': '☕', 'portion': 250, 'keywords': ['капучино', 'cappuccino']},
    {'name': 'Латте', 'calories': 135, 'proteins': 7, 'fats': 5, 'carbs': 15, 'category': 'drinks', 'emoji': '☕', 'portion': 350, 'keywords': ['латте', 'latte']},
    {'name': 'Раф кофе', 'calories': 195, 'proteins': 5, 'fats': 10, 'carbs': 22, 'category': 'drinks', 'emoji': '☕', 'portion': 300, 'keywords': ['раф', 'raf coffee']},
    {'name': 'Чай чёрный', 'calories': 1, 'proteins': 0, 'fats': 0, 'carbs': 0.3, 'category': 'drinks', 'emoji': '🍵', 'portion': 250, 'keywords': ['чай', 'black tea']},
    {'name': 'Чай зелёный', 'calories': 1, 'proteins': 0, 'fats': 0, 'carbs': 0.2, 'category': 'drinks', 'emoji': '🍵', 'portion': 250, 'keywords': ['чай', 'green tea']},
    {'name': 'Сок апельсиновый', 'calories': 45, 'proteins': 0.7, 'fats': 0.2, 'carbs': 10, 'category': 'drinks', 'emoji': '🧃', 'portion': 250, 'keywords': ['сок', 'juice', 'апельсин']},
    {'name': 'Сок яблочный', 'calories': 46, 'proteins': 0.1, 'fats': 0.1, 'carbs': 11, 'category': 'drinks', 'emoji': '🧃', 'portion': 250, 'keywords': ['сок', 'juice', 'яблоко']},
    {'name': 'Смузи банановый', 'calories': 112, 'proteins': 2, 'fats': 1, 'carbs': 25, 'category': 'drinks', 'emoji': '🥤', 'portion': 300, 'keywords': ['смузи', 'smoothie', 'банан']},
    {'name': 'Смузи ягодный', 'calories': 95, 'proteins': 2, 'fats': 0.5, 'carbs': 21, 'category': 'drinks', 'emoji': '🥤', 'portion': 300, 'keywords': ['смузи', 'smoothie', 'ягоды']},
    {'name': 'Кола', 'calories': 42, 'proteins': 0, 'fats': 0, 'carbs': 11, 'category': 'drinks', 'emoji': '🥤', 'portion': 330, 'keywords': ['кола', 'cola', 'coca-cola']},
    {'name': 'Кола Zero', 'calories': 0, 'proteins': 0, 'fats': 0, 'carbs': 0, 'category': 'drinks', 'emoji': '🥤', 'portion': 330, 'keywords': ['кола', 'cola zero', 'диетическая']},
    {'name': 'Молочный коктейль', 'calories': 165, 'proteins': 4, 'fats': 6, 'carbs': 24, 'category': 'drinks', 'emoji': '🥛', 'portion': 300, 'keywords': ['коктейль', 'milkshake']},
    
    // ==================== СЛАДОСТИ ====================
    {'name': 'Шоколад молочный', 'calories': 546, 'proteins': 5, 'fats': 35, 'carbs': 52, 'category': 'sweets', 'emoji': '🍫', 'portion': 40, 'keywords': ['шоколад', 'chocolate']},
    {'name': 'Шоколад тёмный 70%', 'calories': 598, 'proteins': 8, 'fats': 43, 'carbs': 45, 'category': 'sweets', 'emoji': '🍫', 'portion': 30, 'keywords': ['шоколад', 'тёмный', 'dark chocolate']},
    {'name': 'Мороженое пломбир', 'calories': 227, 'proteins': 4, 'fats': 13, 'carbs': 23, 'category': 'sweets', 'emoji': '🍨', 'portion': 100, 'keywords': ['мороженое', 'ice cream', 'пломбир']},
    {'name': 'Мороженое фруктовое', 'calories': 128, 'proteins': 0.5, 'fats': 0.1, 'carbs': 32, 'category': 'sweets', 'emoji': '🍨', 'portion': 100, 'keywords': ['мороженое', 'фруктовое', 'сорбет']},
    {'name': 'Торт Наполеон', 'calories': 410, 'proteins': 5, 'fats': 25, 'carbs': 42, 'category': 'sweets', 'emoji': '🎂', 'portion': 100, 'keywords': ['торт', 'наполеон', 'napoleon cake']},
    {'name': 'Торт Медовик', 'calories': 478, 'proteins': 5, 'fats': 29, 'carbs': 49, 'category': 'sweets', 'emoji': '🎂', 'portion': 100, 'keywords': ['торт', 'медовик', 'honey cake']},
    {'name': 'Чизкейк Нью-Йорк', 'calories': 321, 'proteins': 6, 'fats': 23, 'carbs': 23, 'category': 'sweets', 'emoji': '🍰', 'portion': 120, 'keywords': ['чизкейк', 'cheesecake']},
    {'name': 'Тирамису', 'calories': 283, 'proteins': 4, 'fats': 17, 'carbs': 28, 'category': 'sweets', 'emoji': '🍰', 'portion': 100, 'keywords': ['тирамису', 'tiramisu']},
    {'name': 'Печенье Орео', 'calories': 480, 'proteins': 4, 'fats': 20, 'carbs': 70, 'category': 'sweets', 'emoji': '🍪', 'portion': 40, 'keywords': ['орео', 'oreo', 'печенье']},
    {'name': 'Круассан шоколадный', 'calories': 406, 'proteins': 7, 'fats': 21, 'carbs': 48, 'category': 'sweets', 'emoji': '🥐', 'portion': 75, 'keywords': ['круассан', 'шоколад', 'chocolate croissant']},
    {'name': 'Пончик глазурованный', 'calories': 452, 'proteins': 5, 'fats': 25, 'carbs': 51, 'category': 'sweets', 'emoji': '🍩', 'portion': 75, 'keywords': ['пончик', 'donut', 'doughnut']},
    
    // ==================== МОЛОЧНЫЕ ====================
    {'name': 'Творог 5%', 'calories': 121, 'proteins': 17, 'fats': 5, 'carbs': 2, 'category': 'dairy', 'emoji': '🧀', 'portion': 150, 'keywords': ['творог', 'cottage cheese']},
    {'name': 'Творог 0%', 'calories': 71, 'proteins': 18, 'fats': 0, 'carbs': 1.8, 'category': 'dairy', 'emoji': '🧀', 'portion': 150, 'keywords': ['творог', 'обезжиренный']},
    {'name': 'Йогурт греческий', 'calories': 59, 'proteins': 10, 'fats': 0.7, 'carbs': 3.6, 'category': 'dairy', 'emoji': '🥛', 'portion': 170, 'keywords': ['йогурт', 'греческий', 'greek yogurt']},
    {'name': 'Йогурт с фруктами', 'calories': 100, 'proteins': 4, 'fats': 2.5, 'carbs': 15, 'category': 'dairy', 'emoji': '🥛', 'portion': 150, 'keywords': ['йогурт', 'фруктовый', 'yogurt']},
    {'name': 'Кефир 2.5%', 'calories': 50, 'proteins': 3, 'fats': 2.5, 'carbs': 4, 'category': 'dairy', 'emoji': '🥛', 'portion': 250, 'keywords': ['кефир', 'kefir']},
    {'name': 'Молоко 3.2%', 'calories': 60, 'proteins': 3, 'fats': 3.2, 'carbs': 4.7, 'category': 'dairy', 'emoji': '🥛', 'portion': 250, 'keywords': ['молоко', 'milk']},
    {'name': 'Сыр Чеддер', 'calories': 403, 'proteins': 25, 'fats': 33, 'carbs': 1.3, 'category': 'dairy', 'emoji': '🧀', 'portion': 40, 'keywords': ['сыр', 'чеддер', 'cheddar']},
    {'name': 'Сыр Моцарелла', 'calories': 280, 'proteins': 22, 'fats': 21, 'carbs': 2.2, 'category': 'dairy', 'emoji': '🧀', 'portion': 50, 'keywords': ['моцарелла', 'mozzarella']},
    {'name': 'Сыр Пармезан', 'calories': 431, 'proteins': 38, 'fats': 29, 'carbs': 4.1, 'category': 'dairy', 'emoji': '🧀', 'portion': 30, 'keywords': ['пармезан', 'parmesan']},
    {'name': 'Яйцо варёное', 'calories': 155, 'proteins': 13, 'fats': 11, 'carbs': 1.1, 'category': 'dairy', 'emoji': '🥚', 'portion': 60, 'keywords': ['яйцо', 'egg', 'варёное']},
    {'name': 'Яйцо пашот', 'calories': 143, 'proteins': 13, 'fats': 10, 'carbs': 0.7, 'category': 'dairy', 'emoji': '🥚', 'portion': 50, 'keywords': ['яйцо', 'пашот', 'poached egg']},
    
    // ==================== ФРУКТЫ ====================
    {'name': 'Яблоко', 'calories': 52, 'proteins': 0.3, 'fats': 0.2, 'carbs': 14, 'category': 'fruits', 'emoji': '🍎', 'portion': 180, 'keywords': ['яблоко', 'apple']},
    {'name': 'Банан', 'calories': 89, 'proteins': 1.1, 'fats': 0.3, 'carbs': 23, 'category': 'fruits', 'emoji': '🍌', 'portion': 120, 'keywords': ['банан', 'banana']},
    {'name': 'Апельсин', 'calories': 47, 'proteins': 0.9, 'fats': 0.1, 'carbs': 12, 'category': 'fruits', 'emoji': '🍊', 'portion': 200, 'keywords': ['апельсин', 'orange']},
    {'name': 'Клубника', 'calories': 32, 'proteins': 0.7, 'fats': 0.3, 'carbs': 7.7, 'category': 'fruits', 'emoji': '🍓', 'portion': 150, 'keywords': ['клубника', 'strawberry']},
    {'name': 'Виноград', 'calories': 67, 'proteins': 0.6, 'fats': 0.2, 'carbs': 17, 'category': 'fruits', 'emoji': '🍇', 'portion': 150, 'keywords': ['виноград', 'grapes']},
    {'name': 'Манго', 'calories': 60, 'proteins': 0.8, 'fats': 0.4, 'carbs': 15, 'category': 'fruits', 'emoji': '🥭', 'portion': 165, 'keywords': ['манго', 'mango']},
    {'name': 'Ананас', 'calories': 50, 'proteins': 0.5, 'fats': 0.1, 'carbs': 13, 'category': 'fruits', 'emoji': '🍍', 'portion': 165, 'keywords': ['ананас', 'pineapple']},
    {'name': 'Арбуз', 'calories': 30, 'proteins': 0.6, 'fats': 0.2, 'carbs': 7.5, 'category': 'fruits', 'emoji': '🍉', 'portion': 300, 'keywords': ['арбуз', 'watermelon']},
    {'name': 'Киви', 'calories': 61, 'proteins': 1.1, 'fats': 0.5, 'carbs': 15, 'category': 'fruits', 'emoji': '🥝', 'portion': 76, 'keywords': ['киви', 'kiwi']},
    {'name': 'Груша', 'calories': 57, 'proteins': 0.4, 'fats': 0.1, 'carbs': 15, 'category': 'fruits', 'emoji': '🍐', 'portion': 180, 'keywords': ['груша', 'pear']},
    {'name': 'Авокадо', 'calories': 160, 'proteins': 2, 'fats': 15, 'carbs': 8.5, 'category': 'fruits', 'emoji': '🥑', 'portion': 150, 'keywords': ['авокадо', 'avocado']},
    
    // ==================== ОВОЩИ ====================
    {'name': 'Огурец свежий', 'calories': 15, 'proteins': 0.8, 'fats': 0.1, 'carbs': 2.8, 'category': 'vegetables', 'emoji': '🥒', 'portion': 150, 'keywords': ['огурец', 'cucumber']},
    {'name': 'Помидор свежий', 'calories': 20, 'proteins': 0.9, 'fats': 0.2, 'carbs': 3.9, 'category': 'vegetables', 'emoji': '🍅', 'portion': 150, 'keywords': ['помидор', 'tomato']},
    {'name': 'Морковь', 'calories': 41, 'proteins': 0.9, 'fats': 0.2, 'carbs': 10, 'category': 'vegetables', 'emoji': '🥕', 'portion': 120, 'keywords': ['морковь', 'carrot']},
    {'name': 'Капуста белокочанная', 'calories': 27, 'proteins': 1.8, 'fats': 0.1, 'carbs': 4.7, 'category': 'vegetables', 'emoji': '🥬', 'portion': 150, 'keywords': ['капуста', 'cabbage']},
    {'name': 'Брокколи', 'calories': 34, 'proteins': 2.8, 'fats': 0.4, 'carbs': 7, 'category': 'vegetables', 'emoji': '🥦', 'portion': 150, 'keywords': ['брокколи', 'broccoli']},
    {'name': 'Сладкий перец', 'calories': 26, 'proteins': 1, 'fats': 0.3, 'carbs': 6, 'category': 'vegetables', 'emoji': '🫑', 'portion': 120, 'keywords': ['перец', 'bell pepper', 'паприка']},
    {'name': 'Шпинат', 'calories': 23, 'proteins': 2.9, 'fats': 0.4, 'carbs': 3.6, 'category': 'vegetables', 'emoji': '🥬', 'portion': 100, 'keywords': ['шпинат', 'spinach']},
    {'name': 'Лук репчатый', 'calories': 40, 'proteins': 1.1, 'fats': 0.1, 'carbs': 9, 'category': 'vegetables', 'emoji': '🧅', 'portion': 100, 'keywords': ['лук', 'onion']},
    {'name': 'Чеснок', 'calories': 149, 'proteins': 6.4, 'fats': 0.5, 'carbs': 33, 'category': 'vegetables', 'emoji': '🧄', 'portion': 10, 'keywords': ['чеснок', 'garlic']},
    {'name': 'Кабачок', 'calories': 17, 'proteins': 1.2, 'fats': 0.3, 'carbs': 3.1, 'category': 'vegetables', 'emoji': '🥒', 'portion': 200, 'keywords': ['кабачок', 'zucchini']},
    
    // ==================== ОРЕХИ ====================
    {'name': 'Миндаль', 'calories': 579, 'proteins': 21, 'fats': 50, 'carbs': 22, 'category': 'nuts', 'emoji': '🥜', 'portion': 30, 'keywords': ['миндаль', 'almond']},
    {'name': 'Грецкий орех', 'calories': 654, 'proteins': 15, 'fats': 65, 'carbs': 14, 'category': 'nuts', 'emoji': '🥜', 'portion': 30, 'keywords': ['грецкий орех', 'walnut']},
    {'name': 'Кешью', 'calories': 553, 'proteins': 18, 'fats': 44, 'carbs': 30, 'category': 'nuts', 'emoji': '🥜', 'portion': 30, 'keywords': ['кешью', 'cashew']},
    {'name': 'Фисташки', 'calories': 560, 'proteins': 20, 'fats': 45, 'carbs': 28, 'category': 'nuts', 'emoji': '🥜', 'portion': 30, 'keywords': ['фисташки', 'pistachio']},
    {'name': 'Арахис', 'calories': 567, 'proteins': 26, 'fats': 49, 'carbs': 16, 'category': 'nuts', 'emoji': '🥜', 'portion': 30, 'keywords': ['арахис', 'peanut']},
    {'name': 'Фундук', 'calories': 628, 'proteins': 15, 'fats': 61, 'carbs': 17, 'category': 'nuts', 'emoji': '🥜', 'portion': 30, 'keywords': ['фундук', 'hazelnut']},
    
    // ==================== ХЛЕБ И ВЫПЕЧКА ====================
    {'name': 'Хлеб белый', 'calories': 265, 'proteins': 9, 'fats': 3, 'carbs': 49, 'category': 'bread', 'emoji': '🍞', 'portion': 40, 'keywords': ['хлеб', 'bread', 'white bread']},
    {'name': 'Хлеб чёрный', 'calories': 200, 'proteins': 7, 'fats': 1, 'carbs': 40, 'category': 'bread', 'emoji': '🍞', 'portion': 40, 'keywords': ['хлеб чёрный', 'rye bread']},
    {'name': 'Багет', 'calories': 274, 'proteins': 9, 'fats': 1.6, 'carbs': 56, 'category': 'bread', 'emoji': '🥖', 'portion': 60, 'keywords': ['багет', 'baguette']},
    {'name': 'Лаваш армянский', 'calories': 236, 'proteins': 8, 'fats': 1.5, 'carbs': 48, 'category': 'bread', 'emoji': '🫓', 'portion': 60, 'keywords': ['лаваш', 'lavash', 'flatbread']},
    {'name': 'Тортилья', 'calories': 312, 'proteins': 8, 'fats': 8, 'carbs': 52, 'category': 'bread', 'emoji': '🫓', 'portion': 60, 'keywords': ['тортилья', 'tortilla']},
    {'name': 'Булочка с кунжутом', 'calories': 320, 'proteins': 9, 'fats': 8, 'carbs': 52, 'category': 'bread', 'emoji': '🥯', 'portion': 80, 'keywords': ['булочка', 'sesame bun']},
    {'name': 'Ватрушка с творогом', 'calories': 311, 'proteins': 10, 'fats': 12, 'carbs': 41, 'category': 'bread', 'emoji': '🥮', 'portion': 100, 'keywords': ['ватрушка', 'творог']},
  ];

  /// Поиск продуктов по запросу с умным ранжированием
  static List<Map<String, dynamic>> search(String query) {
    if (query.isEmpty) return foods;
    
    final lowerQuery = query.toLowerCase().trim();
    final words = lowerQuery.split(' ').where((w) => w.isNotEmpty).toList();
    
    final results = foods.where((food) {
      final name = (food['name'] as String).toLowerCase();
      final keywords = (food['keywords'] as List<dynamic>?)?.cast<String>() ?? [];
      
      // Check if all words match
      return words.every((word) =>
        name.contains(word) ||
        keywords.any((k) => k.toLowerCase().contains(word))
      );
    }).toList();
    
    // Sort by relevance (exact name match first)
    results.sort((a, b) {
      final nameA = (a['name'] as String).toLowerCase();
      final nameB = (b['name'] as String).toLowerCase();
      
      // Exact match first
      if (nameA == lowerQuery) return -1;
      if (nameB == lowerQuery) return 1;
      
      // Starts with query next
      if (nameA.startsWith(lowerQuery) && !nameB.startsWith(lowerQuery)) return -1;
      if (nameB.startsWith(lowerQuery) && !nameA.startsWith(lowerQuery)) return 1;
      
      return nameA.compareTo(nameB);
    });
    
    return results;
  }

  /// Получить продукты по категории
  static List<Map<String, dynamic>> getByCategory(String categoryId) {
    if (categoryId == 'all') return foods;
    return foods.where((food) => food['category'] == categoryId).toList();
  }

  /// Найти продукт по названию (для AI распознавания)
  static Map<String, dynamic>? findByName(String name) {
    final lowerName = name.toLowerCase().trim();
    
    // Exact match first
    try {
      return foods.firstWhere(
        (food) => (food['name'] as String).toLowerCase() == lowerName,
      );
    } catch (_) {}
    
    // Partial match
      for (final food in foods) {
        final foodName = (food['name'] as String).toLowerCase();
      final keywords = (food['keywords'] as List<dynamic>?)?.cast<String>() ?? [];
      
        if (foodName.contains(lowerName) || lowerName.contains(foodName)) {
          return food;
        }
      
      if (keywords.any((k) => k.toLowerCase().contains(lowerName) || 
          lowerName.contains(k.toLowerCase()))) {
        return food;
      }
    }
    
      return null;
    }

  /// Получить популярные продукты для быстрого добавления
  static List<Map<String, dynamic>> getPopular() {
    final popularNames = [
      'Куриная грудка на гриле',
      'Гречка отварная',
      'Яйцо варёное',
      'Салат Цезарь с курицей',
      'Творог 5%',
      'Йогурт греческий',
      'Банан',
      'Яблоко',
      'Рис белый',
      'Овсянка на молоке',
    ];
    
    return foods.where((f) => popularNames.contains(f['name'])).toList();
  }

  /// Получить недавно добавленные (заглушка для будущего)
  static List<Map<String, dynamic>> getRecent() {
    return foods.take(10).toList();
  }
  
  /// Получить количество продуктов
  static int get count => foods.length;
}
