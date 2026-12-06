import 'package:flutter/material.dart';

import '../brand.dart';
import 'hanger_mark.dart';

/// The wordmark: the hanger, then the name in Latin and in Arabic. The
/// parts always sit in the same order, so the mark looks the same in
/// every language.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final latin = t.displayLarge!.copyWith(
      fontSize: size,
      height: 1.2,
      letterSpacing: -size * 0.02,
    );
    return Semantics(
      label: Brand.name,
      child: ExcludeSemantics(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              HangerMark(size: size * 1.05),
              SizedBox(width: size * 0.18),
              Text(Brand.name.toLowerCase(), style: latin),
            ],
          ),
        ),
      ),
    );
  }
}
