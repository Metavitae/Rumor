enum ConfidanteMood { green, yellow, red }

ConfidanteMood _moodFromString(String? value) {
  switch (value) {
    case 'green':
      return ConfidanteMood.green;
    case 'red':
      return ConfidanteMood.red;
    case 'yellow':
    default:
      return ConfidanteMood.yellow;
  }
}

class ConfidanteTip {
  const ConfidanteTip({
    required this.id,
    required this.businessId,
    required this.confidanteName,
    this.confidanteRole,
    required this.veroRetelling,
    required this.mood,
  });

  factory ConfidanteTip.fromMap(Map<String, dynamic> map) {
    return ConfidanteTip(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      confidanteName: map['confidante_name'] as String,
      confidanteRole: map['confidante_role'] as String?,
      veroRetelling: map['vero_retelling'] as String,
      mood: _moodFromString(map['mood'] as String?),
    );
  }

  final String id;
  final String businessId;
  final String confidanteName;
  final String? confidanteRole;
  final String veroRetelling;
  final ConfidanteMood mood;
}

enum ReactionKind { agree, dispute }

class ConfidanteReaction {
  const ConfidanteReaction({
    required this.id,
    required this.confidanteTipId,
    required this.userId,
    required this.reaction,
  });

  factory ConfidanteReaction.fromMap(Map<String, dynamic> map) {
    return ConfidanteReaction(
      id: map['id'] as String,
      confidanteTipId: map['confidante_tip_id'] as String,
      userId: map['user_id'] as String,
      reaction: map['reaction'] == 'agree'
          ? ReactionKind.agree
          : ReactionKind.dispute,
    );
  }

  final String id;
  final String confidanteTipId;
  final String userId;
  final ReactionKind reaction;
}

enum ReactionMeterMood { notEnoughData, green, yellow, red }

/// Reaction meter formula from the schema doc — same shape as the
/// business badge: <10 total reactions -> not enough data, >60% agree ->
/// green, 40-60% -> yellow, <40% -> red.
ReactionMeterMood computeReactionMeter(int agreeCount, int disputeCount) {
  final total = agreeCount + disputeCount;
  if (total < 10) return ReactionMeterMood.notEnoughData;
  final agreeShare = agreeCount / total;
  if (agreeShare > 0.6) return ReactionMeterMood.green;
  if (agreeShare >= 0.4) return ReactionMeterMood.yellow;
  return ReactionMeterMood.red;
}
