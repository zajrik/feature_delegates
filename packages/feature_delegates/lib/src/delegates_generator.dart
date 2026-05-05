import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:feature_delegates/annotations.dart';
import 'package:feature_delegates/src/annotation_finder.dart';
import 'package:feature_delegates/src/dart_type_delegates_map.dart';
import 'package:feature_delegates/src/delegates_annotation_info.dart';
import 'package:feature_delegates/src/utils.dart';
import 'package:source_gen/source_gen.dart';

class DelegatesGenerator extends Generator {
  final AnnotationFinder annotationFinder = .new('package:feature_delegates/annotations.dart');

  @override
  FutureOr<String> generate(LibraryReader library, BuildStep buildStep) async {
    final StringBuffer output = StringBuffer();

    // {
    //   ClassElement: {
    //     DartType: [
    //       DelegatesAnnotation,
    //       ...
    //     ]
    //   }
    // }
    final Map<ClassElement, DartTypeDelegatesMap> delegatingClasses = library.classes
        .expand(findDelegatesForClass)
        .groupBy((it) => it.delegatingClass)
        .map((k, v) => .new(k, v.groupBy((it) => it.delegatedType)));

    // Generate delegating class augments for annotated types
    for (final (delegatingClass, delegatedTypes) in delegatingClasses.pairs) {
      output.writeln('augment class ${delegatingClass.displayName} {');

      for (final (delegatedType, [annotation, ...tail]) in delegatedTypes.pairs) {
        final String delegatingClassName = delegatingClass.displayName;
        final String delegatingFieldName = annotation.delegatingField.displayName;

        // A class can only have a single Delegates annotation for a given delegated type
        if (tail.isNotEmpty) {
          throw InvalidGenerationSourceError(
            'Class $delegatingClassName contains multiple delegates for type $delegatedType. '
            'A type may only be delegated once per class.',
          );
        }

        // InterfaceType indicates a type with features/members we can delegate
        if (delegatedType is! InterfaceType) {
          throw InvalidGenerationSourceError(
            'Type $delegatedType cannot be implemented as an interface. '
            'Only interface types can be delegated.',
          );
        }

        annotation.validate();

        output.writeln(
          '  // Delegating $delegatedType features to $delegatingClassName.$delegatingFieldName',
        );

        // Add delegated getters
        for (final getter in delegatedType.element.getters) {
          if (getter.isStatic || getter.isPrivate) continue;

          // TODO: Check delegating class for existing matching getter. If getter signature matches
          //  we can skip generating the delegating getter since it's overridden by the base getter.
          //  If it doesn't match we need to throw an error because we can't implement the interface.

          output.writeln('  $getter => $delegatingFieldName.${getter.displayName};');
        }

        // Add delegated methods
        for (final method in delegatedType.element.methods) {
          if (method.isStatic || method.isPrivate || method.isOperator) continue;

          // TODO: Check delegating class for existing matching method. If method signature matches
          //  we can skip generating the delegating method since it's overridden by the base method.
          //  If it doesn't match we need to throw an error because we can't implement the interface.

          // TODO: Add support for delegating operators?

          final String methodName = method.displayName;
          final String parameters = method.formalParameters
              .map(stringifyFormalParam)
              .join(', ');

          output.writeln('  $method => $delegatingFieldName.$methodName($parameters);');
        }
      }

      output.writeln('}');
    }

    return output.toString();
  }

  /// Finds all [Delegates] annotations on fields/getters for [classElement].
  List<DelegatesAnnotationInfo> findDelegatesForClass(ClassElement classElement) => [
    for (final element in [...classElement.fields, ...classElement.getters])
      ?switch (getDelegatedType(annotationFinder.find<Delegates>(element))) {
        final DartType type? => DelegatesAnnotationInfo(classElement, element, type),
        _ => null,
      },
  ];

  /// Gets the type delegated by the given [delegatesAnnotation].
  DartType? getDelegatedType(ElementAnnotation? delegatesAnnotation) =>
      delegatesAnnotation?.computeConstantValue()?.getField('delegatedType')?.toTypeValue();

  /// Returns the given formal parameter as a string.
  ///
  /// Named parameters will be named to match.
  String stringifyFormalParam(FormalParameterElement param) => switch (param) {
    FormalParameterElement(:final displayName, isNamed: true) => '$displayName: $displayName',
    FormalParameterElement(:final displayName) => '$displayName',
  };
}
