import 'league.dart';

class LeagueService {
  const LeagueService();

  static const leagues = [
    League(
      id: 'bronze',
      name: 'Bronce',
      emoji: '🥉',
      minPercentile: 0,
      maxPercentile: 20,
      promotionPlaces: 10,
      relegationPlaces: 0,
    ),
    League(
      id: 'silver',
      name: 'Plata',
      emoji: '🥈',
      minPercentile: 20,
      maxPercentile: 40,
      promotionPlaces: 10,
      relegationPlaces: 10,
    ),
    League(
      id: 'gold',
      name: 'Oro',
      emoji: '🥇',
      minPercentile: 40,
      maxPercentile: 60,
      promotionPlaces: 10,
      relegationPlaces: 10,
    ),
    League(
      id: 'diamond',
      name: 'Diamante',
      emoji: '💎',
      minPercentile: 60,
      maxPercentile: 80,
      promotionPlaces: 10,
      relegationPlaces: 10,
    ),
    League(
      id: 'legend',
      name: 'Leyenda',
      emoji: '👑',
      minPercentile: 80,
      maxPercentile: 100,
      promotionPlaces: 0,
      relegationPlaces: 10,
    ),
  ];

  League leagueForPercentile(int percentile) {
    return leagues.firstWhere(
          (league) =>
      percentile >= league.minPercentile &&
          percentile <= league.maxPercentile,
      orElse: () => leagues.first,
    );
  }
}