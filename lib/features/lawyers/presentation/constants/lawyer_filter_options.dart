abstract final class LawyerFilterOptions {
  static const allRegions = 'Barcha viloyatlar';

  static const regions = [
    allRegions,
    'Toshkent shahri',
    'Toshkent viloyati',
    'Andijon',
    'Namangan',
    "Farg'ona",
    'Sirdaryo',
    'Jizzax',
    'Samarqand',
    'Buxoro',
    'Navoiy',
    'Qashqadaryo',
    'Surxondaryo',
    'Xorazm',
    "Qoraqalpog'iston",
  ];

  static const allSpecializations = 'Barchasi';

  static const specializations = [
    allSpecializations,
    'Oila',
    'Mehnat',
    'Fuqarolik',
    'Jinoyat',
    'Soliq',
    "Ma'muriy",
    'Korporativ',
  ];

  static const experienceSteps = [0, 5, 10, 15, 20];

  static const experienceChipLabels = [
    'Farqi yo\'q',
    '1+',
    '5+',
    '10+',
  ];

  static const priceMin = 0.0;
  static const priceMax = 10000000.0;

  static const priceQuickRanges = <({double min, double max, String label})>[
    (min: 0, max: 1000000, label: '0–1 mln'),
    (min: 1000000, max: 3000000, label: '1–3 mln'),
    (min: 3000000, max: 5000000, label: '3–5 mln'),
    (min: 5000000, max: priceMax, label: '5 mln+'),
  ];

  static const ratingOptions = <({String label, double? value})>[
    (label: 'Barchasi', value: null),
    (label: '4+', value: 4.0),
    (label: '4.5+', value: 4.5),
    (label: '5', value: 5.0),
  ];

  static const priceLabels = [
    '0',
    '2.5 mln',
    '5 mln',
    '10 mln+',
  ];

  static List<String> specializationKeywords(String label) {
    switch (label) {
      case 'Oila':
        return ['oila', 'oilaviy'];
      case 'Mehnat':
        return ['mehnat'];
      case 'Fuqarolik':
        return ['fuqarolik'];
      case 'Jinoyat':
        return ['jinoyat', 'jinoiy'];
      case 'Soliq':
        return ['soliq'];
      case "Ma'muriy":
        return ["ma'muriy", 'mamuriy'];
      case 'Korporativ':
        return ['korporativ', 'biznes'];
      default:
        return [label.toLowerCase()];
    }
  }
}
