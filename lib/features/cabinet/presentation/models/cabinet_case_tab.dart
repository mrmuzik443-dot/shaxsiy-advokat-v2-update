enum CabinetCaseTab {
  active,
  completed,
  cancelled,
}

extension CabinetCaseTabX on CabinetCaseTab {
  String get label {
    switch (this) {
      case CabinetCaseTab.active:
        return 'Faol';
      case CabinetCaseTab.completed:
        return 'Yakunlangan';
      case CabinetCaseTab.cancelled:
        return 'Bekor qilingan';
    }
  }
}
