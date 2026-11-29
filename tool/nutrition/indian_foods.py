"""Adds Indian foods to the bundled food list (assets/data/foods.json).

    python -I tool/nutrition/indian_foods.py

Idempotent: removes any earlier Indian rows (ids from 9_000_000) and their
categories, then appends these. IDS ARE PERMANENT: logged meals keep the id,
so never renumber or reuse one; add new foods with new ids at the end.

Values are per 100 g as eaten (cooked dishes as served, dry goods as sold):
approximate typical values for home recipes, street food and common packs,
in line with the Indian Food Composition Tables (NIN, 2017) for ingredients.
Real recipes and brands vary; a pack label is always the better number.
Branded items are named generically ("like Maggi") and are not brand data.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOODS = ROOT / 'assets' / 'data' / 'foods.json'
FIRST_ID = 9_000_000

CATEGORIES = {
    'bread': 'Indian: Breads & rice',
    'curry': 'Indian: Dals & curries',
    'meat': 'Indian: Non-veg dishes',
    'tiffin': 'Indian: Breakfast & tiffin',
    'snack': 'Indian: Snacks & street food',
    'sweet': 'Indian: Sweets',
    'drink': 'Indian: Drinks',
    'pack': 'Indian: Packaged & instant',
    'basic': 'Indian: Staples & dairy',
}

KATORI = ('1 katori', 150)
PLATE = ('1 plate', 250)
TBSP = ('1 tbsp', 15)
TSP = ('1 tsp', 5)
GLASS = ('1 glass', 250)
CUP = ('1 cup', 150)
HANDFUL = ('1 handful', 30)

# (id, name, category, kcal, protein, carbs, fat, fibre, portions)
ROWS = [
    # Breads & rice
    (9000001, 'Roti / chapati, whole wheat (phulka)', 'bread', 264, 9.6, 50, 3.7, 6.5, [('1 roti', 40), ('1 large roti', 60)]),
    (9000002, 'Roti / chapati, whole wheat, with ghee', 'bread', 318, 8.8, 46, 11, 6, [('1 roti', 45)]),
    (9000003, 'Paratha, plain (layered)', 'bread', 326, 7.5, 45, 13, 5, [('1 paratha', 80)]),
    (9000004, 'Aloo paratha (potato stuffed)', 'bread', 260, 5.5, 36, 10.5, 3.5, [('1 paratha', 120)]),
    (9000005, 'Gobi paratha (cauliflower stuffed)', 'bread', 246, 6, 33, 10, 4, [('1 paratha', 120)]),
    (9000006, 'Paneer paratha', 'bread', 289, 10, 32, 13.5, 3, [('1 paratha', 120)]),
    (9000007, 'Methi thepla', 'bread', 300, 8, 40, 12, 6, [('1 thepla', 40)]),
    (9000008, 'Naan, plain', 'bread', 286, 9, 50, 5.6, 2, [('1 naan', 90)]),
    (9000009, 'Butter naan', 'bread', 329, 8.5, 48, 11.5, 2, [('1 naan', 100)]),
    (9000010, 'Garlic naan', 'bread', 320, 8.5, 48, 10.5, 2, [('1 naan', 100)]),
    (9000011, 'Tandoori roti', 'bread', 269, 9, 52, 2.8, 5, [('1 roti', 60)]),
    (9000012, 'Kulcha', 'bread', 299, 8, 50, 7.5, 2, [('1 kulcha', 90)]),
    (9000013, 'Puri (fried)', 'bread', 349, 7, 42, 17, 3, [('1 puri', 25)]),
    (9000014, 'Bhatura', 'bread', 342, 7.5, 42, 16, 2, [('1 bhatura', 70)]),
    (9000015, 'Makki di roti (maize)', 'bread', 280, 6, 45, 8.5, 6, [('1 roti', 70)]),
    (9000016, 'Bajra roti (pearl millet)', 'bread', 281, 8, 50, 5.5, 8, [('1 roti', 50)]),
    (9000017, 'Jowar roti / bhakri (sorghum)', 'bread', 271, 8, 53, 3, 7, [('1 roti', 50)]),
    (9000018, 'Ragi roti (finger millet)', 'bread', 260, 6, 49, 4.5, 8, [('1 roti', 50)]),
    (9000019, 'Rumali roti', 'bread', 270, 8, 52, 3.3, 2, [('1 roti', 50)]),
    (9000020, 'Malabar parotta', 'bread', 322, 7, 45, 12.7, 2, [('1 parotta', 90)]),
    (9000021, 'Rice, white, steamed (chawal)', 'bread', 126, 2.7, 28, 0.3, 0.4, [KATORI, ('1 cup', 160), PLATE]),
    (9000022, 'Rice, brown, cooked', 'bread', 112, 2.6, 23.5, 0.9, 1.8, [KATORI, ('1 cup', 160)]),
    (9000023, 'Jeera rice', 'bread', 166, 3, 29, 4.2, 0.6, [KATORI, PLATE]),
    (9000024, 'Veg pulao', 'bread', 161, 3.5, 26, 4.8, 1.5, [KATORI, PLATE]),
    (9000025, 'Veg biryani', 'bread', 170, 4, 26, 5.6, 1.8, [KATORI, ('1 plate', 300)]),
    (9000026, 'Chicken biryani', 'bread', 189, 9, 22, 7.2, 1, [KATORI, ('1 plate', 350)]),
    (9000027, 'Mutton biryani', 'bread', 210, 9.5, 21, 9.8, 1, [KATORI, ('1 plate', 350)]),
    (9000028, 'Egg biryani', 'bread', 179, 7, 23, 6.6, 1, [KATORI, ('1 plate', 300)]),
    (9000029, 'Curd rice (thayir sadam)', 'bread', 120, 3.5, 18, 3.8, 0.5, [('1 katori', 200)]),
    (9000030, 'Lemon rice', 'bread', 165, 3, 27, 5, 1, [KATORI, PLATE]),
    (9000031, 'Tamarind rice (puliyogare)', 'bread', 176, 3, 28, 5.8, 1.5, [KATORI, PLATE]),
    (9000032, 'Khichdi, dal', 'bread', 115, 4.5, 18, 2.8, 2, [('1 katori', 200), PLATE]),
    (9000033, 'Fried rice, veg (Indo-Chinese)', 'bread', 170, 3.5, 26, 5.8, 1.2, [('1 plate', 300)]),
    (9000034, 'Bisi bele bath', 'bread', 139, 4.5, 20, 4.6, 2.5, [('1 katori', 200)]),
    # Dals & curries
    (9000101, 'Dal tadka (toor / arhar)', 'curry', 104, 5.5, 12, 3.8, 3, [KATORI]),
    (9000102, 'Dal fry', 'curry', 110, 5.5, 12.5, 4.2, 3, [KATORI]),
    (9000103, 'Toor dal, plain cooked', 'curry', 85, 5.5, 13, 1.2, 3, [KATORI]),
    (9000104, 'Moong dal, cooked', 'curry', 95, 6, 12.5, 2.3, 2.5, [KATORI]),
    (9000105, 'Masoor dal, cooked', 'curry', 100, 6.5, 13, 2.5, 3, [KATORI]),
    (9000106, 'Chana dal, cooked', 'curry', 120, 6.5, 15, 3.8, 4, [KATORI]),
    (9000107, 'Dal makhani', 'curry', 150, 5.5, 13, 8.5, 4, [KATORI]),
    (9000108, 'Rajma (kidney bean curry)', 'curry', 120, 5.5, 15, 4.2, 5, [KATORI]),
    (9000109, 'Chole / chana masala', 'curry', 145, 6, 18, 5.4, 6, [KATORI]),
    (9000110, 'Kala chana curry', 'curry', 130, 7, 17, 3.8, 6, [KATORI]),
    (9000111, 'Sambar', 'curry', 70, 3, 9, 2.4, 2.5, [KATORI]),
    (9000112, 'Rasam', 'curry', 35, 1, 5, 1.2, 0.8, [KATORI]),
    (9000113, 'Kadhi pakora', 'curry', 115, 4, 9, 7, 1, [KATORI]),
    (9000114, 'Kadhi, plain', 'curry', 70, 3, 6, 3.8, 0.5, [KATORI]),
    (9000115, 'Palak paneer', 'curry', 147, 7, 5, 11, 2, [KATORI]),
    (9000116, 'Paneer butter masala', 'curry', 230, 8, 8, 18.5, 1.5, [KATORI]),
    (9000117, 'Shahi paneer', 'curry', 239, 8, 8, 19.5, 1.5, [KATORI]),
    (9000118, 'Kadai paneer', 'curry', 192, 8.5, 7, 14.5, 2, [KATORI]),
    (9000119, 'Matar paneer', 'curry', 165, 7.5, 8, 11.5, 2.5, [KATORI]),
    (9000120, 'Paneer bhurji', 'curry', 230, 12, 5, 18, 1, [KATORI]),
    (9000121, 'Aloo gobi', 'curry', 104, 2.5, 11, 5.6, 3, [KATORI]),
    (9000122, 'Aloo matar', 'curry', 111, 3, 13, 5.2, 3, [KATORI]),
    (9000123, 'Jeera aloo', 'curry', 135, 2, 17, 6.6, 2, [KATORI]),
    (9000124, 'Dum aloo', 'curry', 146, 2.3, 14, 9, 2, [KATORI]),
    (9000125, 'Bhindi masala / fry (okra)', 'curry', 116, 2.5, 8, 8.2, 3.5, [KATORI]),
    (9000126, 'Baingan bharta', 'curry', 95, 2, 7, 6.6, 3, [KATORI]),
    (9000127, 'Mixed veg curry', 'curry', 100, 2.5, 9, 6, 3, [KATORI]),
    (9000128, 'Malai kofta', 'curry', 220, 5, 13, 16.5, 1.5, [KATORI]),
    (9000129, 'Lauki sabzi (bottle gourd)', 'curry', 55, 1, 5, 3.4, 1.5, [KATORI]),
    (9000130, 'Cabbage sabzi', 'curry', 70, 1.8, 6, 4.3, 2.5, [KATORI]),
    (9000131, 'Methi aloo', 'curry', 120, 2.6, 13, 6.4, 2.5, [KATORI]),
    (9000132, 'Sarson ka saag', 'curry', 95, 3, 6, 6.6, 3, [KATORI]),
    (9000133, 'Undhiyu', 'curry', 151, 3.5, 14, 9, 4, [KATORI]),
    (9000134, 'Avial', 'curry', 109, 2.2, 8, 7.6, 3, [KATORI]),
    (9000135, 'Beans poriyal / thoran', 'curry', 90, 2.4, 7, 5.8, 3, [KATORI]),
    (9000136, 'Veg stew, Kerala', 'curry', 110, 2, 8, 7.8, 2, [KATORI]),
    (9000137, 'Pithla (besan curry)', 'curry', 140, 6, 12, 7.5, 2.5, [KATORI]),
    (9000138, 'Soya chunks curry', 'curry', 120, 9, 8, 5.8, 3, [KATORI]),
    (9000139, 'Raita, cucumber', 'curry', 59, 3, 5, 3, 0.5, [KATORI]),
    (9000140, 'Raita, boondi', 'curry', 95, 3.3, 8, 5.6, 0.5, [KATORI]),
    # Non-veg
    (9000201, 'Butter chicken (murgh makhani)', 'meat', 180, 12, 5, 12.5, 0.8, [KATORI]),
    (9000202, 'Chicken curry, home style', 'meat', 151, 13, 4, 9.2, 0.8, [KATORI]),
    (9000203, 'Chicken tikka masala', 'meat', 166, 13, 6, 10, 1, [KATORI]),
    (9000204, 'Chicken korma', 'meat', 199, 13, 6, 13.7, 1, [KATORI]),
    (9000205, 'Tandoori chicken', 'meat', 160, 24, 3, 5.8, 0.5, [('1 leg piece', 120), ('1 half chicken', 300)]),
    (9000206, 'Chicken tikka (dry)', 'meat', 166, 25, 3, 6, 0.5, [('1 piece', 30), ('1 plate (6 pieces)', 180)]),
    (9000207, 'Chicken 65', 'meat', 247, 18, 10, 15, 0.8, [('1 plate', 150)]),
    (9000208, 'Chilli chicken', 'meat', 220, 15, 10, 13.4, 1, [('1 plate', 200)]),
    (9000209, 'Chicken seekh kebab', 'meat', 232, 18, 4, 16, 0.5, [('1 kebab', 50)]),
    (9000210, 'Mutton curry / rogan josh', 'meat', 190, 14, 3, 13.5, 0.8, [KATORI]),
    (9000211, 'Keema, mutton', 'meat', 210, 15, 5, 14.5, 1, [KATORI]),
    (9000212, 'Fish curry', 'meat', 131, 13, 4, 7, 0.5, [KATORI]),
    (9000213, 'Fish fry, masala', 'meat', 221, 20, 6, 13, 0.5, [('1 piece', 80)]),
    (9000214, 'Prawn curry', 'meat', 140, 13, 5, 7.6, 0.5, [KATORI]),
    (9000215, 'Egg curry', 'meat', 151, 8.5, 5, 10.8, 1, [KATORI]),
    (9000216, 'Egg bhurji', 'meat', 186, 11, 3, 14.4, 0.5, [KATORI]),
    (9000217, 'Masala omelette', 'meat', 175, 10.5, 3, 13.4, 0.5, [('1 omelette (2 eggs)', 130)]),
    # Breakfast & tiffin
    (9000301, 'Idli', 'tiffin', 128, 4, 27, 0.4, 1, [('1 idli', 40)]),
    (9000302, 'Rava idli', 'tiffin', 160, 4.5, 25, 4.7, 1, [('1 idli', 50)]),
    (9000303, 'Dosa, plain', 'tiffin', 165, 4, 26, 5, 1, [('1 dosa', 80)]),
    (9000304, 'Masala dosa', 'tiffin', 190, 4, 28, 6.9, 1.5, [('1 dosa', 175)]),
    (9000305, 'Rava dosa', 'tiffin', 200, 4, 28, 8, 1, [('1 dosa', 100)]),
    (9000306, 'Uttapam', 'tiffin', 160, 4.5, 25, 4.7, 1.5, [('1 uttapam', 120)]),
    (9000307, 'Medu vada', 'tiffin', 290, 8.5, 28, 16, 4, [('1 vada', 40)]),
    (9000308, 'Upma, rava', 'tiffin', 151, 3.5, 22, 5.4, 1.5, [('1 katori', 180)]),
    (9000309, 'Poha (kanda poha)', 'tiffin', 161, 3, 27, 4.6, 1.5, [('1 plate', 180)]),
    (9000310, 'Sabudana khichdi', 'tiffin', 201, 2.5, 32, 7, 1, [('1 katori', 180)]),
    (9000311, 'Pongal, ven', 'tiffin', 150, 4, 20, 6, 1.5, [('1 katori', 180)]),
    (9000312, 'Dhokla, khaman', 'tiffin', 161, 6.5, 22, 5.2, 2, [('1 piece', 35)]),
    (9000313, 'Besan chilla', 'tiffin', 191, 9, 22, 7.4, 4, [('1 chilla', 70)]),
    (9000314, 'Moong dal chilla', 'tiffin', 171, 9.5, 21, 5.4, 3, [('1 chilla', 70)]),
    (9000315, 'Appam', 'tiffin', 151, 2.5, 30, 2.3, 1, [('1 appam', 50)]),
    (9000316, 'Puttu', 'tiffin', 165, 3.5, 35, 1.2, 2, [('1 piece', 100)]),
    (9000317, 'Pesarattu', 'tiffin', 170, 8, 24, 4.7, 3, [('1 pesarattu', 100)]),
    (9000318, 'Semiya upma (vermicelli)', 'tiffin', 161, 3.5, 25, 5.2, 1.2, [('1 katori', 180)]),
    (9000319, 'Daliya, salted (broken wheat)', 'tiffin', 95, 3.2, 16, 2, 2.5, [('1 katori', 200)]),
    (9000320, 'Coconut chutney', 'tiffin', 232, 2.8, 8, 21, 5, [TBSP, ('1 katori', 50)]),
    (9000321, 'Tomato chutney', 'tiffin', 90, 1.5, 9, 5.4, 1.5, [TBSP]),
    (9000322, 'Green chutney (mint-coriander)', 'tiffin', 61, 2.2, 7, 2.7, 2.5, [TBSP]),
    (9000323, 'Pickle / achar, mango', 'tiffin', 181, 1.2, 9, 15.6, 2.5, [TSP, TBSP]),
    (9000324, 'Papad, roasted (urad)', 'tiffin', 339, 22, 56, 3, 9, [('1 papad', 12)]),
    (9000325, 'Papad, fried', 'tiffin', 468, 18, 45, 24, 7, [('1 papad', 15)]),
    # Snacks & street food
    (9000401, 'Samosa, aloo', 'snack', 290, 5, 32, 15.8, 3, [('1 samosa', 80)]),
    (9000402, 'Kachori', 'snack', 408, 8, 40, 24, 4, [('1 kachori', 60)]),
    (9000403, 'Pani puri / golgappa', 'snack', 161, 3.5, 26, 4.8, 2, [('1 puri', 20), ('1 plate (6)', 120)]),
    (9000404, 'Bhel puri', 'snack', 179, 4.5, 30, 4.6, 2.5, [('1 plate', 150)]),
    (9000405, 'Sev puri', 'snack', 259, 5.5, 30, 13, 2.5, [('1 plate', 150)]),
    (9000406, 'Dahi puri', 'snack', 190, 4.5, 25, 8, 2, [('1 plate', 150)]),
    (9000407, 'Pav bhaji, bhaji only', 'snack', 120, 2.5, 13, 6.4, 3, [('1 katori', 200)]),
    (9000408, 'Pav (bun)', 'snack', 278, 8.5, 52, 4, 2, [('1 pav', 40)]),
    (9000409, 'Vada pav', 'snack', 288, 6, 40, 11.6, 3, [('1 vada pav', 150)]),
    (9000410, 'Pakora / bhajiya, onion', 'snack', 328, 7, 30, 20, 3.5, [('1 piece', 20), ('1 plate', 120)]),
    (9000411, 'Aloo tikki', 'snack', 210, 3.5, 26, 10.2, 2.5, [('1 tikki', 60)]),
    (9000412, 'Aloo tikki chaat', 'snack', 190, 4.5, 25, 8, 3, [('1 plate', 200)]),
    (9000413, 'Papdi chaat', 'snack', 233, 5.5, 28, 11, 2.5, [('1 plate', 150)]),
    (9000414, 'Dahi vada / dahi bhalla', 'snack', 160, 5.5, 18, 7.3, 2, [('1 piece', 70)]),
    (9000415, 'Momos, veg, steamed', 'snack', 170, 5, 28, 4.2, 2, [('1 momo', 30), ('1 plate (8)', 240)]),
    (9000416, 'Momos, chicken, steamed', 'snack', 190, 9.5, 24, 6.2, 1, [('1 momo', 30), ('1 plate (8)', 240)]),
    (9000417, 'Momos, veg, fried', 'snack', 260, 5, 30, 13.4, 2, [('1 momo', 30), ('1 plate (8)', 240)]),
    (9000418, 'Hakka noodles, veg', 'snack', 170, 4, 26, 5.6, 1.5, [PLATE]),
    (9000419, 'Chilli paneer', 'snack', 241, 11, 10, 17.5, 1.5, [('1 plate', 200)]),
    (9000420, 'Gobi manchurian, dry', 'snack', 232, 4, 24, 13.3, 2.5, [('1 plate', 200)]),
    (9000421, 'Veg manchurian, gravy', 'snack', 150, 3, 14, 9.1, 2, [KATORI]),
    (9000422, 'Spring roll, veg, fried', 'snack', 260, 4.5, 28, 14.4, 2, [('1 roll', 60)]),
    (9000423, 'Kathi roll, chicken', 'snack', 232, 11, 25, 9.8, 1.5, [('1 roll', 200)]),
    (9000424, 'Kathi roll, paneer', 'snack', 250, 9, 26, 12.2, 1.5, [('1 roll', 200)]),
    (9000425, 'Egg roll', 'snack', 240, 9.5, 25, 11.3, 1.5, [('1 roll', 200)]),
    (9000426, 'Chicken shawarma roll', 'snack', 230, 12, 22, 10.4, 1.5, [('1 roll', 200)]),
    (9000427, 'Dabeli', 'snack', 240, 5, 36, 8.4, 3, [('1 dabeli', 120)]),
    (9000428, 'Misal, without pav', 'snack', 150, 6, 15, 7.3, 4, [('1 katori', 250)]),
    (9000429, 'Khandvi', 'snack', 171, 7, 17, 8.3, 2, [('1 piece', 20)]),
    (9000430, 'Bread pakora', 'snack', 289, 7, 30, 15.7, 2, [('1 piece', 80)]),
    (9000431, 'Sabudana vada', 'snack', 281, 2.5, 34, 15, 1, [('1 vada', 50)]),
    (9000432, 'Sprouts chaat, moong', 'snack', 110, 7, 17, 1.6, 4, [('1 katori', 100)]),
    (9000433, 'Bhutta, roasted corn cob', 'snack', 115, 3.4, 23, 1.3, 2.5, [('1 cob (edible part)', 100)]),
    (9000434, 'Sandwich, veg, Bombay style', 'snack', 200, 5, 28, 7.6, 2.5, [('1 sandwich', 150)]),
    (9000435, 'Sandwich, grilled cheese, street style', 'snack', 280, 10, 30, 13.3, 2, [('1 sandwich', 150)]),
    (9000436, 'Litti', 'snack', 310, 9, 45, 10.4, 6, [('1 litti', 80)]),
    (9000437, 'Baati with ghee', 'snack', 400, 8, 50, 18.7, 5, [('1 baati', 70)]),
    (9000438, 'Thukpa', 'snack', 70, 4, 9, 2, 1, [('1 bowl', 350)]),
    (9000439, 'Namak para', 'snack', 468, 8, 55, 24, 2.5, [HANDFUL]),
    (9000440, 'Mathri', 'snack', 501, 8, 52, 29, 2.5, [('1 mathri', 15)]),
    (9000441, 'Chakli / murukku', 'snack', 521, 9, 55, 29.5, 4, [('1 piece', 15)]),
    (9000442, 'Banana chips, Kerala', 'snack', 520, 2.3, 58, 31, 4, [HANDFUL]),
    (9000443, 'Aloo bhujia', 'snack', 559, 12, 40, 39, 4, [HANDFUL]),
    (9000444, 'Namkeen mixture', 'snack', 536, 13, 40, 36, 5, [HANDFUL]),
    (9000445, 'Sev, plain', 'snack', 560, 14, 45, 36, 5, [HANDFUL]),
    (9000446, 'Roasted chana (bengal gram)', 'snack', 369, 22.5, 58, 5.2, 12, [HANDFUL]),
    (9000447, 'Makhana, roasted (fox nut)', 'snack', 348, 9.7, 77, 0.1, 7, [('1 cup', 15)]),
    (9000448, 'Peanut chikki', 'snack', 501, 14, 55, 25, 4, [('1 piece', 25)]),
    # Sweets
    (9000501, 'Gulab jamun', 'sweet', 302, 4.5, 48, 10.2, 0.5, [('1 piece', 40)]),
    (9000502, 'Rasgulla', 'sweet', 184, 4, 38, 1.8, 0, [('1 piece', 40)]),
    (9000503, 'Rasmalai', 'sweet', 223, 6, 28, 9.7, 0, [('1 piece', 60)]),
    (9000504, 'Jalebi', 'sweet', 400, 2.5, 66, 14, 0.5, [('1 piece', 25)]),
    (9000505, 'Kaju katli', 'sweet', 520, 11, 56, 28, 2, [('1 piece', 15)]),
    (9000506, 'Besan ladoo', 'sweet', 500, 9, 52, 28.5, 3, [('1 ladoo', 35)]),
    (9000507, 'Motichoor ladoo', 'sweet', 450, 6, 58, 21.5, 1.5, [('1 ladoo', 40)]),
    (9000508, 'Coconut ladoo', 'sweet', 432, 4, 50, 24, 5, [('1 ladoo', 30)]),
    (9000509, 'Gajar ka halwa', 'sweet', 232, 4.5, 30, 10.4, 2, [('1 katori', 100)]),
    (9000510, 'Sooji halwa / sheera', 'sweet', 320, 4, 45, 13.8, 1, [('1 katori', 100)]),
    (9000511, 'Moong dal halwa', 'sweet', 420, 7, 45, 23.6, 2, [('1 katori', 100)]),
    (9000512, 'Kheer, rice', 'sweet', 140, 4, 20, 4.9, 0.3, [KATORI]),
    (9000513, 'Seviyan kheer / payasam', 'sweet', 155, 4.5, 22, 5.4, 0.5, [KATORI]),
    (9000514, 'Barfi, milk', 'sweet', 404, 9, 52, 17.8, 0, [('1 piece', 25)]),
    (9000515, 'Peda', 'sweet', 421, 9, 58, 17, 0, [('1 piece', 25)]),
    (9000516, 'Sandesh', 'sweet', 298, 9, 40, 11.3, 0, [('1 piece', 30)]),
    (9000517, 'Mysore pak', 'sweet', 560, 6, 45, 39.5, 2, [('1 piece', 25)]),
    (9000518, 'Soan papdi', 'sweet', 516, 6, 60, 28, 1, [('1 piece', 25)]),
    (9000519, 'Kulfi', 'sweet', 220, 5, 24, 11.6, 0, [('1 kulfi', 70)]),
    (9000520, 'Shrikhand', 'sweet', 270, 6, 40, 9.5, 0, [('1 katori', 100)]),
    (9000521, 'Malpua', 'sweet', 392, 5, 48, 20, 1, [('1 piece', 50)]),
    (9000522, 'Modak, steamed', 'sweet', 250, 3, 40, 8.7, 2.5, [('1 modak', 40)]),
    (9000523, 'Rabri', 'sweet', 261, 7, 26, 14.3, 0, [('1 katori', 100)]),
    (9000524, 'Phirni', 'sweet', 150, 4, 22, 5.1, 0.3, [('1 katori', 100)]),
    (9000525, 'Balushahi', 'sweet', 450, 4.5, 55, 23.5, 1, [('1 piece', 40)]),
    (9000526, 'Jaggery / gur', 'sweet', 383, 0.4, 95, 0.1, 0, [TSP, ('1 piece', 10)]),
    # Drinks
    (9000601, 'Chai, masala, with milk and sugar', 'drink', 59, 1.8, 8.5, 2, 0, [CUP]),
    (9000602, 'Chai with milk, no sugar', 'drink', 35, 1.7, 3, 1.8, 0, [CUP]),
    (9000603, 'Filter coffee, with milk and sugar', 'drink', 65, 2, 9, 2.3, 0, [CUP]),
    (9000604, 'Lassi, sweet', 'drink', 100, 3, 15, 3.1, 0, [GLASS]),
    (9000605, 'Chaas / buttermilk, salted', 'drink', 25, 1.3, 2, 1.3, 0, [GLASS]),
    (9000606, 'Mango lassi', 'drink', 110, 2.8, 18, 3, 0.4, [GLASS]),
    (9000607, 'Badam milk', 'drink', 121, 4, 15, 5, 0.5, [GLASS]),
    (9000608, 'Haldi doodh (turmeric milk), sweetened', 'drink', 75, 3.2, 8, 3.4, 0, [('1 glass', 200)]),
    (9000609, 'Nimbu pani, sweetened', 'drink', 30, 0, 7.5, 0, 0, [GLASS]),
    (9000610, 'Sugarcane juice', 'drink', 61, 0.2, 15, 0, 0, [GLASS]),
    (9000611, 'Jaljeera', 'drink', 15, 0, 3.7, 0, 0, [GLASS]),
    (9000612, 'Aam panna', 'drink', 50, 0, 12.5, 0, 0.3, [GLASS]),
    (9000613, 'Thandai', 'drink', 140, 4, 17, 6.2, 0.5, [('1 glass', 200)]),
    (9000614, 'Rose syrup milk (like Rooh Afza)', 'drink', 91, 3, 13, 3, 0, [GLASS]),
    (9000615, 'Mango drink (like Frooti or Maaza)', 'drink', 66, 0, 16.5, 0, 0, [('1 tetra pack (200 ml)', 200), ('1 bottle (250 ml)', 250)]),
    (9000616, 'Malted drink with milk (like Bournvita or Horlicks)', 'drink', 85, 3.5, 11, 3, 0, [('1 glass', 200)]),
    # Packaged & instant
    (9000701, 'Instant noodles, masala (like Maggi), dry', 'pack', 439, 8.5, 60, 18.3, 2.5, [('1 pack', 70), ('1 double pack', 140)]),
    (9000702, 'Instant noodles, masala (like Maggi), cooked', 'pack', 123, 2.4, 16.8, 5.1, 0.7, [('1 bowl (1 pack)', 250)]),
    (9000703, 'Instant noodles, whole wheat atta (like Maggi Atta), dry', 'pack', 400, 10, 60, 13.3, 7, [('1 pack', 75)]),
    (9000704, 'Cup noodles, masala, dry', 'pack', 446, 9, 60, 19, 2.5, [('1 cup', 70)]),
    (9000705, 'Instant pasta, masala, dry', 'pack', 388, 9, 70, 8, 3, [('1 pack', 65)]),
    (9000706, 'Potato chips, masala (like Lay\'s Magic Masala)', 'pack', 540, 7, 53, 33.3, 4, [('1 small pack', 26), ('1 large pack', 52)]),
    (9000707, 'Corn puffs, masala (like Kurkure)', 'pack', 558, 6, 56, 34.5, 2, [('1 small pack', 30), ('1 large pack', 90)]),
    (9000708, 'Glucose biscuits (like Parle-G)', 'pack', 457, 6.7, 77.6, 13.4, 1.5, [('1 biscuit', 6.3), ('1 small pack', 56)]),
    (9000709, 'Marie biscuits', 'pack', 440, 8, 76, 11.6, 2, [('1 biscuit', 6)]),
    (9000710, 'Cream biscuits (like Bourbon)', 'pack', 484, 6, 70, 20, 2, [('1 biscuit', 13)]),
    (9000711, 'Rusk / toast', 'pack', 412, 11, 74, 8, 3, [('1 rusk', 12)]),
    (9000712, 'Khakhra', 'pack', 398, 12, 65, 10, 9, [('1 khakhra', 20)]),
    # Staples & dairy
    (9000801, 'Ghee', 'basic', 898, 0, 0, 99.8, 0, [TSP, ('1 tbsp', 14)]),
    (9000802, 'Paneer, full fat', 'basic', 265, 18.3, 1.2, 20.8, 0, [('1 cube', 20), ('100 g', 100)]),
    (9000803, 'Paneer, low fat', 'basic', 180, 22, 4, 8.5, 0, [('1 cube', 20), ('100 g', 100)]),
    (9000804, 'Dahi / curd, whole milk', 'basic', 60, 3.1, 3, 4, 0, [KATORI]),
    (9000805, 'Milk, toned (3% fat)', 'basic', 58, 3.1, 4.7, 3, 0, [GLASS, ('1 cup', 200)]),
    (9000806, 'Milk, double toned (1.5% fat)', 'basic', 45, 3.1, 4.7, 1.5, 0, [GLASS, ('1 cup', 200)]),
    (9000807, 'Milk, full cream / buffalo', 'basic', 107, 4.3, 5.1, 7.7, 0, [GLASS, ('1 cup', 200)]),
    (9000808, 'Khoa / mawa', 'basic', 419, 15, 20, 31, 0, [TBSP]),
    (9000809, 'Atta (whole wheat flour)', 'basic', 339, 12, 69, 1.7, 11, [('1 cup', 120)]),
    (9000810, 'Besan (gram flour)', 'basic', 380, 22, 58, 6.7, 11, [('1 cup', 90)]),
    (9000811, 'Sooji / rava (semolina)', 'basic', 348, 10.4, 74.8, 0.8, 3.9, [('1 cup', 170)]),
    (9000812, 'Poha, raw (flattened rice)', 'basic', 345, 6.6, 77, 1.2, 1.5, [('1 cup', 60)]),
    (9000813, 'Sabudana, raw (sago)', 'basic', 350, 0.2, 87, 0.2, 0.5, [('1 cup', 150)]),
    (9000814, 'Toor dal, raw', 'basic', 335, 22, 57.6, 1.7, 9, [('1 katori (raw)', 50)]),
    (9000815, 'Moong dal, raw', 'basic', 349, 24.5, 59.9, 1.2, 8, [('1 katori (raw)', 50)]),
    (9000816, 'Masoor dal, raw', 'basic', 342, 25, 59, 0.7, 7, [('1 katori (raw)', 50)]),
    (9000817, 'Chana dal, raw', 'basic', 372, 20.8, 60, 5.6, 15, [('1 katori (raw)', 50)]),
    (9000818, 'Urad dal, raw', 'basic', 347, 24, 59.6, 1.4, 11, [('1 katori (raw)', 50)]),
    (9000819, 'Kala chana, raw', 'basic', 360, 17, 61, 5.3, 18, [('1 katori (raw)', 50)]),
    (9000820, 'Basmati rice, raw', 'basic', 347, 7.5, 78, 0.6, 1, [('1 cup', 185)]),
    (9000821, 'Ragi flour (finger millet)', 'basic', 329, 7.3, 72, 1.3, 11, [('1 cup', 120)]),
    (9000822, 'Jowar flour (sorghum)', 'basic', 349, 10.4, 72.6, 1.9, 9.7, [('1 cup', 120)]),
    (9000823, 'Bajra flour (pearl millet)', 'basic', 361, 11.6, 67.5, 5, 11.3, [('1 cup', 120)]),
    (9000824, 'Soya chunks, dry', 'basic', 345, 52, 33, 0.5, 13, [('1 katori (dry)', 30)]),
    # Added 2026-11-29 (second set)
    (9000035, 'Chicken fried rice (Indo-Chinese)', 'bread', 186, 8, 24, 6.4, 1, [('1 plate', 300)]),
    (9000036, 'Egg fried rice (Indo-Chinese)', 'bread', 180, 6.5, 25, 6, 1, [('1 plate', 300)]),
    (9000037, 'Rajma chawal', 'bread', 124, 4, 21, 2.7, 3, [('1 plate', 350)]),
    (9000038, 'Dal chawal', 'bread', 115, 4, 20, 2.1, 2, [('1 plate', 350)]),
    (9000039, 'Veg thali, typical North Indian', 'bread', 130, 4, 18, 4.7, 3, [('1 thali', 600)]),
    (9000141, 'Paneer tikka masala', 'curry', 200, 9.5, 7, 14.9, 1.5, [KATORI]),
    (9000142, 'Navratan korma', 'curry', 190, 4, 12, 14, 2, [KATORI]),
    (9000143, 'Lauki kofta curry', 'curry', 140, 3, 9, 10.2, 2, [KATORI]),
    (9000144, 'Tinda / turai sabzi', 'curry', 60, 1.2, 5, 3.9, 1.5, [KATORI]),
    (9000145, 'Karela sabzi (bitter gourd)', 'curry', 95, 2, 7, 6.6, 3, [KATORI]),
    (9000146, 'Mushroom masala', 'curry', 106, 3.5, 6, 7.6, 2, [KATORI]),
    (9000147, 'Moong sprouts sabzi', 'curry', 105, 6.5, 12, 3.5, 4, [KATORI]),
    (9000218, 'Chicken lollipop', 'meat', 270, 18, 10, 17.5, 0.5, [('1 piece', 40)]),
    (9000219, 'Mutton seekh kebab', 'meat', 251, 17, 3, 19, 0.5, [('1 kebab', 50)]),
    (9000220, 'Fish tikka / tandoori fish', 'meat', 149, 22, 3, 5.4, 0.3, [('1 piece', 50)]),
    (9000221, 'Chicken Chettinad', 'meat', 176, 14, 4, 11.5, 1, [KATORI]),
    (9000222, 'Fish curry, coconut (Goan / Kerala)', 'meat', 150, 12, 4, 9.6, 1, [KATORI]),
    (9000223, 'Chicken soup, Indian clear', 'meat', 40, 4, 2, 1.8, 0.2, [('1 bowl', 250)]),
    (9000326, 'Idiyappam', 'tiffin', 148, 2.8, 33, 0.6, 1, [('1 piece', 40)]),
    (9000327, 'Neer dosa', 'tiffin', 140, 2.4, 28, 2, 0.5, [('1 dosa', 50)]),
    (9000328, 'Set dosa', 'tiffin', 176, 4, 28, 5.3, 1, [('1 dosa', 70)]),
    (9000329, 'Paniyaram / kuzhi paniyaram', 'tiffin', 191, 4, 28, 7, 1, [('1 piece', 25)]),
    (9000330, 'Bread omelette', 'tiffin', 230, 10, 22, 11.3, 1.2, [('1 serving', 150)]),
    (9000331, 'Masala oats, cooked', 'tiffin', 90, 3, 13, 2.9, 2, [('1 bowl', 200)]),
    (9000332, 'Anda paratha (egg paratha)', 'tiffin', 280, 9.5, 30, 13.6, 3, [('1 paratha', 130)]),
    (9000333, 'Idli / dosa batter', 'tiffin', 123, 3.8, 26, 0.4, 1, [('1 ladle', 70)]),
    (9000449, 'Schezwan noodles, veg', 'snack', 184, 4, 27, 6.7, 1.5, [PLATE]),
    (9000450, 'Chicken noodles (Indo-Chinese)', 'snack', 180, 8, 23, 6.2, 1, [PLATE]),
    (9000451, 'Aloo tikki burger (like McAloo Tikki)', 'snack', 250, 5.5, 34, 10.2, 2.5, [('1 burger', 145)]),
    (9000452, 'Veg pizza, Indian chain style', 'snack', 254, 10, 32, 9.6, 2, [('1 slice (medium)', 80)]),
    (9000453, 'Paneer tikka pizza', 'snack', 265, 11.5, 30, 11, 2, [('1 slice (medium)', 85)]),
    (9000454, 'Masala peanuts, coated', 'snack', 522, 18, 35, 34.5, 5, [HANDFUL]),
    (9000455, 'Chana jor garam', 'snack', 360, 20, 55, 6.7, 12, [HANDFUL]),
    (9000456, 'Masala corn cup (sweet corn)', 'snack', 123, 3.4, 20, 3.3, 2.5, [('1 cup', 150)]),
    (9000457, 'Paneer tikka', 'snack', 260, 15, 5, 20, 1, [('1 piece', 30), ('1 plate (6 pieces)', 180)]),
    (9000458, 'Hara bhara kebab', 'snack', 199, 5, 20, 11, 4, [('1 piece', 40)]),
    (9000459, 'Egg puff (bakery)', 'snack', 320, 8, 28, 19.5, 1.5, [('1 puff', 100)]),
    (9000460, 'Veg puff (bakery)', 'snack', 302, 5, 30, 18, 2, [('1 puff', 90)]),
    (9000527, 'Imarti', 'sweet', 407, 3, 65, 15, 1, [('1 piece', 35)]),
    (9000528, 'Kalakand', 'sweet', 380, 11, 40, 19.5, 0, [('1 piece', 30)]),
    (9000529, 'Chhena poda', 'sweet', 300, 9, 38, 12.5, 0, [('1 piece', 60)]),
    (9000530, 'Mishti doi', 'sweet', 140, 4, 22, 4, 0, [('1 cup', 100)]),
    (9000531, 'Pinni', 'sweet', 480, 8, 50, 27.5, 3, [('1 piece', 40)]),
    (9000532, 'Til ladoo (sesame)', 'sweet', 474, 10, 50, 26, 6, [('1 ladoo', 25)]),
    (9000533, 'Puran poli', 'sweet', 291, 7, 50, 7, 4, [('1 poli', 80)]),
    (9000617, 'Cold coffee', 'drink', 91, 3, 13, 3, 0, [GLASS]),
    (9000618, 'Masala soda / shikanji', 'drink', 30, 0, 7.5, 0, 0, [GLASS]),
    (9000619, 'Kadha (herbal, with honey)', 'drink', 20, 0, 5, 0, 0, [CUP]),
    (9000620, 'Sattu drink, salted', 'drink', 60, 3.4, 9, 1.1, 2, [GLASS]),
    (9000621, 'Kokum sharbat', 'drink', 45, 0, 11.2, 0, 0, [('1 glass', 200)]),
    (9000622, 'Flavoured milk (like Amul Kool)', 'drink', 86, 3, 13, 2.4, 0, [('1 bottle', 200)]),
    (9000713, 'Choco chip cookies (like Hide & Seek)', 'pack', 490, 6, 66, 22.5, 2, [('1 cookie', 8)]),
    (9000714, 'Masala oats, dry (like Saffola)', 'pack', 381, 11, 63, 9.4, 8, [('1 pack', 40)]),
    (9000715, 'Chyawanprash', 'pack', 300, 0.6, 72, 1, 1, [('1 tsp', 10)]),
    (9000825, 'Mustard oil', 'basic', 884, 0, 0, 100, 0, [TSP, ('1 tbsp', 14)]),
    (9000826, 'Hung curd', 'basic', 100, 7, 4, 6.2, 0, [('1 katori', 100)]),
    (9000827, 'Moong, whole green, raw', 'basic', 334, 24, 56.7, 1.3, 16, [('1 katori (raw)', 50)]),
    (9000828, 'Sattu (roasted gram flour)', 'basic', 400, 22, 65, 5.5, 10, [('1 tbsp', 10), ('1 cup', 100)]),
    (9000829, 'Dalia, raw (broken wheat)', 'basic', 342, 12, 70, 1.5, 12, [('1 katori (raw)', 50)]),
]



def check() -> None:
    ids = [r[0] for r in ROWS]
    assert len(ids) == len(set(ids)), 'duplicate id'
    assert all(i > FIRST_ID for i in ids)
    for (i, name, cat, kcal, p, c, f, fib, portions) in ROWS:
        assert cat in CATEGORIES, name
        assert ',' not in name.split(',')[0] and name.count('(') == name.count(')'), name
        est = 4 * p + 4 * c + 9 * f
        # Energy should match the macros (Atwater) within 12 %.
        assert abs(est - kcal) <= 0.12 * kcal + 3, f'{name}: {kcal} vs {est:.0f}'
        assert portions and all(g > 0 for _, g in portions), name


def main() -> None:
    check()
    data = json.loads(FOODS.read_text(encoding='utf-8'))
    ours = set(CATEGORIES.values())
    old_cats = data['categories']
    keep = [f for f in data['foods'] if f[0] < FIRST_ID]
    cats = [c for c in old_cats if c not in ours]
    remap = {old_cats.index(c): cats.index(c) for c in cats}
    for f in keep:
        f[2] = remap[f[2]]
    for c in CATEGORIES.values():
        cats.append(c)
    for (i, name, cat, kcal, p, c, f, fib, portions) in ROWS:
        keep.append([i, name, cats.index(CATEGORIES[cat]), kcal, p, c, f, fib, [[l, g] for l, g in portions]])
    keep.sort(key=lambda r: r[1].lower())
    source = data['source'].split(' + ')[0]
    data['source'] = (
        source + ' + Indian foods: approximate typical values per 100 g (Indian Food Composition Tables, '
        'NIN 2017, for ingredients; home recipes, street food and common packs). Labels are more exact.'
    )
    data['categories'] = cats
    data['foods'] = keep
    FOODS.write_text(json.dumps(data, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print(f'{len(ROWS)} Indian foods; {len(keep)} in total')


if __name__ == '__main__':
    main()
