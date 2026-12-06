import 'package:flutter/foundation.dart';

enum Category {
  top('Top'),
  dress('Dress'),
  outerwear('Outerwear'),
  bottom('Bottom'),
  shoes('Shoes'),
  bag('Bag'),
  accessory('Accessory');

  const Category(this.label);
  final String label;
}

/// How warm a piece is. Drives the weather and layering rules.
enum Warmth {
  light('Light'),
  medium('Medium'),
  warm('Warm');

  const Warmth(this.label);
  final String label;
}

enum Formality {
  casual('Casual'),
  smart('Smart'),
  dressy('Dressy');

  const Formality(this.label);
  final String label;
}

/// Whether a piece covers the shoulders (tops, dresses, outerwear) or
/// the knees (bottoms, dresses). Used when packing for places where
/// covering up is the norm. Unknown until she says.
enum Coverage {
  open('Shows shoulders or knees'),
  covered('Covers shoulders and knees');

  const Coverage(this.label);
  final String label;
}

/// One piece of clothing in the closet. The photo is stored separately,
/// keyed by [id], so listing the closet never loads image data.
@immutable
class ClosetItem {
  const ClosetItem({
    required this.id,
    required this.category,
    required this.warmth,
    required this.formality,
    required this.color,
    required this.createdAt,
    this.cutOut = false,
    this.aspect = 0.75,
    this.coverage,
  });

  final String id;
  final Category category;
  final Warmth warmth;
  final Formality formality;

  /// Dominant colour as 0xAARRGGBB.
  final int color;
  final DateTime createdAt;

  /// True when the stored photo has its background removed.
  final bool cutOut;

  /// The stored photo's width divided by its height, so the piece can
  /// be drawn at its real proportions before the photo has loaded.
  final double aspect;

  /// Null until she tags it. Only asked for clothes, not shoes or bags.
  final Coverage? coverage;

  ClosetItem copyWith({
    Category? category,
    Warmth? warmth,
    Formality? formality,
    Coverage? coverage,
  }) => ClosetItem(
    id: id,
    category: category ?? this.category,
    warmth: warmth ?? this.warmth,
    formality: formality ?? this.formality,
    color: color,
    createdAt: createdAt,
    cutOut: cutOut,
    aspect: aspect,
    coverage: coverage ?? this.coverage,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'category': category.name,
    'warmth': warmth.name,
    'formality': formality.name,
    'color': color,
    'createdAt': createdAt.toIso8601String(),
    'cutOut': cutOut,
    'aspect': aspect,
    if (coverage != null) 'coverage': coverage!.name,
  };

  factory ClosetItem.fromJson(Map<String, Object?> json) => ClosetItem(
    id: json['id']! as String,
    category: Category.values.byName(json['category']! as String),
    warmth: Warmth.values.byName(json['warmth']! as String),
    formality: Formality.values.byName(json['formality']! as String),
    color: json['color']! as int,
    createdAt: DateTime.parse(json['createdAt']! as String),
    cutOut: json['cutOut'] as bool? ?? false,
    aspect: (json['aspect'] as num?)?.toDouble() ?? 0.75,
    coverage: json['coverage'] == null
        ? null
        : Coverage.values.byName(json['coverage']! as String),
  );
}
