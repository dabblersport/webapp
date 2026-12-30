import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Whether the browser's locale writes 24-hour times, or null when the browser
/// cannot say. Flutter's web engine never fills
/// `MediaQuery.alwaysUse24HourFormat` (it is always false there), so "Follow
/// device" reads `Intl.DateTimeFormat` instead (KAN-1096).
bool? browserUses24HourClock() => _uses24h;

final bool? _uses24h = _read();

bool? _read() {
  try {
    final options = JSObject()..setProperty('hour'.toJS, 'numeric'.toJS);
    // An empty list is the browser's own locale; null would throw.
    final format = globalContext
        .getProperty<JSObject>('Intl'.toJS)
        .getProperty<JSFunction>('DateTimeFormat'.toJS)
        .callAsConstructor<JSObject>(<JSString>[].toJS, options);
    final hour12 = format
        .callMethod<JSObject>('resolvedOptions'.toJS)
        .getProperty<JSBoolean?>('hour12'.toJS)
        ?.toDart;
    return hour12 == null ? null : !hour12;
  } catch (_) {
    return null;
  }
}
