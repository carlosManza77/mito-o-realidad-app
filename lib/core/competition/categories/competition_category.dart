class CompetitionCategory {
  final String id;
  final String name;
  final String emoji;
  final int color;

  const CompetitionCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
  });

  static const all = <CompetitionCategory>[
    CompetitionCategory(
      id: 'science',
      name: 'Ciencia',
      emoji: '🧪',
      color: 0xFF4CAF50,
    ),
    CompetitionCategory(
      id: 'history',
      name: 'Historia',
      emoji: '🏛️',
      color: 0xFF795548,
    ),
    CompetitionCategory(
      id: 'geography',
      name: 'Geografía',
      emoji: '🌍',
      color: 0xFF2196F3,
    ),
    CompetitionCategory(
      id: 'animals',
      name: 'Animales',
      emoji: '🦁',
      color: 0xFFFF9800,
    ),
    CompetitionCategory(
      id: 'sports',
      name: 'Deporte',
      emoji: '⚽',
      color: 0xFFE91E63,
    ),
    CompetitionCategory(
      id: 'health',
      name: 'Salud',
      emoji: '🩺',
      color: 0xFFF44336,
    ),
    CompetitionCategory(
      id: 'space',
      name: 'Espacio',
      emoji: '🚀',
      color: 0xFF673AB7,
    ),
    CompetitionCategory(
      id: 'movies',
      name: 'Cine',
      emoji: '🎬',
      color: 0xFF607D8B,
    ),
    CompetitionCategory(
      id: 'general',
      name: 'General',
      emoji: '🧠',
      color: 0xFF009688,
    ),
  ];

  static CompetitionCategory fromId(String id) {
    return all.firstWhere(
          (category) => category.id == id,
      orElse: () => all.last,
    );
  }

  static CompetitionCategory fromName(String name) {
    return all.firstWhere(
          (category) =>
      category.name.toLowerCase() == name.trim().toLowerCase(),
      orElse: () => all.last,
    );
  }
}