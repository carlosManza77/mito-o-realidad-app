class AppAvatar {
  final String id;
  final String emoji;
  final String name;

  const AppAvatar({
    required this.id,
    required this.emoji,
    required this.name,
  });

  static const owl = AppAvatar(
    id: 'owl',
    emoji: '🦉',
    name: 'Nova',
  );

  static const fox = AppAvatar(
    id: 'fox',
    emoji: '🦊',
    name: 'Mythos',
  );

  static const panda = AppAvatar(
    id: 'panda',
    emoji: '🐼',
    name: 'Panda',
  );

  static const wolf = AppAvatar(
    id: 'wolf',
    emoji: '🐺',
    name: 'Lobo',
  );

  static const lion = AppAvatar(
    id: 'lion',
    emoji: '🦁',
    name: 'León',
  );

  static const all = [
    owl,
    fox,
    panda,
    wolf,
    lion,
  ];

  static AppAvatar fromId(String id) {
    try {
      return all.firstWhere(
            (avatar) => avatar.id == id,
      );
    } catch (_) {
      return owl;
    }
  }
}