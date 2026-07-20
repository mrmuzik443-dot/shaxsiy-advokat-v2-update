abstract final class LawyerStatus {
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
}

abstract final class LawyerMessages {
  static const noApprovedLawyers =
      'Hozircha tasdiqlangan advokatlar mavjud emas.';

  static const noApprovedLawyersSubtitle =
      'Birinchi tasdiqlangan advokat paydo bo‘lishi bilan ular shu yerda ko‘rinadi.';

  static const noMatchingLawyers = 'Hozircha mos advokat topilmadi.';

  static const noMatchingLawyersSubtitle =
      'Filtrlarni o\'zgartiring yoki keyinroq qayta urinib ko\'ring.';
}
