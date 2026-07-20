class WizardServiceConfig {
  WizardServiceConfig({
    required this.id,
    required this.emoji,
    required this.title,
    this.enabled = false,
    this.firstConsultationFree = false,
    this.freeMinutes = '15',
    this.price = '',
    this.billing = 'Soatiga',
    this.billingOptions = const [
      'Soatiga',
      'Uchrashuv uchun',
      'Ish bo\'yicha',
    ],
  });

  final String id;
  final String emoji;
  final String title;
  bool enabled;
  bool firstConsultationFree;
  String freeMinutes;
  String price;
  String billing;
  List<String> billingOptions;
}

List<WizardServiceConfig> createDefaultServiceConfigs() {
  return [
    WizardServiceConfig(
      id: 'video',
      emoji: '📹',
      title: 'Video maslahat',
      freeMinutes: '15',
      price: '200000',
    ),
    WizardServiceConfig(
      id: 'phone',
      emoji: '☎',
      title: 'Telefon orqali maslahat',
      freeMinutes: '10',
      price: '150000',
      billing: 'Uchrashuv uchun',
    ),
    WizardServiceConfig(
      id: 'chat',
      emoji: '💬',
      title: 'Online chat',
      freeMinutes: '20',
      price: '100000',
      billing: 'Uchrashuv uchun',
    ),
    WizardServiceConfig(
      id: 'offline',
      emoji: '🏢',
      title: 'Offline maslahat',
      freeMinutes: '30',
      price: '300000',
      billing: 'Uchrashuv uchun',
    ),
    WizardServiceConfig(
      id: 'document',
      emoji: '📄',
      title: 'Hujjat tayyorlash',
      price: '500000',
      billing: 'Ish bo\'yicha',
      billingOptions: const ['Ish bo\'yicha', 'Uchrashuv uchun'],
    ),
    WizardServiceConfig(
      id: 'court',
      emoji: '⚖',
      title: 'Sud vakilligi',
      price: '2000000',
      billing: 'Ish bo\'yicha',
      billingOptions: const ['Ish bo\'yicha', 'Soatiga'],
    ),
  ];
}

class WizardDaySchedule {
  WizardDaySchedule({
    required this.label,
    this.enabled = false,
    this.start = '09:00',
    this.end = '18:00',
  });

  final String label;
  bool enabled;
  String start;
  String end;
}

List<WizardDaySchedule> createDefaultWeekSchedule() {
  return [
    WizardDaySchedule(label: 'Dushanba'),
    WizardDaySchedule(label: 'Seshanba'),
    WizardDaySchedule(label: 'Chorshanba'),
    WizardDaySchedule(label: 'Payshanba'),
    WizardDaySchedule(label: 'Juma'),
    WizardDaySchedule(
      label: 'Shanba',
      enabled: false,
      start: '10:00',
      end: '14:00',
    ),
    WizardDaySchedule(label: 'Yakshanba', enabled: false),
  ];
}

class WizardDocumentUpload {
  WizardDocumentUpload({
    required this.id,
    required this.title,
    this.fileName,
    this.isUploaded = false,
  });

  final String id;
  final String title;
  String? fileName;
  bool isUploaded;
}
