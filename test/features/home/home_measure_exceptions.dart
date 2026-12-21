/// Documented, pinned exceptions to the Home measurement: every delta that is
/// not zero is one of the named reasons below, with its measured value pinned
/// (so an exception that drifts fails). Keys are `direction|section|element`.
library;

import 'home_measure_support.dart';

/// persona_kan1084
const String kExPersonaLabelReason =
    'KAN-1084 persona label: the frame draws the legacy "Player" role; the app shows the live persona "Contributor" (مساهم), a longer word, so the role is wider and the type badge after it shifts';

/// arrule
const String kExArabicRuleReason =
    'DS Arabic type rule: Arabic text is set at the Latin size minus 0.9 px (cxo ruling); the frame sets the same size, so the advance is narrower';

/// tabpill
const String kExTabPillGapReason =
    'DS gap DabblerTabs: the label-to-badge gap is space2 (6); the frame\'s filter pill (KAN-959) sits 4 after the label, so a tab with a pill is 2 wider';

/// tabpill_rtl
const String kExTabPillGapRtlReason =
    'DS Arabic type rule (label 0.9 smaller, narrower advance) plus DS gap DabblerTabs: the label-to-badge gap is space2 (6) against the frame\'s 4 (KAN-959 filter pill), so a tab with a pill is 2 wider';

/// newstag (KAN-962)
const String kExNewsTagReason =
    'design logic (KAN-962): the News row is NEWS_TAGS, so its first chip is "Following" with its bold people glyph; the static frame draws a plain first chip, so the app\'s is wider';

/// tabpill_selected (KAN-962)
const String kExTabPillSelectedOnlyReason =
    'design logic (KAN-962): the filter pill shows on the selected tab only (hasFilter = on && TAGS[label]); the static frame also draws one on Active, so Active is the pill narrower and News starts that much earlier';

/// tabpill_selected_rtl (KAN-962)
const String kExTabPillSelectedOnlyRtlReason =
    'DS Arabic type rule plus design logic (KAN-962): the filter pill shows on the selected tab only (hasFilter = on && TAGS[label]); the static frame also draws one on Active, so Active is the pill narrower and News shifts by it';

/// arstring
const String kExArabicStringReason =
    'copy: the Arabic frame draws the untranslated Latin label Done on the city sheet while the app shows its l10n home_location_done; no frame Arabic exists to adopt (see arabic-diffs.md)';

/// chipglyph
const String kExChipGlyphReason =
    'sub-chip glyph: the frame\'s chip leads with a 14 bold glyph and a 6 gap; the app\'s filter chips (region / sport) draw none, so the chip is 20 narrower';

/// chipglyph_rtl
const String kExChipGlyphRtlReason =
    'sub-chip: the frame\'s chip leads with a 14 bold glyph (20 with its gap) in the Arabic label\'s face; the app\'s filter chip draws none, and the DS Arabic rule sets the label 0.9 smaller';

/// cityhead
const String kExCityDoneReason =
    'city sheet: the Done pill is \'تم\' in the app (l10n) against the frame\'s Latin \'Done\' in its Arabic frame';

/// citylist
const String kExCityListReason =
    'DS gap DabblerListRow(flat): a flat row is 60 + a 1px divider = 61 with a 600 weight title and 21 glyph; the frame\'s row is 62 with a 400 title and 20 glyph; rows below the search field also differ in y (frame draws saved-place chips: no chip feature, see the difference list)';

/// citysearch
const String kExCitySearchReason =
    'DS gap DabblerTextField(search): the search field is 45 high with a 24 glyph and a 16 label; the frame\'s is 42 with a 16 glyph and 15/20 (radius 24, padding 15, gap 9)';

/// hairline
const String kExSheetHairlineReason =
    'DS sheet paints its 1px hairline inside the padding box; the frame\'s content-box sheet puts every row 1 right/lower (D-sheet, DS gap sheet-hairline)';

/// messagesicon
const String kExMessagesIconReason =
    'Home header Messages action (KAN-554 launch, CEO decision 2026-10-15: a Messages entry point on Home next to search and notifications; design source Claude Design project 60c6ce9d, Messaging.dc.html): when messaging is on the header carries a Messages icon button (45 wide) that the Home Feed frame predates, so the location text yields width to it and search and bell sit 51 px nearer the start edge (LTR: left, RTL: right)';

/// more
const String kExMoreRtlReason =
    'frame quirk: the frame\'s `margin-left:auto` collapses in RTL, so More sits 18 after Share; the app keeps More at the far end of the row in both directions';

/// showless
const String kExShowLessReason =
    'frame quirk: the Arabic frame leaves the opened list\'s `Show less` label in Latin although its own dictionary translates it (`عرض أقل`); the app shows the l10n Arabic label, so it is narrower and the centred pair shifts';

/// sheetcontent
const String kExSheetContentReason =
    'content-sized sheet: the frame lists Hide post and Report user (65 high each); the app lists Report post (65) and Block user (48, no note), so the panel is 17 shorter (no Hide-post feature; Block is App Review 1.2: a git grep for Hide post or hide_post on origin/Canary lib/features finds nothing)';

/// sort
const String kExSortReason =
    'Sort button: the frame draws a 36 high Sort control beside the sub-chips and a 60 high rail (Nearby, News); the app has no sort feature, so its rail is 58 high and the first card sits 2 higher (Canary: no sort UI on Home, see the difference list)';

const Map<String, MeasureException>
kMeasureExceptions = <String, MeasureException>{
  'LTR|Post options sheet|panel (x, width, bottom-anchored)': MeasureException(
    kExSheetContentReason,
    dx: 0.0,
    dy: 17.0,
    dw: 0.0,
    dh: -17.0,
    tol: 0.06,
  ),
  'LTR|News tab|news card': MeasureException(
    kExSortReason,
    dx: 0.0,
    dy: -2.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming strip (folded)|count label (11/13)': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -2.77,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post options sheet|panel (x, width, bottom-anchored)': MeasureException(
    kExSheetContentReason,
    dx: 0.0,
    dy: 17.0,
    dw: 0.0,
    dh: -17.0,
    tol: 0.06,
  ),
  'RTL|News tab|news card': MeasureException(
    kExSortReason,
    dx: 0.0,
    dy: -2.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|News tab|sport pill': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -3.37,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|News tab|pill label': MeasureException(
    kExArabicRuleReason,
    dx: -3.37,
    dy: 0.0,
    dw: -3.37,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|News tab|comment glyph': MeasureException(
    kExArabicRuleReason,
    dx: 1.28,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|News tab|views glyph': MeasureException(
    kExArabicRuleReason,
    dx: 2.32,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Header (y 50-113)|location text': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -10.11,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Header (y 50-113)|location chevron': MeasureException(
    kExArabicRuleReason,
    dx: 10.11,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Header (y 50-113)|location text': MeasureException(
    kExMessagesIconReason,
    dx: 0.0,
    dy: 0.5,
    dw: -17.75,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Header (y 50-113)|location chevron': MeasureException(
    kExMessagesIconReason,
    dx: -17.75,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Header (y 50-113)|search button': MeasureException(
    kExMessagesIconReason,
    dx: -51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Header (y 50-113)|search glyph': MeasureException(
    kExMessagesIconReason,
    dx: -51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Header (y 50-113)|bell button': MeasureException(
    kExMessagesIconReason,
    dx: -51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Header (y 50-113)|bell glyph': MeasureException(
    kExMessagesIconReason,
    dx: -51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Header (y 50-113)|search button': MeasureException(
    kExMessagesIconReason,
    dx: 51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Header (y 50-113)|search glyph': MeasureException(
    kExMessagesIconReason,
    dx: 51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Header (y 50-113)|bell button': MeasureException(
    kExMessagesIconReason,
    dx: 51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Header (y 50-113)|bell glyph': MeasureException(
    kExMessagesIconReason,
    dx: 51.0,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming reminder (stack)|title': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -4.04,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming reminder (stack)|month': MeasureException(
    kExArabicRuleReason,
    dx: -0.88,
    dy: 0.0,
    dw: -1.75,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming reminder (stack)|card title': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -4.93,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming reminder (stack)|more chevron': MeasureException(
    kExArabicRuleReason,
    dx: 3.36,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Tabs (y 290)|tab For you': MeasureException(
    kExTabPillGapRtlReason,
    dx: -1.0,
    dy: 0.0,
    dw: 1.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Tabs (y 290)|tab Following': MeasureException(
    kExTabPillGapRtlReason,
    dx: 1.42,
    dy: 0.0,
    dw: -2.42,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Tabs (y 290)|tab Nearby': MeasureException(
    kExTabPillGapRtlReason,
    dx: 3.42,
    dy: 0.0,
    dw: -2.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Tabs (y 290)|tab Active': MeasureException(
    kExTabPillSelectedOnlyRtlReason,
    dx: 31.07,
    dy: 0.0,
    dw: -27.64,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Tabs (y 290)|tab News': MeasureException(
    kExTabPillSelectedOnlyRtlReason,
    dx: 32.47,
    dy: 0.0,
    dw: -1.4,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Tabs (y 290)|active underline (3px, brand)': MeasureException(
    kExTabPillGapRtlReason,
    dx: -1.0,
    dy: 0.0,
    dw: 1.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|author name': MeasureException(
    kExArabicRuleReason,
    dx: -0.01,
    dy: 0.0,
    dw: -4.14,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Post row|role': MeasureException(
    kExPersonaLabelReason,
    dx: 0.0,
    dy: 0.0,
    dw: 24.22,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Post row|type badge': MeasureException(
    kExPersonaLabelReason,
    dx: 24.22,
    dy: 0.0,
    dw: -0.01,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Post row|badge label': MeasureException(
    kExPersonaLabelReason,
    dx: 24.22,
    dy: 0.0,
    dw: -0.01,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|role': MeasureException(
    kExPersonaLabelReason,
    dx: 4.16,
    dy: 0.0,
    dw: 9.84,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|type badge': MeasureException(
    kExPersonaLabelReason,
    dx: -4.33,
    dy: 0.0,
    dw: -1.36,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|badge label': MeasureException(
    kExPersonaLabelReason,
    dx: -5.69,
    dy: 0.0,
    dw: -1.36,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|meta time': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -1.77,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|meta pin': MeasureException(
    kExArabicRuleReason,
    dx: -2.23,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|meta place': MeasureException(
    kExArabicRuleReason,
    dx: 1.76,
    dy: 0.0,
    dw: -2.37,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|like count': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -0.79,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|vibe glyph': MeasureException(
    kExArabicRuleReason,
    dx: 0.79,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|comment glyph': MeasureException(
    kExArabicRuleReason,
    dx: 0.79,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|share glyph': MeasureException(
    kExArabicRuleReason,
    dx: 1.3,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Post row|more glyph': MeasureException(
    kExMoreRtlReason,
    dx: -107.8,
    dy: 0.0,
    dw: -0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|City sheet (Change location)|Done button (45 box)': MeasureException(
    kExArabicStringReason,
    dx: 0.0,
    dy: -0.01,
    dw: -15.95,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|News tab|sub-chip (first), height and padding': MeasureException(
    '$kExSortReason; and $kExNewsTagReason',
    dx: 0.0,
    dy: -1.0,
    dw: 17.56,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|News tab|sub-chip (first), height and padding': MeasureException(
    '$kExSortReason; and $kExArabicRuleReason; and $kExNewsTagReason',
    dx: -6.9,
    dy: -1.0,
    dw: 6.9,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming list (opened)|title 1 (13/18)': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -4.23,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming list (opened)|title 2': MeasureException(
    kExArabicRuleReason,
    dx: 0.0,
    dy: 0.0,
    dw: -5.3,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming list (opened)|countdown 1 (brand, 12/16)': MeasureException(
    kExArabicRuleReason,
    dx: -5.26,
    dy: 0.0,
    dw: -5.26,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming list (opened)|countdown 2': MeasureException(
    kExArabicRuleReason,
    dx: -2.54,
    dy: 0.0,
    dw: -2.54,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming list (opened)|Show less label (13/18)': MeasureException(
    kExShowLessReason,
    dx: -6.41,
    dy: 0.0,
    dw: -12.82,
    dh: 0.0,
    tol: 0.06,
  ),
  'RTL|Upcoming list (opened)|Show less glyph (16)': MeasureException(
    kExShowLessReason,
    dx: 6.4,
    dy: 0.0,
    dw: 0.0,
    dh: 0.0,
    tol: 0.06,
  ),
  'LTR|Tabs (y 290)|tab For you': MeasureException(
    kExTabPillGapReason,
    dx: 0.0,
    dw: 2.0,
    tol: 0.06,
  ),
  'LTR|Tabs (y 290)|tab Following': MeasureException(
    kExTabPillGapReason,
    dx: 2.0,
    dw: 0.0,
    tol: 0.06,
  ),
  'LTR|Tabs (y 290)|tab Nearby': MeasureException(
    kExTabPillGapReason,
    dx: 2.0,
    dw: 0.0,
    tol: 0.06,
  ),
  'LTR|Tabs (y 290)|tab Active': MeasureException(
    kExTabPillSelectedOnlyReason,
    dx: 1.98,
    dw: -26.01,
    tol: 0.06,
  ),
  'LTR|Tabs (y 290)|tab News': MeasureException(
    kExTabPillSelectedOnlyReason,
    dx: -24.03,
    dw: 0.0,
    tol: 0.06,
  ),
  'LTR|Tabs (y 290)|active underline (3px, brand)': MeasureException(
    kExTabPillGapReason,
    dx: 0.0,
    dw: 2.0,
    tol: 0.06,
  ),
};
