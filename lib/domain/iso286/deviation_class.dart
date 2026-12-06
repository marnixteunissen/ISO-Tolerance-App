/// ISO 286-1 fundamental deviation letters and typed Hole/Shaft tolerance classes.
library;

import 'it_grade.dart';

/// All 28 ISO 286-1 fundamental deviation letters for holes (`A` through `ZC`).
enum HoleDeviation {
  a('A'),
  b('B'),
  c('C'),
  cd('CD'),
  d('D'),
  e('E'),
  ef('EF'),
  f('F'),
  fg('FG'),
  g('G'),
  h('H'),
  js('JS'),
  j('J'),
  k('K'),
  m('M'),
  n('N'),
  p('P'),
  r('R'),
  s('S'),
  t('T'),
  u('U'),
  v('V'),
  x('X'),
  y('Y'),
  z('Z'),
  za('ZA'),
  zb('ZB'),
  zc('ZC');

  const HoleDeviation(this.code);

  /// Standard uppercase ISO 286 hole deviation code (e.g. `'H'`, `'JS'`, `'ZC'`).
  final String code;

  /// Parses an uppercase ISO 286 hole deviation letter (case-sensitive per ISO 286).
  static HoleDeviation? tryParse(String raw) {
    final trimmed = raw.trim();
    for (final value in HoleDeviation.values) {
      if (value.code == trimmed) {
        return value;
      }
    }
    return null;
  }
}

/// All 28 ISO 286-1 fundamental deviation letters for shafts (`a` through `zc`).
enum ShaftDeviation {
  a('a'),
  b('b'),
  c('c'),
  cd('cd'),
  d('d'),
  e('e'),
  ef('ef'),
  f('f'),
  fg('fg'),
  g('g'),
  h('h'),
  js('js'),
  j('j'),
  k('k'),
  m('m'),
  n('n'),
  p('p'),
  r('r'),
  s('s'),
  t('t'),
  u('u'),
  v('v'),
  x('x'),
  y('y'),
  z('z'),
  za('za'),
  zb('zb'),
  zc('zc');

  const ShaftDeviation(this.code);

  /// Standard lowercase ISO 286 shaft deviation code (e.g. `'g'`, `'js'`, `'zc'`).
  final String code;

  /// Parses a lowercase ISO 286 shaft deviation letter (case-sensitive per ISO 286).
  static ShaftDeviation? tryParse(String raw) {
    final trimmed = raw.trim();
    for (final value in ShaftDeviation.values) {
      if (value.code == trimmed) {
        return value;
      }
    }
    return null;
  }
}

/// Typed ISO 286 hole tolerance class (e.g. `H7`, `JS6`, `ZC11`).
final class HoleToleranceClass {
  const HoleToleranceClass(this.deviation, this.grade);

  /// Fundamental deviation letter for the hole.
  final HoleDeviation deviation;

  /// Standard IT tolerance grade.
  final ItGrade grade;

  /// Standard ISO designation string (e.g. `'H7'`, `'JS7'`).
  String get designation => '${deviation.code}${grade.code}';

  /// Parses a hole tolerance class string such as `'H7'` or `'JS01'`.
  ///
  /// Enforces uppercase deviation letters per ISO 286-1 (lowercase inputs
  /// belong to shafts and return `null`).
  static HoleToleranceClass? tryParse(String raw) {
    final trimmed = raw.trim();
    final match = _holeClassPattern.firstMatch(trimmed);
    if (match == null) {
      return null;
    }
    final deviation = HoleDeviation.tryParse(match.group(1)!);
    final grade = ItGrade.tryParse(match.group(2)!);
    if (deviation == null || grade == null) {
      return null;
    }
    return HoleToleranceClass(deviation, grade);
  }

  static final RegExp _holeClassPattern = RegExp(r'^([A-Z]{1,2})(\d{1,2})$');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HoleToleranceClass &&
          deviation == other.deviation &&
          grade == other.grade;

  @override
  int get hashCode => Object.hash(deviation, grade);

  @override
  String toString() => designation;
}

/// Typed ISO 286 shaft tolerance class (e.g. `g6`, `js7`, `p6`).
final class ShaftToleranceClass {
  const ShaftToleranceClass(this.deviation, this.grade);

  /// Fundamental deviation letter for the shaft.
  final ShaftDeviation deviation;

  /// Standard IT tolerance grade.
  final ItGrade grade;

  /// Standard ISO designation string (e.g. `'g6'`, `'js7'`).
  String get designation => '${deviation.code}${grade.code}';

  /// Parses a shaft tolerance class string such as `'g6'` or `'js01'`.
  ///
  /// Enforces lowercase deviation letters per ISO 286-1 (uppercase inputs
  /// belong to holes and return `null`).
  static ShaftToleranceClass? tryParse(String raw) {
    final trimmed = raw.trim();
    final match = _shaftClassPattern.firstMatch(trimmed);
    if (match == null) {
      return null;
    }
    final deviation = ShaftDeviation.tryParse(match.group(1)!);
    final grade = ItGrade.tryParse(match.group(2)!);
    if (deviation == null || grade == null) {
      return null;
    }
    return ShaftToleranceClass(deviation, grade);
  }

  static final RegExp _shaftClassPattern = RegExp(r'^([a-z]{1,2})(\d{1,2})$');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShaftToleranceClass &&
          deviation == other.deviation &&
          grade == other.grade;

  @override
  int get hashCode => Object.hash(deviation, grade);

  @override
  String toString() => designation;
}
