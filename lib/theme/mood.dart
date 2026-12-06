import 'package:flutter/material.dart';

/// The eight daily moods. Each carries an accent that re-tints the app's
/// primary colour for the day. All accents are dark enough for white text.
enum Mood {
  cozy('Cozy', Color(0xFF7D5236)),
  bold('Bold', Color(0xFFA3242F)),
  soft('Soft', Color(0xFF94566A)),
  powerful('Powerful', Color(0xFF3B1F3F)),
  playful('Playful', Color(0xFF96570B)),
  calm('Calm', Color(0xFF4F6B5A)),
  romantic('Romantic', Color(0xFF8E3553)),
  lowEffort('Low-effort', Color(0xFF55606B));

  const Mood(this.label, this.accent);

  final String label;
  final Color accent;
}
