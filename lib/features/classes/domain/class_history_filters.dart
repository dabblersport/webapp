import 'package:dabbler/features/explore/domain/history_record.dart';

import 'class_models.dart';

/// Whether [row] has a payment to show: a price, not cancelled, and for its
/// host somebody booked. Null when there is none, else whether it is settled:
/// the viewer paid, or everyone booked did.
bool? classHistoryPaid(MyClassRow row, {required bool partner}) {
  if ((row.priceAed ?? 0) <= 0 || row.status == 'cancelled') return null;
  if (!partner) return row.myPaid;
  if (row.bookedCount <= 0) return null;
  return (row.paidCount ?? 0) >= row.bookedCount;
}

/// The boxes of Classes history that count [row] at [now] (KAN-1119).
Set<HistoryFilter> classHistoryFilters(
  MyClassRow row, {
  required DateTime now,
  required bool partner,
}) {
  final cancelled = row.status == 'cancelled';
  final ended = !row.endAt.isAfter(now);
  final paid = classHistoryPaid(row, partner: partner);
  return <HistoryFilter>{
    if (cancelled)
      HistoryFilter.cancelled
    else
      ended ? HistoryFilter.completed : HistoryFilter.upcoming,
    if (paid == true) partner ? HistoryFilter.everyonePaid : HistoryFilter.paid,
    if (paid == false)
      partner ? HistoryFilter.paymentMissing : HistoryFilter.notPaid,
  };
}
