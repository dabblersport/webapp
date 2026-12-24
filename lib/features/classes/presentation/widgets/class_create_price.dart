import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_models.dart';
import 'class_create_art.dart';
import 'class_create_host.dart';
import 'class_formatters.dart';

/// A price as typed: digits and one decimal point; empty is no price.
double? classParsePrice(String text) {
  final t = text.trim();
  return t.isEmpty ? null : double.tryParse(t);
}

final List<TextInputFormatter> _priceInput = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}(\.\d{0,2})?')),
];

/// Class flow 5 · Spots and price: players and the waitlist, a course's
/// booking mode, and the price over the artwork.
List<Widget> classPriceStep(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final d = h.draft;
  final course = d.isCourse;
  final modeLocked = h.edit != null;
  final priceLocked = h.edit?.priceLocked ?? false;
  final modes = <CourseBookingMode>[
    CourseBookingMode.both,
    CourseBookingMode.courseOnly,
    CourseBookingMode.dropInOnly,
  ];

  final Widget players = DabblerCreationSettingsCard(
    rows: <Widget>[
      DabblerCreationSettingsRow.stepper(
        label: l.class_create_players,
        stepper: DabblerCountStepper(
          key: const ValueKey<String>('class-create-players'),
          value: '${d.capacity}',
          decrementLabel: l.class_create_fewer,
          incrementLabel: l.class_create_more,
          onDecrement: d.capacity <= 1
              ? null
              : () => h.update(() => d.capacity--),
          onIncrement: d.capacity >= ClassDraft.maxCapacity
              ? null
              : () => h.update(() => d.capacity++),
        ),
      ),
      DabblerCreationSettingsRow.toggle(
        key: const ValueKey<String>('class-create-waitlist'),
        label: l.class_create_waitlist,
        value: d.waitlistWhenFull,
        onChanged: (v) => h.update(() => d.waitlistWhenFull = v),
      ),
    ],
  );

  final Widget price;
  if (!course) {
    price = DabblerPriceEntryCard(
      background: ClassCreateArt.ground(course: false),
      artwork: ClassCreateArt.illustration(course: false),
      placement: DabblerCreationArtwork.price(
        course: false,
        direction: Directionality.of(context),
      ),
      label: l.class_create_enter_price,
      note: l.class_create_paid_at_venue,
      fields: <Widget>[
        DabblerDisplayInput(
          key: const ValueKey<String>('class-create-price'),
          controller: h.priceField,
          prefix: l.class_create_currency,
          placeholder: '0',
          semanticLabel: l.class_create_enter_price,
          inputFormatters: _priceInput,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: priceLocked
              ? null
              : (v) => h.update(() => d.priceAed = classParsePrice(v)),
        ),
      ],
    );
  } else {
    final suggested = d.suggestedSessionPrice;
    final session = d.dropInPriceAed;
    final hasCourse = d.coursePriceAed != null;
    price = DabblerPriceEntryCard(
      height: DabblerArtworkHeroCard.priceCourseHeight,
      background: ClassCreateArt.ground(course: true),
      artwork: ClassCreateArt.illustration(course: true),
      placement: DabblerCreationArtwork.price(
        course: true,
        direction: Directionality.of(context),
      ),
      fields: <Widget>[
        DabblerDisplayInput(
          key: const ValueKey<String>('class-create-course-price'),
          size: DabblerDisplayInputSize.priceCompact,
          controller: h.coursePriceField,
          leadingLabel: l.class_create_full_course,
          prefix: l.class_create_currency,
          placeholder: '0',
          semanticLabel: l.class_create_full_course,
          inputFormatters: _priceInput,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) =>
              h.update(() => d.coursePriceAed = classParsePrice(v)),
        ),
        DabblerSessionPriceRow(
          key: const ValueKey<String>('class-create-session-price'),
          title: l.class_create_one_session_label,
          helper: !hasCourse
              ? DabblerSessionPriceHelper(l.class_create_session_from_course)
              : d.sessionPriceChanged
              ? DabblerSessionPriceHelper.changed(
                  l.class_create_session_was(classAmount(suggested!)),
                  resetLabel: l.class_create_reset,
                  onReset: () => h.update(d.resetSessionPrice),
                )
              : DabblerSessionPriceHelper(
                  l.class_create_session_split(
                    classAmount(d.coursePriceAed!),
                    l.class_create_sessions_count(d.sessionCount),
                  ),
                ),
          stepper: DabblerCountStepper(
            value: classAmount(session ?? 0),
            decrementLabel: l.class_create_fewer,
            incrementLabel: l.class_create_more,
            dimmed: !hasCourse,
            onDecrement: !hasCourse || (session ?? 0) <= 0
                ? null
                : () => h.update(
                    () => d.stepSessionPrice(-ClassDraft.sessionPriceStep),
                  ),
            onIncrement: !hasCourse
                ? null
                : () => h.update(
                    () => d.stepSessionPrice(ClassDraft.sessionPriceStep),
                  ),
          ),
        ),
      ],
    );
  }

  return <Widget>[
    players,
    if (course)
      DabblerCreationSection(
        label: l.class_create_how_book,
        child: DabblerCreationRadioCard(
          key: const ValueKey<String>('class-create-mode'),
          selectedIndex: modes.indexOf(d.bookingMode),
          onSelected: modeLocked
              ? null
              : (i) => h.update(() => d.bookingMode = modes[i]),
          options: <DabblerCreationRadioOption>[
            DabblerCreationRadioOption(
              title: l.classes_course_or_dropin,
              subtitle: l.class_create_mode_both_line,
            ),
            DabblerCreationRadioOption(
              title: l.classes_course_only,
              subtitle: l.class_create_mode_course_line(d.sessionCount),
            ),
            DabblerCreationRadioOption(
              title: l.classes_dropin_only,
              subtitle: l.class_create_mode_dropin_line,
            ),
          ],
        ),
      ),
    DabblerCreationSection(
      label: l.class_create_price_per_player,
      child: price,
    ),
  ];
}
