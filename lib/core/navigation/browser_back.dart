// The browser's own Back and Forward ask before they throw away what was typed
// in a form, on a medium or wide window (`WEB-LAYOUT.md` §3 type 4, KAN-1138).
//
// Back also closes the sheet or dialog on top, and only that: the address knows
// nothing of it, so the page under it changed and the sheet stayed (KAN-1138).
//
// The browser can't be stopped: when it tells the app, its address has already
// moved. So the app keeps its page and asks. "Discard" hands the address on to
// the router, as if nothing had been in between; a form that is a sheet closes,
// and its page stays. "Keep" puts the form's address
// back in the browser's history, on top of the one it moved to.

import 'dart:async';

import 'package:dabbler/core/navigation/form_close.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Only a browser moves its address by itself: elsewhere a new address is a
/// link that was opened.
@visibleForTesting
bool holdsBrowserBack = kIsWeb;

_BrowserBack? _installed;

/// Lets a form with typed input answer the browser's Back before [router] does.
/// [address] is what the browser shows for the page on screen.
///
/// Call it before the app's `Router` is built: observers are asked in the order
/// they were added, and the router adds its own then.
void holdBrowserBack(GoRouter router, RouteInformation? Function() address) {
  final old = _installed;
  if (old != null) WidgetsBinding.instance.removeObserver(old);
  WidgetsBinding.instance.addObserver(
    _installed = _BrowserBack(router, address),
  );
}

final Expando<bool> _fromPageBefore = Expando<bool>();

/// Says that the sheet just opened belongs to the page before the one it stands
/// on: a composer opened from Step 0, which closed first. Back then goes to that
/// page, and the sheet closes with it.
void sheetFollowsBack(NavigatorState navigator) {
  final sheet = _sheetOn(navigator);
  if (sheet != null) _fromPageBefore[sheet] = true;
}

/// What is open over the page on top without an address of its own, or null.
Route<Object?>? _sheetOn(NavigatorState? navigator) {
  Route<Object?>? top;
  navigator?.popUntil((route) {
    top = route;
    return true;
  });
  return top?.settings is Page ? null : top;
}

class _BrowserBack with WidgetsBindingObserver {
  _BrowserBack(this._router, this._address);

  final GoRouter _router;
  final RouteInformation? Function() _address;

  /// Where the browser is while the question is open.
  RouteInformation? _wanted;

  @override
  Future<bool> didPushRouteInformation(RouteInformation info) {
    if (!holdsBrowserBack) return SynchronousFuture<bool>(false);
    if (_wanted != null) {
      // Pressed again with the question open: the last address counts.
      _wanted = info;
      return SynchronousFuture<bool>(true);
    }
    final form = FormCloseScope.atRisk;
    if (form != null && form.asking) {
      // Its X asked already.
      _restore();
      return SynchronousFuture<bool>(true);
    }
    final navigator = _router.routerDelegate.navigatorKey.currentState;
    final sheet = _sheetOn(navigator);
    if (sheet != null && sheet != form?.sheet) {
      if (_fromPageBefore[sheet] ?? false) {
        navigator!.pop();
        return SynchronousFuture<bool>(false);
      }
      _restore();
      unawaited(navigator!.maybePop());
      return SynchronousFuture<bool>(true);
    }
    if (form == null) return SynchronousFuture<bool>(false);
    _wanted = info;
    unawaited(_ask(form));
    return SynchronousFuture<bool>(true);
  }

  Future<void> _ask(TypedForm form) async {
    final bool leave;
    final RouteInformation wanted;
    try {
      leave = await form.mayLeave();
    } finally {
      wanted = _wanted!;
      _wanted = null;
    }
    if (!leave) return _restore();
    final sheet = form.sheet;
    form.closeSheet();
    if (sheet != null && !(_fromPageBefore[sheet] ?? false)) return _restore();
    await _router.routeInformationProvider.didPushRouteInformation(wanted);
  }

  void _restore() {
    final here = _address();
    if (here == null) return;
    unawaited(
      SystemNavigator.routeInformationUpdated(uri: here.uri, state: here.state),
    );
  }
}
