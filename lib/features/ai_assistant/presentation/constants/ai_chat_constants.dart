abstract final class AiChatConstants {
  static const title = 'AI Yuridik yordamchi';
  static const subtitle = "O'zbekiston qonunchiligi bo'yicha yordamchi";
  static const inputPlaceholder = 'Huquqiy savolingizni yozing...';

  static const welcomeMessage = '''Assalomu alaykum!

Men Shaxsiy Advokat AI yordamchisiman.

Huquqiy muammoingizni qisqacha yozing.

Men vaziyatingizni tahlil qilaman va zarur bo'lsa sizni mos advokatga yo'naltiraman.''';

  static const quickActions = [
    AiQuickAction(label: 'Aliment', message: 'Aliment to\'lovi bo\'yicha muammom bor.'),
    AiQuickAction(
      label: 'Ajrashish',
      message: 'Turmush o\'rtog\'im bilan ajrashmoqchiman.',
    ),
    AiQuickAction(label: 'Qarz', message: 'Qarz undirish bo\'yicha yordam kerak.'),
    AiQuickAction(label: 'Meros', message: 'Meros bo\'yicha nizomim bor.'),
    AiQuickAction(
      label: 'Mehnat',
      message: 'Ish joyidagi huquqlarim buzilyapti.',
    ),
    AiQuickAction(
      label: 'Jinoyat',
      message: 'Jinoiy ish bo\'yicha maslahat kerak.',
    ),
    AiQuickAction(
      label: 'Yo\'l transport hodisasi',
      message: 'Yo\'l-transport hodisasi yuz berdi.',
    ),
    AiQuickAction(
      label: 'Biznes',
      message: 'Biznes va shartnoma masalasi bor.',
    ),
  ];
}

class AiQuickAction {
  const AiQuickAction({
    required this.label,
    required this.message,
  });

  final String label;
  final String message;
}
