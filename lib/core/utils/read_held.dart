import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Waiting for a provider's value outside a build.
///
/// `ref.read(someProvider.future)` can wait forever. When the provider starts
/// over while it loads (the persona is seeded in the middle of a page opened
/// by its address, a sign-out invalidates it) and nobody listens to it, it is
/// only marked to run again, and the future that was read never completes. An
/// autoDispose provider does complete it, so those can be read plainly
/// (KAN-1137, KAN-1138).
extension ReadHeldRef on Ref {
  /// `read(provider.future)`, with the provider listened to while it loads.
  Future<T> readHeld<T>(ProviderListenable<Future<T>> future) =>
      _held(container, future);
}

/// [ReadHeldRef] for a widget. Leaving the page does not end the wait.
extension ReadHeldWidgetRef on WidgetRef {
  /// `read(provider.future)`, with the provider listened to while it loads.
  Future<T> readHeld<T>(ProviderListenable<Future<T>> future) =>
      _held(ProviderScope.containerOf(context, listen: false), future);
}

Future<T> _held<T>(
  ProviderContainer container,
  ProviderListenable<Future<T>> future,
) async {
  final held = container.listen<Future<T>>(future, (_, _) {});
  try {
    return await held.read();
  } finally {
    held.close();
  }
}
