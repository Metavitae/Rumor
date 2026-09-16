enum GossipMood { green, yellow, red }

GossipMood _moodFromString(String? value) {
  switch (value) {
    case 'green':
      return GossipMood.green;
    case 'red':
      return GossipMood.red;
    case 'yellow':
    default:
      return GossipMood.yellow;
  }
}

class GossipVariant {
  const GossipVariant({
    required this.id,
    required this.language,
    required this.flavor,
    required this.scriptText,
    this.ttsPitch,
    this.ttsRate,
  });

  factory GossipVariant.fromMap(Map<String, dynamic> map) {
    return GossipVariant(
      id: map['id'] as String,
      language: map['language'] as String,
      flavor: map['flavor'] as String,
      scriptText: map['script_text'] as String,
      ttsPitch: (map['tts_pitch'] as num?)?.toDouble(),
      ttsRate: (map['tts_rate'] as num?)?.toDouble(),
    );
  }

  final String id;
  final String language; // 'en' | 'es'
  final String flavor; // 'investigative' | 'dramatic' | 'roast' | 'geek'
  final String scriptText;
  final double? ttsPitch;
  final double? ttsRate;
}

class GossipItem {
  const GossipItem({
    required this.id,
    required this.businessId,
    required this.mood,
    this.headline,
    this.canonicalBody,
    required this.isSponsored,
    required this.variants,
  });

  factory GossipItem.fromMap(Map<String, dynamic> map) {
    final variantRows = ((map['gossip_variants'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    return GossipItem(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      mood: _moodFromString(map['mood'] as String?),
      headline: map['headline'] as String?,
      canonicalBody: map['canonical_body'] as String?,
      isSponsored: map['is_sponsored'] as bool? ?? false,
      variants: variantRows.map(GossipVariant.fromMap).toList(growable: false),
    );
  }

  final String id;
  final String businessId;
  final GossipMood mood;
  final String? headline;
  final String? canonicalBody;
  final bool isSponsored;
  final List<GossipVariant> variants;

  GossipVariant? variantFor({required String language, required String flavor}) {
    for (final variant in variants) {
      if (variant.language == language && variant.flavor == flavor) {
        return variant;
      }
    }
    return null;
  }
}
