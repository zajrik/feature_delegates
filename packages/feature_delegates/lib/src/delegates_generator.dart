import 'dart:async';

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:feature_delegates/annotations.dart';
import 'package:feature_delegates/src/utils.dart';
import 'package:source_gen/source_gen.dart';

const String annotationsLibIdent = 'package:feature_delegates/annotations.dart';
final String delegatesTypeIdent = (Delegates).toString();

extension type DelegatesAnnotation._((ClassElement, Element, DartType) self) {
  const DelegatesAnnotation(ClassElement $1, Element $2, DartType $3) : self = ($1, $2, $3);

  ClassElement get classElement => self.$1;
  Element get annotatedField => self.$2;
  DartType get delegatedType => self.$3;
}

typedef DartTypeDelegates = Map<DartType, List<DelegatesAnnotation>>;

class DelegatesGenerator extends Generator {
  @override
  FutureOr<String> generate(LibraryReader library, BuildStep buildStep) {
    final StringBuffer output = StringBuffer();
    final List<DelegatesAnnotation> annotations = [];

    // Iterate over classes in library, find Delegates annotations
    for (final classElement in library.classes) {
      // Check class fields for Delegates annotations
      for (final field in classElement.fields) {
        final ElementAnnotation? annotation = findDelegatesAnnotation(field);
        final DartObject? typeObj = getDelegatedType(annotation);
        final DartType? type = typeObj?.toTypeValue();
        if (type == null) continue;

        annotations.add(DelegatesAnnotation(classElement, field, type));
      }

      // Check class getters for Delegates annotations
      for (final getter in classElement.getters) {
        final ElementAnnotation? annotation = findDelegatesAnnotation(getter);
        final DartObject? typeObj = getDelegatedType(annotation);
        final DartType? type = typeObj?.toTypeValue();
        if (type == null) continue;

        annotations.add(DelegatesAnnotation(classElement, getter, type));
      }
    }

    // {
    //   ClassElement: {
    //     DartType: [
    //       DelegatesAnnotationRecord,
    //       ...
    //     ]
    //   }
    // }
    final Map<ClassElement, DartTypeDelegates> groupedAnnotations = annotations
        .groupBy((it) => it.classElement)
        .map((k, v) => .new(k, v.groupBy((it) => it.delegatedType)));

    for (final (classElement, typeMap) in groupedAnnotations.pairs) {
      output.writeln('augment class ${classElement.displayName} {');

      for (final (typeElement, annotations) in typeMap.pairs) {
        // A class can only have a single Delegates annotation for a given delegated type
        if (annotations.length > 1) {
          throw InvalidGenerationSourceError(
            '$classElement contains multiple delegates for $typeElement. '
            'Only one (1) delegate field may be declared per type, per class.',
          );
        }

        final DelegatesAnnotation annotation = annotations.first;
        final DartType delegatedType = annotation.delegatedType;

        // InterfaceType indicates a class with features/members we can delegate
        if (delegatedType is! InterfaceType) continue;

        final String delegatingClassName = annotation.classElement.displayName;
        final String delegatingFieldName = annotation.annotatedField.displayName;

        output.writeln(
          '  // Delegating $delegatedType features to $delegatingClassName.$delegatingFieldName',
        );

        // Add delegated getters
        for (final getter in delegatedType.element.getters) {
          output.writeln('  $getter => $delegatingFieldName.${getter.displayName};');
        }

        // Add delegated methods
        for (final method in delegatedType.element.methods) {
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

  /// Iterates over annotations for the given field, returning the [ElementAnnotation]
  /// reprsenting the [Delegates] annotation.
  ///
  /// Returns null if no [Delegates] annotation is found.
  ElementAnnotation? findDelegatesAnnotation(Element field) {
    for (final annotation in field.metadata.annotations) {
      final Element? element = annotation.element;
      if (element == null) continue;

      final LibraryElement? library = element.library;
      if (library == null) continue;

      final String libIdent = library.identifier;
      final String annotationName = element.displayName;
      final bool isDelegatesAnnotation =
          libIdent == annotationsLibIdent && annotationName == delegatesTypeIdent;

      if (isDelegatesAnnotation) return annotation;
    }

    return null;
  }

  /// Gets the type delegated by the given [delegatesAnnotation].
  DartObject? getDelegatedType(ElementAnnotation? delegatesAnnotation) =>
      delegatesAnnotation?.computeConstantValue()?.getField('delegatedType');

  /// Returns the given formal parameter as a string.
  ///
  /// Named parameters will be named to match.
  String stringifyFormalParam(FormalParameterElement param) => switch (param) {
    FormalParameterElement(:final displayName, isNamed: true) => '$displayName: $displayName',
    FormalParameterElement(:final displayName) => '$displayName',
  };
}
