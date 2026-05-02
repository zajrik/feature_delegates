// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: lint_a, lint_b

part of 'feature_delegates_test.dart';

// dart format off


// **************************************************************************
// DelegatesGenerator
// **************************************************************************

augment class Foo {
  // Delegating BarLike features to Foo.bar
  int get a => bar.a;
  int get b => bar.b;
  int get c => bar.c;
  T add<T extends num>(T a, {T? b}) => bar.add(a, b: b);
  // Delegating Baz features to Foo._baz
  String get foo => _baz.foo;
  bool get baz => _baz.baz;
}

// dart format on
