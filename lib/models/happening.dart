enum HappeningKind { current, historical }

enum HappeningSeverity { green, yellow, red }

HappeningSeverity _severityFromString(String? value) {
  switch (value) {
    case 'green':
      return HappeningSeverity.green;
    case 'red':
      return HappeningSeverity.red;
    case 'yellow':
    default:
      return HappeningSeverity.yellow;
  }
}

/// A discrete, dated event at a business — separate from the slow-moving
/// aggregate mood badge. Current happenings get a severity banner + news
/// box; historical ones get a calm Polaroid card.
class Happening {
  const Happening({
    required this.id,
    required this.businessId,
    required this.kind,
    required this.severity,
    this.headline,
    required this.body,
    required this.eventDate,
    required this.lastActivityAt,
  });

  factory Happening.fromMap(Map<String, dynamic> map) {
    final eventDate = DateTime.parse(map['event_date'] as String);
    return Happening(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      kind: map['kind'] == 'historical'
          ? HappeningKind.historical
          : HappeningKind.current,
      severity: _severityFromString(map['severity'] as String?),
      headline: map['headline'] as String?,
      body: map['body'] as String,
      eventDate: eventDate,
      lastActivityAt: map['last_activity_at'] == null
          ? eventDate
          : DateTime.parse(map['last_activity_at'] as String),
    );
  }

  final String id;
  final String businessId;
  final HappeningKind kind;
  final HappeningSeverity severity;
  final String? headline;
  final String body;
  final DateTime eventDate;

  /// Reset by any genuinely new development on the same story.
  final DateTime lastActivityAt;

  /// A current happening stays pinned up front for a month with no new
  /// movement, then comes down (the story itself stays archived).
  static const liveWindow = Duration(days: 30);

  bool isLive(DateTime now) =>
      kind == HappeningKind.current &&
      now.difference(lastActivityAt) < liveWindow;
}
