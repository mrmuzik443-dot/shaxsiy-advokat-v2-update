enum LawyersSortOption {
  recommended('Tavsiya etilgan'),
  ratingDesc('Reyting bo\'yicha'),
  priceAsc('Narx: arzon'),
  priceDesc('Narx: qimmat'),
  experienceDesc('Tajriba');

  const LawyersSortOption(this.label);

  final String label;
}
