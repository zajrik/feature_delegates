// Copyright (c) 2018, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:feature_delegates/annotations.dart';

part 'feature_delegates_test.g.dart';

class Foo implements BarLike, Baz {
  const Foo(this.bar, this._baz);

  @Delegates(BarLike)
  final Bar bar;

  @Delegates(Baz)
  final Baz _baz;

  // Baz get oop => _baz;
}

class Bar implements BarLike {
  const Bar(this.a, this.b);

  final int a;
  final int b;

  int get c => b;

  T add<T extends num>(T a, {T? b}) => a + (b ?? 2) as T;
}

abstract interface class BarLike {
  abstract final int a;
  abstract final int b;
  int get c;
  T add<T extends num>(T a, {T? b});
}

class Baz {
  const Baz(this.foo, this.baz);
  final String foo;
  final bool baz;
}

void main() {
  final Foo foo = Foo(Bar(1, 2), Baz('foo', true));
  print(foo.baz);
  print(foo.add(4, b: 25));
}
