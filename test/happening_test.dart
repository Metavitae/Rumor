import 'package:flutter_test/flutter_test.dart';

import 'package:rumor/models/happening.dart';
import 'package:rumor/widgets/happening_widgets.dart';

Happening _happening({
  HappeningKind kind = HappeningKind.current,
  required DateTime lastActivityAt,
}) {
  return Happening(
    id: 'h1',
    businessId: 'b1',
    kind: kind,
    severity: HappeningSeverity.red,
    body: 'Closed for inspection.',
    eventDate: DateTime(2026, 9, 1),
    lastActivityAt: lastActivityAt,
  );
}

void main() {
  final now = DateTime(2026, 9, 20);

  test('current happening is live within a month of last activity', () {
    final h = _happening(lastActivityAt: now.subtract(const Duration(days: 29)));
    expect(h.isLive(now), isTrue);
  });

  test('current happening comes down after a month with no movement', () {
    final h = _happening(lastActivityAt: now.subtract(const Duration(days: 31)));
    expect(h.isLive(now), isFalse);
  });

  test('new activity on the same story resets the clock', () {
    final h = _happening(lastActivityAt: now.subtract(const Duration(days: 2)));
    expect(h.isLive(now), isTrue);
  });

  test('historical happenings are never live', () {
    final h = _happening(
      kind: HappeningKind.historical,
      lastActivityAt: now,
    );
    expect(h.isLive(now), isFalse);
  });

  test('fromMap defaults last_activity_at to the event date', () {
    final h = Happening.fromMap({
      'id': 'h2',
      'business_id': 'b1',
      'kind': 'current',
      'severity': 'green',
      'body': 'Great write-up.',
      'event_date': '2026-09-10',
    });
    expect(h.lastActivityAt, DateTime(2026, 9, 10));
    expect(h.severity, HappeningSeverity.green);
  });

  test('handwritten date reads naturally in both languages', () {
    final date = DateTime(2019, 3, 7);
    expect(formatHandwrittenDate(date, 'en'), 'Mar 7, 2019');
    expect(formatHandwrittenDate(date, 'es'), '7 mar 2019');
  });
}
