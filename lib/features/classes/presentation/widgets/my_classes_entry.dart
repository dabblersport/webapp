import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Profile › My classes: the profile top bar's entry (design §6).
DabblerNavigationAction myClassesAction(BuildContext context) =>
    DabblerNavigationAction(
      icon: 'teacher',
      label: AppLocalizations.of(context).classes_my,
      onPressed: () => context.push(RoutePaths.myClasses),
    );
