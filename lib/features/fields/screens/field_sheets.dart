import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/services/local_scan_store.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/crop_stage.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/field.dart';

/// "Day 34, Leaf and tiller stage" for a field on the day [on].
String fieldStage(Field field, {DateTime? on}) {
  final day = cropDay(field.sown, on ?? DateTime.now());
  if (day == null) return tr('No sowing date');
  return '${tr('Day {n}', {'n': day})}, ${CropStage.of(day).title}';
}

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Look.of(context).panel,
      barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              22, 28, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
          child: builder(context),
        ),
      ),
    );

/// Asks for a field's name and sowing date and saves it. Returns null if
/// the person closed the sheet.
Future<Field?> editField(BuildContext context, String userId,
    {Field? field, LocalScanStore? store}) async {
  final saved = await _sheet<Field>(context, (_) => _FieldForm(field));
  if (saved != null) {
    await (store ?? LocalScanStore.instance).saveField(userId, saved);
  }
  return saved;
}

class _FieldForm extends StatefulWidget {
  final Field? field;
  const _FieldForm(this.field);

  @override
  State<_FieldForm> createState() => _FieldFormState();
}

class _FieldFormState extends State<_FieldForm> {
  late final _name = TextEditingController(text: widget.field?.name);
  late DateTime? _sown = widget.field?.sown;
  var _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = now.subtract(const Duration(days: 730));
    final sown = _sown;
    final day = await showDatePicker(
      context: context,
      initialDate: sown == null || sown.isBefore(first) ? now : sown,
      firstDate: first,
      lastDate: now,
    );
    if (day != null && mounted) setState(() => _sown = day);
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    Navigator.pop(
        context,
        Field(
            id: widget.field?.id ?? '${DateTime.now().millisecondsSinceEpoch}',
            name: name,
            sown: _sown));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.field == null ? tr('New field') : tr('Change field'),
            style: look.title(25)),
        const SizedBox(height: 18),
        TextField(
          controller: _name,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          style: look.bodyText.copyWith(color: look.text),
          decoration: InputDecoration(
            labelText: tr('Field name'),
            errorText: _missing ? tr('Enter a name.') : null,
            filled: true,
            fillColor: look.chip,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 6),
        LinkRow(
          icon: Icons.event_rounded,
          title: _sown == null
              ? tr('Add the sowing date')
              : DateFormat('d MMM yyyy').format(_sown!),
          subtitle: tr('The day the seed was sown, also for transplanted padi'),
          onTap: _pickDate,
        ),
        const SizedBox(height: 18),
        BigButton(tr('Save field'), onTap: _save),
      ],
    );
  }
}

/// What [pickField] chose. [id] is null for "No field".
typedef FieldChoice = ({String? id});

/// Returns null if the person closed the sheet.
Future<FieldChoice?> pickField(
    BuildContext context, String userId, List<Field> fields, String? current,
    {LocalScanStore? store}) async {
  const add = '';
  final picked = await _sheet<FieldChoice>(context, (context) {
    final look = Look.of(context);
    Widget row(String? id, String title, String? subtitle) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title, style: look.rowTitle),
          subtitle:
              subtitle == null ? null : Text(subtitle, style: look.small(14)),
          trailing: id == current
              ? Icon(Icons.check_rounded, color: look.green)
              : null,
          onTap: () => Navigator.pop(context, (id: id)),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('Which field is this?'), style: look.title(25)),
        const SizedBox(height: 10),
        for (final field in fields)
          row(field.id, field.name, fieldStage(field)),
        if (fields.isNotEmpty) row(null, tr('No field'), null),
        const SizedBox(height: 10),
        BigButton(tr('New field'),
            icon: Icons.add_rounded,
            kind: ButtonKind.soft,
            onTap: () => Navigator.pop(context, (id: add))),
      ],
    );
  });
  if (picked?.id != add) return picked;
  if (!context.mounted) return null;
  final field = await editField(context, userId, store: store);
  return field == null ? null : (id: field.id);
}
