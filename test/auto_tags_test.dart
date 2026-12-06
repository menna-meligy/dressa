import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/auto_tags.dart';
import 'package:dressa/closet/closet_item.dart';

void main() {
  const jersey = 'n03595614', cardigan = 'n02963159', sweatshirt = 'n04370456';
  const jean = 'n03594734', gown = 'n03450230', trench = 'n04479046';
  const furCoat = 'n03404251', runningShoe = 'n04120489', purse = 'n04026417';
  const tabbyCat = 'n02123045';

  AutoTags tags(List<(String, double)> p, {double aspect = 0.8}) =>
      inferTags(p, aspect: aspect);

  test('a T-shirt is a light, casual top', () {
    final t = tags([(jersey, 0.7)]);
    expect(
      [t.category, t.warmth, t.formality],
      [Category.top, Warmth.light, Formality.casual],
    );
    expect(t.recognised, isTrue);
  });

  test('fabric sets warmth: a knit is warm, a jersey is light', () {
    expect(tags([(cardigan, 0.6)]).warmth, Warmth.warm);
    expect(tags([(sweatshirt, 0.6)]).warmth, Warmth.warm);
    expect(tags([(jersey, 0.6)]).warmth, Warmth.light);
    expect(tags([(furCoat, 0.6)]).warmth, Warmth.warm);
  });

  test('style sets dressiness: a gown is dressy, jeans are casual', () {
    expect(tags([(gown, 0.5)]).formality, Formality.dressy);
    expect(tags([(jean, 0.5)]).formality, Formality.casual);
    expect(tags([(trench, 0.5)]).formality, Formality.smart);
  });

  test('each kind of piece lands in its category', () {
    expect(tags([(jean, 0.5)]).category, Category.bottom);
    expect(tags([(gown, 0.5)]).category, Category.dress);
    expect(tags([(trench, 0.5)]).category, Category.outerwear);
    expect(tags([(runningShoe, 0.5)]).category, Category.shoes);
    expect(tags([(purse, 0.5)]).category, Category.bag);
  });

  test('votes are pooled by type before a label is chosen', () {
    // Jeans is the single likeliest label, but tops have more in total.
    final t = tags([(jean, 0.25), (cardigan, 0.20), (sweatshirt, 0.15)]);
    expect(t.category, Category.top);
    expect(t.warmth, Warmth.warm, reason: 'cardigan leads among the tops');
  });

  test('labels that are not clothing are ignored', () {
    final t = tags([(tabbyCat, 0.6), (jersey, 0.2)]);
    expect(t.category, Category.top);
    expect(t.recognised, isTrue);
  });

  test('a faint clothing vote is not trusted; shape decides', () {
    final t = tags([(tabbyCat, 0.9), (gown, 0.03)], aspect: 0.4);
    expect(t.recognised, isFalse);
    expect(t.category, Category.bottom);
    expect([t.warmth, t.formality], [Warmth.medium, Formality.casual]);
  });

  test('a fabric label sets warmth but does not decide the type', () {
    const wool = 'n04599235', velvet = 'n04525038';
    // Wool trousers: seen in real photos as wool 36, jean 18, cardigan 13.
    final trousers = tags([(wool, 0.36), (jean, 0.18), (cardigan, 0.13)]);
    expect(trousers.category, Category.bottom);
    expect(trousers.warmth, Warmth.warm);

    final velvetTop = tags([(velvet, 0.30), (jersey, 0.20)]);
    expect(velvetTop.category, Category.top);
    expect(velvetTop.formality, Formality.dressy);

    // Fabric alone: shape picks the type, fabric still sets warmth.
    final unknown = tags([(wool, 0.4)], aspect: 0.4);
    expect(unknown.category, Category.bottom);
    expect(unknown.warmth, Warmth.warm);
    expect(unknown.recognised, isFalse);
  });

  test('a weak bag or shoe vote loses to a clothing vote', () {
    const mailbag = 'n03709823';
    // A patterned sweater: seen in real photos as mailbag 21, jersey 15.
    expect(tags([(mailbag, 0.21), (jersey, 0.15)]).category, Category.top);
    // A real bag and real shoes draw strong votes.
    expect(tags([(purse, 0.44), (mailbag, 0.14)]).category, Category.bag);
    expect(tags([(runningShoe, 0.97)]).category, Category.shoes);
    // A weak accessory vote with nothing else falls back to shape.
    expect(tags([(mailbag, 0.21)]).recognised, isFalse);
  });

  test('with no classifier, shape gives a sensible type', () {
    expect(tags([], aspect: 0.4).category, Category.bottom);
    expect(tags([], aspect: 1.0).category, Category.top);
    expect(tags([], aspect: 2.4).category, Category.shoes);
    expect(tags([]).recognised, isFalse);
  });
}
