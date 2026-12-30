import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_draft_edit.dart';
import '../providers/classes_providers.dart';
import 'class_composer_screen.dart';

/// The partner's Edit from the manage screen: loads the class or course and
/// opens the composer on it, prefilled, in edit mode.
class ClassEditScreen extends ConsumerWidget {
  const ClassEditScreen.ofClass({super.key, required String classId})
    : id = classId,
      isCourse = false;

  const ClassEditScreen.ofCourse({super.key, required String courseId})
    : id = courseId,
      isCourse = true;

  final String id;
  final bool isCourse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final AsyncValue<ClassEdit> async = isCourse
        ? ref.watch(courseDetailProvider(id)).whenData(ClassEdit.ofCourse)
        : ref.watch(classDetailProvider(id)).whenData(ClassEdit.ofClass);
    // The first load builds the composer; a refresh after the save must not
    // replace the draft being edited.
    return async.when(
      skipError: isConnectionError(async.error),
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: (edit) =>
          ClassComposerScreen(key: ValueKey<String>('edit-$id'), edit: edit),
      loading: () => DabblerPage(
        topBar: DabblerNavigationTopBar.titled(
          title: isCourse ? l.classes_edit_course : l.classes_edit_class,
          backLabel: AppLocalizations.of(context).auth_back,
          onBack: () =>
              closeForm(context, () => Navigator.of(context).maybePop()),
        ),
        body: const Center(child: DabblerSpinner()),
      ),
      error: (e, _) => DabblerPage(
        topBar: DabblerNavigationTopBar.titled(
          title: isCourse ? l.classes_edit_course : l.classes_edit_class,
          backLabel: AppLocalizations.of(context).auth_back,
          onBack: () =>
              closeForm(context, () => Navigator.of(context).maybePop()),
        ),
        body: Center(
          child: LoadError(
            error: e,
            title: l.classes_err_generic,
            retryLabel: l.classes_retry,
            onRetry: () => isCourse
                ? ref.invalidate(courseDetailProvider(id))
                : ref.invalidate(classDetailProvider(id)),
          ),
        ),
      ),
    );
  }
}
