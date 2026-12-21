const Map<String, Map<String, String>> gameTypeMeta = {
  'spin_wheel': {'icon': '🎡', 'ar': 'عجلة الحظ', 'en': 'Spin the Wheel'},
  'mystery_box': {'icon': '📦', 'ar': 'ميستري بوكس', 'en': 'Mystery Box'},
  'scratch_card': {'icon': '🎫', 'ar': 'اخدش واكسب', 'en': 'Scratch & Win'},
  'trivia_quiz': {'icon': '❓', 'ar': 'اختبار معلومات', 'en': 'Trivia Quiz'},
  'daily_checkin': {'icon': '📅', 'ar': 'تحدي يومي', 'en': 'Daily Check-in'},
  'memory_match': {'icon': '🧠', 'ar': 'لعبة الذاكرة', 'en': 'Memory Match'},
  'coin_flip': {'icon': '🪙', 'ar': 'رمي العملة', 'en': 'Coin Flip'},
  'gift_drop': {'icon': '🎁', 'ar': 'صيد الهدايا', 'en': 'Gift Drop'},
};

String gameTypeLabel(String type, bool isAr) =>
    (gameTypeMeta[type] ?? {'ar': type, 'en': type})[isAr ? 'ar' : 'en'] ??
    type;

String gameTypeIcon(String type) =>
    (gameTypeMeta[type] ?? {'icon': '🎮'})['icon'] ?? '🎮';
