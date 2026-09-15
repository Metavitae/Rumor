enum BusinessBadge { green, yellow, red, notEnoughData }

class Business {
  const Business({
    required this.id,
    required this.name,
    this.address,
    required this.lat,
    required this.lng,
    required this.totalGood,
    required this.totalBad,
    required this.isSponsored,
  });

  factory Business.fromMap(Map<String, dynamic> map) {
    return Business(
      id: map['id'] as String,
      name: map['name'] as String,
      address: map['address'] as String?,
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      totalGood: (map['total_good'] as num?)?.toInt() ?? 0,
      totalBad: (map['total_bad'] as num?)?.toInt() ?? 0,
      isSponsored: map['is_sponsored'] as bool? ?? false,
    );
  }

  final String id;
  final String name;
  final String? address;
  final double lat;
  final double lng;
  final int totalGood;
  final int totalBad;
  final bool isSponsored;

  /// Badge formula from the schema doc — computed on the fly, never stored.
  /// <10 total votes -> not enough data. >60% good -> green. 40-60% -> yellow. <40% -> red.
  BusinessBadge get badge {
    final total = totalGood + totalBad;
    if (total < 10) return BusinessBadge.notEnoughData;
    final goodShare = totalGood / total;
    if (goodShare > 0.6) return BusinessBadge.green;
    if (goodShare >= 0.4) return BusinessBadge.yellow;
    return BusinessBadge.red;
  }
}
