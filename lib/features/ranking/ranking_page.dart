import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_screen.dart';

class RankingPage extends StatelessWidget {
  const RankingPage({super.key});

  Future<List<RankingUser>> _loadRanking() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .orderBy('points', descending: true)
        .limit(20)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return RankingUser(
        username: data['username'] ?? 'Usuario',
        avatar: data['avatar'] ?? 'owl',
        points: data['points'] ?? 0,
        league: data['league'] ?? 'Bronce',
      );
    }).toList();
  }

  String _avatarEmoji(String avatar) {
    switch (avatar) {
      case 'fox':
        return '🦊';
      case 'lion':
        return '🦁';
      case 'panda':
        return '🐼';
      case 'wolf':
        return '🐺';
      case 'owl':
      default:
        return '🦉';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Ranking',
      child: FutureBuilder<List<RankingUser>>(
        future: _loadRanking(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          if (snapshot.hasError) {
            return const _RankingMessage(
              icon: '⚠️',
              title: 'No se pudo cargar el ranking',
              message: 'Inténtalo de nuevo más tarde.',
            );
          }

          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            return const _RankingMessage(
              icon: '🏅',
              title: 'Ranking vacío',
              message: 'Cuando haya jugadores con puntos aparecerán aquí.',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Clasificación global',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Los jugadores con más puntos aparecen arriba.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 24),
              ...users.asMap().entries.map(
                    (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RankingCard(
                    position: entry.key + 1,
                    user: entry.value,
                    avatarEmoji: _avatarEmoji(entry.value.avatar),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class RankingUser {
  final String username;
  final String avatar;
  final int points;
  final String league;

  const RankingUser({
    required this.username,
    required this.avatar,
    required this.points,
    required this.league,
  });
}

class _RankingCard extends StatelessWidget {
  final int position;
  final RankingUser user;
  final String avatarEmoji;

  const _RankingCard({
    required this.position,
    required this.user,
    required this.avatarEmoji,
  });

  String get _medal {
    if (position == 1) return '🥇';
    if (position == 2) return '🥈';
    if (position == 3) return '🥉';
    return '#$position';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
        border: position <= 3
            ? Border.all(
          color: AppColors.primary.withAlpha(90),
        )
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              _medal,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            avatarEmoji,
            style: const TextStyle(fontSize: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.username,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.league,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${user.points} pts',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _RankingMessage extends StatelessWidget {
  final String icon;
  final String title;
  final String message;

  const _RankingMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          Text(
            icon,
            style: const TextStyle(fontSize: 76),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}