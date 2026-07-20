const legalRequestContactMethods = [
  'Telefon',
  'Chat',
  'Video qo\'ng\'iroq',
  'Ofisda uchrashuv',
];

const legalRequestCategories = [
  'Oila huquqi',
  'Mehnat huquqi',
  'Fuqarolik huquqi',
  'Jinoyat huquqi',
  'Ma\'muriy huquq',
  'Soliq huquqi',
  'Biznes huquqi',
  'Yer huquqi',
  'Meros huquqi',
  'Intellektual mulk',
  'Iqtisodiy sud',
  'Boshqa',
];

abstract final class LegalRequestConstants {
  static const formTitle = 'Yuridik ish e\'lon qilish';
  static const directFormTitle = 'Shaxsiy murojaat yuborish';
  static const allowedExtensions = ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'];
  static const successMessage = 'So\'rovingiz muvaffaqiyatli yuborildi';
  static const directSuccessMessage =
      'Murojaatingiz advokatga muvaffaqiyatli yuborildi';
}
