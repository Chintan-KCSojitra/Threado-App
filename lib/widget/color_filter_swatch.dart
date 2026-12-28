import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:thredo/localization/feedback_labels.dart';
import 'package:thredo/res/color.dart';
import 'package:thredo/utils/color_parser.dart';

class ColorFilterSwatch extends StatelessWidget {
  const ColorFilterSwatch({
    super.key,
    required this.hex,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String? hex;
  final String? name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parsed = parseHexColor(hex);
    final color = parsed ?? colorD9D9D9;
    final title = name?.trim() ?? '';
    final label = parsed == null
        ? [if (title.isNotEmpty) title, context.feedbackLabels.unknownColor].join(', ')
        : title.isEmpty
        ? hex?.trim() ?? ''
        : title;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12.sp),
              border: selected ? Border.all(color: colorCEAB8D, width: 3.w) : Border.all(color: colorE6E6E6, width: 1),
            ),
            child: selected || parsed == null
                ? Icon(
                    selected ? Icons.check : Icons.help_outline,
                    color: color.computeLuminance() > 0.5 ? colorBlack : colorWhite,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
