import '../l10n/tr.dart';

// Stage lengths follow the "Growth stages and seasons" library page (about 35
// days reproductive and 30 ripening), for a variety that takes about 110 days.

/// Days from sowing to [on], or null if [on] is before sowing.
int? cropDay(DateTime? sown, DateTime on) {
  if (sown == null) return null;
  final days = DateTime.utc(on.year, on.month, on.day)
      .difference(DateTime.utc(sown.year, sown.month, sown.day))
      .inDays;
  return days < 0 ? null : days;
}

enum CropStage {
  vegetative,
  reproductive,
  ripening,
  pastHarvest;

  static CropStage of(int day) => day <= 45
      ? vegetative
      : day <= 80
          ? reproductive
          : day <= 130
              ? ripening
              : pastHarvest;

  String get title => switch (this) {
        vegetative => tr('Leaf and tiller stage'),
        reproductive => tr('Booting and flowering stage'),
        ripening => tr('Ripening stage'),
        pastHarvest => tr('Past the usual harvest time'),
      };

  String get advice => switch (this) {
        vegetative => tr('Leaf disease can still be slowed now. Go easy on '
            'extra nitrogen and check again in a few days.'),
        reproductive => tr('Disease now can cut the grain you get. Also look '
            'at the stalk just under the grain head, and ask your agriculture '
            'officer early.'),
        ripening => tr('Harvest is near. Before any spray, read on the label '
            'how many days to wait before harvest.'),
        pastHarvest => tr('If you have sown this field again, change its '
            'sowing date.'),
      };
}
