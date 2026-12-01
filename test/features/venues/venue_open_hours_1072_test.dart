// KAN-1072: one open-hours rule for the venue card and detail, on the venue's
// clock (Asia/Dubai, UTC+4), with 23:59 as end of day and overnight ranges.
import 'package:dabbler/data/models/games/venue.dart';
import 'package:dabbler/features/venues/domain/venue_open_hours.dart';
import 'package:flutter_test/flutter_test.dart';

Venue _ballers({List<VenueHoursRow> rows = const []}) => Venue(
  id: 'ballers',
  name: 'Ballers',
  description: '',
  addressLine1: '',
  city: 'Dubai',
  state: '',
  country: 'AE',
  postalCode: '',
  latitude: 0,
  longitude: 0,
  openingTime: '06:00:00',
  closingTime: '23:59:00',
  timeZone: 'Asia/Dubai',
  openingHours: rows,
  rating: 0,
  totalRatings: 0,
  pricePerHour: 0,
  currency: 'AED',
  supportedSports: const [],
  amenities: const [],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  group('detail Venue.isOpenAt uses the venue clock', () {
    test('02:30 UTC is 06:30 in Dubai: open (device clock said closed)', () {
      // 2026-12-01 is a Tuesday.
      expect(_ballers().isOpenAt(DateTime.utc(2026, 12, 1, 2, 30)), isTrue);
    });
    test('19:59 UTC is 23:59 Dubai: still open (23:59 = end of day)', () {
      expect(
        _ballers().isOpenAt(DateTime.utc(2026, 12, 1, 19, 59, 30)),
        isTrue,
      );
    });
    test('21:00 UTC is 01:00 Dubai: closed', () {
      expect(_ballers().isOpenAt(DateTime.utc(2026, 12, 1, 21)), isFalse);
    });
    test("today's row decides (Friday closed)", () {
      final v = _ballers(
        rows: const [
          VenueHoursRow(
            dayGroup: 'weekdays',
            open: '06:00:00',
            close: '23:59:00',
          ),
          VenueHoursRow(
            dayGroup: 'fri',
            open: '06:00:00',
            close: '23:59:00',
            isClosed: true,
          ),
        ],
      );
      // Fri 2026-12-04 10:00 Dubai.
      expect(v.isOpenAt(DateTime.utc(2026, 12, 4, 6)), isFalse);
      // Thu 2026-12-03 10:00 Dubai.
      expect(v.isOpenAt(DateTime.utc(2026, 12, 3, 6)), isTrue);
    });
  });

  group('isWithinHours', () {
    int m(int h, int mi) => h * 60 + mi;
    test('overnight 18:00-02:00', () {
      expect(isWithinHours('18:00', '02:00', m(23, 0)), isTrue);
      expect(isWithinHours('18:00', '02:00', m(1, 30)), isTrue);
      expect(isWithinHours('18:00', '02:00', m(2, 0)), isFalse);
      expect(isWithinHours('18:00', '02:00', m(12, 0)), isFalse);
    });
    test('normal range is open-inclusive, close-exclusive', () {
      expect(isWithinHours('08:00', '22:00', m(8, 0)), isTrue);
      expect(isWithinHours('08:00', '22:00', m(22, 0)), isFalse);
      expect(isWithinHours('08:00', '22:00', m(7, 59)), isFalse);
    });
    test('00:00-23:59 is all day', () {
      expect(isWithinHours('00:00', '23:59', m(23, 59)), isTrue);
    });
  });

  test('unknown zone falls back to Asia/Dubai', () {
    expect(venueWallClock(DateTime.utc(2026, 1, 1, 20), 'Nowhere/X').hour, 0);
  });
}
