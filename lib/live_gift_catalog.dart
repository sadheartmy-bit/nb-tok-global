class NbLiveGiftItem {
  const NbLiveGiftItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.priceUsd,
    required this.diamonds,
  });

  final String id;
  final String name;
  final String emoji;
  final double priceUsd;
  final int diamonds;

  String get formattedPrice => '\$${priceUsd.toStringAsFixed(2)}';
}

class NbLiveGiftCatalog {
  const NbLiveGiftCatalog._();

  static const List<NbLiveGiftItem> items = [
    NbLiveGiftItem(
      id: 'rose',
      name: 'Rose',
      emoji: '🌹',
      priceUsd: 0.50,
      diamonds: 50,
    ),
    NbLiveGiftItem(
      id: 'heart_spark',
      name: 'Heart Spark',
      emoji: '💖',
      priceUsd: 1.00,
      diamonds: 100,
    ),
    NbLiveGiftItem(
      id: 'tea_cup',
      name: 'Chiya Cup',
      emoji: '☕',
      priceUsd: 2.00,
      diamonds: 200,
    ),
    NbLiveGiftItem(
      id: 'applause',
      name: 'Applause',
      emoji: '👏',
      priceUsd: 3.00,
      diamonds: 300,
    ),
    NbLiveGiftItem(
      id: 'music_note',
      name: 'Music Beat',
      emoji: '🎵',
      priceUsd: 5.00,
      diamonds: 500,
    ),
    NbLiveGiftItem(
      id: 'fire_flame',
      name: 'Fire Flame',
      emoji: '🔥',
      priceUsd: 8.00,
      diamonds: 800,
    ),
    NbLiveGiftItem(
      id: 'star_burst',
      name: 'Star Burst',
      emoji: '🌟',
      priceUsd: 10.00,
      diamonds: 1000,
    ),
    NbLiveGiftItem(
      id: 'rainbow',
      name: 'Rainbow',
      emoji: '🌈',
      priceUsd: 15.00,
      diamonds: 1500,
    ),
    NbLiveGiftItem(
      id: 'party_popper',
      name: 'Party Popper',
      emoji: '🎉',
      priceUsd: 20.00,
      diamonds: 2000,
    ),
    NbLiveGiftItem(
      id: 'diamond_ring',
      name: 'Diamond Ring',
      emoji: '💍',
      priceUsd: 25.00,
      diamonds: 2500,
    ),
    NbLiveGiftItem(
      id: 'royal_crown',
      name: 'Royal Crown',
      emoji: '👑',
      priceUsd: 35.00,
      diamonds: 3500,
    ),
    NbLiveGiftItem(
      id: 'sports_car',
      name: 'Sports Car',
      emoji: '🏎️',
      priceUsd: 50.00,
      diamonds: 5000,
    ),
    NbLiveGiftItem(
      id: 'luxury_yacht',
      name: 'Luxury Yacht',
      emoji: '🛥️',
      priceUsd: 75.00,
      diamonds: 7500,
    ),
    NbLiveGiftItem(
      id: 'private_jet',
      name: 'Private Jet',
      emoji: '✈️',
      priceUsd: 100.00,
      diamonds: 10000,
    ),
    NbLiveGiftItem(
      id: 'golden_castle',
      name: 'Golden Castle',
      emoji: '🏰',
      priceUsd: 125.00,
      diamonds: 12500,
    ),
    NbLiveGiftItem(
      id: 'falcon_gold',
      name: 'Golden Falcon',
      emoji: '🦅',
      priceUsd: 150.00,
      diamonds: 15000,
    ),
    NbLiveGiftItem(
      id: 'galaxy_dragon',
      name: 'Galaxy Dragon',
      emoji: '🐉',
      priceUsd: 175.00,
      diamonds: 17500,
    ),
    NbLiveGiftItem(
      id: 'universe_lion',
      name: 'Universe Lion',
      emoji: '🦁',
      priceUsd: 200.00,
      diamonds: 20000,
    ),
  ];

  static NbLiveGiftItem? findById(String id) {
    for (final gift in items) {
      if (gift.id == id) return gift;
    }
    return null;
  }
}
