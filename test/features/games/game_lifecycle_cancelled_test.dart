// QA KAN-1090: a cancelled game shows its Cancelled badge only; the blue
// "Scheduled until …" lifecycle banner is left out.

import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_content.dart';
import 'package:dabbler/features/lifecycle/presentation/event_lifecycle_card.dart';
import 'package:flutter_test/flutter_test.dart';

GameView _game({required bool cancelled}) {
  final start = DateTime.now().add(const Duration(days: 1));
  return GameView(
    id: 'g1',
    title: 'Tuesday 5-a-side',
    gameType: 'casual',
    startAt: start,
    endAt: start.add(const Duration(minutes: 90)),
    capacity: 10,
    benchSlots: 2,
    totalSlots: 12,
    rosterCount: 2,
    listingVisibility: 'public',
    joinPolicy: 'open',
    allowSpectators: true,
    allowsWaitlist: true,
    isCancelled: cancelled,
    joiningRule: 'free',
    costCover: 'free',
    sportKey: 'football',
    sportNameEn: 'Football',
    creatorProfileId: 'p1',
  );
}

void main() {
  test('cancelled game has no lifecycle card', () {
    expect(
      gameLifecycleCard(_game(cancelled: true)),
      isNot(isA<EventLifecycleCard>()),
    );
  });
  test('scheduled game keeps the lifecycle card', () {
    expect(
      gameLifecycleCard(_game(cancelled: false)),
      isA<EventLifecycleCard>(),
    );
  });
}
