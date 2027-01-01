import '../l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/look.dart';
import 'look_widgets.dart';
import 'status_bar_cover.dart';

const _fieldPhoto = 'assets/images/field.jpg';

/// The field photo with a title on it and a white panel below. [footer] stays
/// at the bottom of the screen when there is room.
class FormPage extends StatelessWidget {
  final String title;
  final double headerHeight;
  final List<Widget> children, footer;
  const FormPage(
      {super.key,
      required this.title,
      this.headerHeight = 197,
      this.children = const [],
      this.footer = const []});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final canPop = Navigator.of(context).canPop();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: StatusBarCover(child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: PhotoHeader(
              minHeight: headerHeight + top,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20, top + 68, 20, 48),
                  child: Text(title,
                      style: look.title(27).copyWith(color: Colors.white)),
                ),
              ],
              overlays: [
                if (canPop)
                  Positioned(
                    left: 16,
                    top: top + 12,
                    child: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                        () => Navigator.maybePop(context)),
                  ),
              ],
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [...children, const Spacer(), ...footer],
              ),
            ),
          ),
        ])),
      ),
    );
  }
}

/// The darkened field photo, at least [minHeight] tall, with [children] at its
/// bottom edge and the rounded top of the panel under them.
class PhotoHeader extends StatelessWidget {
  final double minHeight;
  final List<Widget> children, overlays;
  const PhotoHeader(
      {super.key,
      required this.minHeight,
      this.children = const [],
      this.overlays = const []});

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(
          child: Image.asset(_fieldPhoto,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Look.photoBackground)),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black12, Color(0x99000000)],
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints:
              BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
        const PanelTop(),
        ...overlays,
      ]);
}

/// A text field with its label above and any message below.
class LookField extends StatefulWidget {
  final String label, hint;
  final TextEditingController controller;
  final bool password, enabled;
  final String? helper, error;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final VoidCallback? onSubmitted;
  const LookField(
      {super.key,
      required this.label,
      required this.hint,
      required this.controller,
      this.password = false,
      this.enabled = true,
      this.helper,
      this.error,
      this.keyboard,
      this.validator,
      this.onSubmitted});

  @override
  State<LookField> createState() => _LookFieldState();
}

class _LookFieldState extends State<LookField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );
    const outline = Color(0xFF7C8B7D);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child:
                Text(widget.label, style: look.rowTitle.copyWith(fontSize: 14)),
          ),
          const SizedBox(height: 6),
          Semantics(
            label: widget.label,
            child: TextFormField(
              controller: widget.controller,
              enabled: widget.enabled,
              obscureText: widget.password && !_shown,
              keyboardType: widget.keyboard,
              autocorrect: false,
              enableSuggestions: !widget.password,
              textInputAction: widget.onSubmitted == null
                  ? TextInputAction.next
                  : TextInputAction.done,
              onFieldSubmitted: (_) => widget.onSubmitted?.call(),
              validator: widget.validator,
              style: look.bodyText.copyWith(color: look.text),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: look.bodyText.copyWith(color: look.muted),
                helperText: widget.helper,
                helperStyle: look.small(13),
                errorText: widget.error,
                errorStyle: look.small(13).copyWith(color: look.red),
                errorMaxLines: 4,
                helperMaxLines: 3,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                enabledBorder: border(outline),
                disabledBorder: border(look.line),
                focusedBorder: border(look.green, 2),
                errorBorder: border(look.red),
                focusedErrorBorder: border(look.red, 2),
                suffixIcon: widget.password
                    ? IconButton(
                        tooltip: _shown ? tr('Hide password') : tr('Show password'),
                        icon: Icon(_shown
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded),
                        color: look.muted,
                        onPressed: () => setState(() => _shown = !_shown),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A short green link, such as "Forgot password?".
class TextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const TextLink(this.label, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Look.of(context).green,
          textStyle: const TextStyle(
              fontFamily: Look.font, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      );
}

String? checkEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return tr('Enter your email.');
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : tr('This is not an email address.');
}

String? checkNewPassword(String? value) =>
    (value?.length ?? 0) < 6 ? tr('Use at least 6 characters.') : null;
