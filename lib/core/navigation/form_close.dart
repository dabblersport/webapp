// How a form closes on a medium or wide window (`WEB-LAYOUT.md` §3 type 4 and
// §5.5): its X, its Cancel, Esc, a press outside it and the browser's own Back
// (`browser_back.dart`) all ask before they throw away what was typed. A phone
// keeps its own Back.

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

  /// The forms on screen, the last opened last.
  static final List<_FormCloseScopeState> _open = <_FormCloseScopeState>[];

  /// The form that loses typed input when the page on top goes, or null.
  static TypedForm? get atRisk => _open.reversed
      .where((f) => f.mounted && f._onTopPage && f._loses)
      .firstOrNull;

  @override
  State<FormCloseScope> createState() => _FormCloseScopeState();
}

/// An open form with typed input in it.
abstract interface class TypedForm {
  /// Whether its question is on screen.
  bool get asking;

  /// Asks whether the typed input can go. True when it can.
  Future<bool> mayLeave();

  /// The form's route when it is a sheet. A page has an address instead.
  Route<Object?>? get sheet;

  /// Closes the form when it is a sheet, and what stands over it. A page goes
  /// with its address.
  void closeSheet();
}

class _FormCloseScopeState extends State<FormCloseScope> implements TypedForm {
  final Set<_UnsavedInputState> _inputs = <_UnsavedInputState>{};
  late final _EscAction _esc = _EscAction(this);
  bool _asking = false;

  /// The router's page on top when the form opened: the form itself, or the
  /// page its sheet stands on.
  Object? _page;

  bool get _loses =>
      !DabblerWindowSize.of(context).isPhone && _inputs.any((i) => i.changed);

  Object? get _topPage {
    final matches = GoRouter.maybeOf(
      context,
    )?.routerDelegate.currentConfiguration.matches;
    return matches == null || matches.isEmpty ? null : matches.last.pageKey;
  }

  bool get _onTopPage => _page == _topPage;

  @override
  bool get asking => _asking;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page ??= _topPage;
  }

  @override
  void initState() {
    super.initState();
    FormCloseScope._open.add(this);
    FocusManager.instance.addLateKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FormCloseScope._open.remove(this);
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

  @override
  Future<bool> mayLeave() async {
    if (_asking) return false;
    if (!_inputs.any((i) => i.changed)) return true;
    _asking = true;
    final keepCaret = _holdCaret();
    final leave = await _confirmDiscard(context);
    _asking = false;
    if (!leave) keepCaret();
    return leave;
  }

  /// A browser selects a field's whole text when the focus comes back to it, and
  /// the next key would replace it. The answer puts the caret back where it is
  /// now, once the question gives the focus back.
  VoidCallback _holdCaret() {
    final field = FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>();
    if (field == null) return () {};
    final node = field.widget.focusNode;
    final held = field.textEditingValue;
    void back() {
      if (!node.hasFocus) return;
      node.removeListener(back);
      final controller = field.mounted ? field.widget.controller : null;
      if (controller?.text == held.text) {
        controller!.selection = held.selection;
      }
    }

    return () => node.addListener(back);
  }

  /// Leaves through [leave], or by going back.
  Future<void> close([VoidCallback? leave]) async {
    if (await mayLeave() && mounted) (leave ?? _leave)();
  }

  @override
  Route<Object?>? get sheet {
    if (!mounted) return null;
    final route = ModalRoute.of(context);
    return route?.settings is Page ? null : route;
  }

  @override
  void closeSheet() {
    final route = sheet;
    if (route == null) return;
    Navigator.of(context)
      ..popUntil((r) => r == route)
      ..pop();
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

/// Leaves the form around [context] through [leave], for somewhere other than
/// Back, asking first when something was typed. On a phone, or outside a form
/// page, it leaves at once.
void leaveForm(BuildContext context, VoidCallback leave) {
  final scope = context.getInheritedWidgetOfExactType<_Scope>();
  if (scope == null || DabblerWindowSize.of(context).isPhone) return leave();
  unawaited(scope.state.close(leave));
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
