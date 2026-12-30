// How a form closes on a medium or wide window (`WEB-LAYOUT.md` §3 type 4 and
// §5.5): its X, its Cancel, Esc and a press outside it all ask before they
// throw away what was typed. A phone keeps its own Back.

import 'dart:async';

import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Holds a form page's way out. The page wrappers of the router put one around
/// every page of type `form`; a form says what was typed in it with an
/// [UnsavedInput].
class FormCloseScope extends StatefulWidget {
  const FormCloseScope({super.key, required this.child});

  final Widget child;

  /// Whether a form around [context] answers Back itself: off a phone.
  static bool answers(BuildContext context) =>
      !DabblerWindowSize.of(context).isPhone &&
      context.getInheritedWidgetOfExactType<_Scope>() != null;

  @override
  State<FormCloseScope> createState() => _FormCloseScopeState();
}

class _FormCloseScopeState extends State<FormCloseScope> {
  final Set<_UnsavedInputState> _inputs = <_UnsavedInputState>{};
  late final _EscAction _esc = _EscAction(this);
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addLateKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance.removeLateKeyEventHandler(_onKey);
    super.dispose();
  }

  /// Esc that nothing on the page took: a page just opened holds the focus
  /// itself, above anything the form could listen with.
  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        DabblerWindowSize.of(context).isPhone ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return KeyEventResult.ignored;
    }
    unawaited(close());
    return KeyEventResult.handled;
  }

  Future<void> close() async {
    if (_asking) return;
    if (_inputs.any((i) => i.changed)) {
      _asking = true;
      final leave = await _confirmDiscard(context);
      _asking = false;
      if (!leave) return;
    }
    if (mounted) _leave();
  }

  void _leave() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else if (GoRouter.maybeOf(context) != null) {
      backOrTab(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: DabblerWindowSize.of(context).isPhone,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !DabblerWindowSize.of(context).isPhone) unawaited(close());
    },
    child: _Scope(
      state: this,
      child: Actions(
        // A phone's route answers it as before.
        actions: <Type, Action<Intent>>{
          if (!DabblerWindowSize.of(context).isPhone) DismissIntent: _esc,
        },
        child: widget.child,
      ),
    ),
  );
}

/// Esc from something focused in the form. A text field takes the key and
/// passes it on as this intent, which only a dismissible route would answer.
class _EscAction extends Action<DismissIntent> {
  _EscAction(this.form);

  final _FormCloseScopeState form;

  @override
  void invoke(DismissIntent intent) => unawaited(form.close());
}

class _Scope extends InheritedWidget {
  const _Scope({required this.state, required super.child});

  final _FormCloseScopeState state;

  @override
  bool updateShouldNotify(_Scope old) => state != old.state;
}

/// Closes the form around [context], asking first when something was typed.
/// On a phone, or outside a form page, it is [phone].
void closeForm(BuildContext context, VoidCallback phone) {
  final scope = context.getInheritedWidgetOfExactType<_Scope>();
  if (scope == null || DabblerWindowSize.of(context).isPhone) return phone();
  unawaited(scope.state.close());
}

/// Tells the form page around it whether something would be lost.
class UnsavedInput extends StatefulWidget {
  const UnsavedInput({
    super.key,
    required this.values,
    this.ready = true,
    required this.child,
  });

  /// What the form holds now. Compared by its text, so give plain values, and
  /// lists or sets of them.
  final List<Object?> Function() values;

  /// Whether the form has its starting values: what it holds when this first
  /// turns true counts as not typed.
  final bool ready;

  final Widget child;

  @override
  State<UnsavedInput> createState() => _UnsavedInputState();
}

class _UnsavedInputState extends State<UnsavedInput> {
  _FormCloseScopeState? _scope;
  List<String>? _start;

  List<String> _now() => <String>[for (final v in widget.values()) '$v'];

  bool get changed {
    final start = _start;
    if (start == null) return false;
    final now = _now();
    for (var i = 0; i < start.length; i++) {
      if (start[i] != now[i]) return true;
    }
    return false;
  }

  void _note() {
    if (widget.ready) _start ??= _now();
  }

  @override
  void initState() {
    super.initState();
    _note();
  }

  @override
  void didUpdateWidget(UnsavedInput old) {
    super.didUpdateWidget(old);
    _note();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.dependOnInheritedWidgetOfExactType<_Scope>()?.state;
    if (scope == _scope) return;
    _scope?._inputs.remove(this);
    (_scope = scope)?._inputs.add(this);
  }

  @override
  void dispose() {
    _scope?._inputs.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<bool> _confirmDiscard(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final discard = await showDabblerDialog<bool>(
    context: context,
    builder: (ctx) => DabblerDialog(
      title: l.form_discard_title,
      description: l.form_discard_body,
      destructive: true,
      onClose: () => Navigator.pop(ctx, false),
      secondaryAction: DabblerDialogAction(
        label: l.form_discard_keep,
        onPressed: () => Navigator.pop(ctx, false),
      ),
      primaryAction: DabblerDialogAction(
        label: l.form_discard_action,
        onPressed: () => Navigator.pop(ctx, true),
      ),
    ),
  );
  return discard == true;
}
