import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import 'clay_label.dart';

/// Zero-blur sunken clay text input with crisp focus ring and inline error text.
class ClayField extends StatefulWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final Widget? prefix;
  final Widget? suffix;

  const ClayField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.keyboardType,
    this.prefix,
    this.suffix,
  });

  @override
  State<ClayField> createState() => _ClayFieldState();
}

class _ClayFieldState extends State<ClayField> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    final next = _focusNode.hasFocus;
    if (next == _focused) return;
    setState(() => _focused = next);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    const style = TextStyle(
      color: ClayColors.textPrimary,
      fontSize: ClayDimensions.fontMd,
      fontWeight: FontWeight.w600,
      height: 1.38,
    );

    final labelColor = hasError
        ? ClayColors.coralDeep
        : (_focused ? ClayColors.primary : ClayColors.textMuted);

    final ringColor = hasError
        ? ClayColors.coralDeep
        : (_focused ? ClayColors.primary.withValues(alpha: 0.72) : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ClayLabel(widget.label!, color: labelColor),
        Container(
          decoration: ClayDecoration.well(
            color: hasError ? ClayColors.coralSoft : ClayColors.clayDeep,
            radius: ClayDimensions.radiusClaySm,
            shadeOpacity: hasError ? 0.22 : (_focused ? 0.18 : 0.14),
            borderColor: ringColor,
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            maxLines: widget.maxLines,
            minLines: widget.minLines,
            onChanged: widget.onChanged,
            keyboardType: widget.keyboardType,
            cursorColor: ClayColors.primary,
            style: style,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: style.copyWith(color: ClayColors.textMuted, fontWeight: FontWeight.w500),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              prefixIcon: widget.prefix,
              suffixIcon: widget.suffix,
              prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
              suffixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 6, top: 5),
            child: Text(
              widget.errorText!,
              style: const TextStyle(
                color: ClayColors.coralDeep,
                fontSize: ClayDimensions.fontSm,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
