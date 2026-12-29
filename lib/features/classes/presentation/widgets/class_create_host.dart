import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_draft_edit.dart';
import '../../domain/class_models.dart';

/// The "Add if you like" details of class flow 6.
enum ClassCreateDetail { ages, whatToBring, coachBio }

/// What each step of the creation flow reads and calls: the flow screen's
/// state implements it, and every step is a function of it.
abstract interface class ClassCreateHost {
  ClassDraft get draft;

  /// The class or course being edited, or null while creating.
  ClassEdit? get edit;

  /// The class zone's clock.
  DateTime get now;

  /// The partner's display name, for the name suggestions.
  String? get hostName;

  /// The sports of step 0, most played first.
  List<ClassSport> get sports;

  /// Applies [change] to the draft and redraws.
  void update(VoidCallback change);

  /// Jumps to a step (the review's edit pencils).
  void goTo(int step);

  /// Step 0: the carousel centred sport [index].
  void chooseSport(int index);

  /// Class flow 3: the venue card; opens the venue list when none is chosen.
  void chooseVenue();

  /// Class flow 3: the pin card; drops the pin where the partner is.
  void choosePin();

  /// Class flow 3: the venue list ("Change").
  void changeVenue();

  /// Class flow 3: the map under the pin was moved.
  void movePin(LatLng point);

  /// Class flow 4: the month link's date picker.
  void pickDate();

  /// Class flow 4: "Other time", the time picker (KAN-1123).
  void pickTime();

  /// Class flow 6: the next suggested name.
  void suggestAnother();

  /// Class flow 6: the details the partner opened.
  Set<ClassCreateDetail> get openDetails;
  void openDetail(ClassCreateDetail detail);

  TextEditingController get priceField;
  TextEditingController get coursePriceField;
  TextEditingController get nameField;
  TextEditingController get descriptionField;
  TextEditingController detailField(ClassCreateDetail detail);
}
