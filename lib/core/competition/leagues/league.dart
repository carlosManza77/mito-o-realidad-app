class League {
  final String id;
  final String name;
  final String emoji;
  final int minPercentile;
  final int maxPercentile;
  final int promotionPlaces;
  final int relegationPlaces;

  const League({
    required this.id,
    required this.name,
    required this.emoji,
    required this.minPercentile,
    required this.maxPercentile,
    required this.promotionPlaces,
    required this.relegationPlaces,
  });
}