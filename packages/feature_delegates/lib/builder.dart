library;

import 'package:build/build.dart';
import 'package:feature_delegates/src/delegates_generator.dart';
import 'package:source_gen/source_gen.dart';

Builder delegatesBuilder(BuilderOptions options) => SharedPartBuilder(
  [DelegatesGenerator()],
  'delegates',
  // Disable formatting delegate augments because formatter breaks on augment keyword
  formatOutput: (code, _) => '// dart format off\n$code\n// dart format on',
);
