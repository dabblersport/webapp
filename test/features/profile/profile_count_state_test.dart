// KAN-1074 D8: a header counter still loading is a skeleton, never a 0.
import 'package:dabbler/features/profile/presentation/screens/profile/profile_sports_loading.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loading or no profile yet is loading', () {
    expect(profileCountState(null), ProfileCounterState.loading);
    expect(
      profileCountState(const AsyncLoading<int>()),
      ProfileCounterState.loading,
    );
  });
  test('a value is data, a refresh keeps it', () {
    expect(profileCountState(const AsyncData(3)), ProfileCounterState.data);
    expect(
      profileCountState(
        const AsyncLoading<int>().copyWithPrevious(const AsyncData(3)),
      ),
      ProfileCounterState.data,
    );
  });
  test('an error is failed, a failed refresh keeps the figure', () {
    final err = AsyncError<int>(Exception('x'), StackTrace.empty);
    expect(profileCountState(err), ProfileCounterState.failed);
    expect(
      profileCountState(err.copyWithPrevious(const AsyncData(3))),
      ProfileCounterState.data,
    );
  });
}
