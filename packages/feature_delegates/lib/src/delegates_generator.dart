import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:feature_delegates/annotations.dart';
import 'package:feature_delegates/src/utils.dart';
import 'package:source_gen/source_gen.dart';

const String annotationsLibPath = 'package:feature_delegates/annotations.dart';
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
  FutureOr<String> generate(LibraryReader library, BuildStep buildStep) async {
    final LibraryElement? annotationsLibrary = await getLibraryElement(annotationsLibPath);

    if (annotationsLibrary == null) {
      throw InvalidGenerationSourceError('Failed to load Delegates annotation library.');
    }

    final StringBuffer output = StringBuffer();
    final List<DelegatesAnnotation> annotations = [];

    // Iterate over classes in library, find Delegates annotations
    for (final classElement in library.classes) {
      final Iterable<Element> fieldElements = classElement.fields;
      final Iterable<Element> getterElements = classElement.getters;
      final Iterable<Element> annotatableMembers = fieldElements.followedBy(getterElements);

      // Find class members annotated with Delegates annotation
      for (final member in annotatableMembers) {
        // final ElementAnnotation? annotation = findDelegatesAnnotation(member);
        final ElementAnnotation? annotation = findAnnotation<Delegates>(
          member,
          annotationsLibPath,
        );
        final DartType? type = getDelegatedType(annotation);
        if (type == null) continue;

        annotations.add(DelegatesAnnotation(classElement, member, type));
      }
    }

    // {
    //   ClassElement: {
    //     DartType: [
    //       DelegatesAnnotation,
    //       ...
    //     ]
    //   }
    // }
    final Map<ClassElement, DartTypeDelegates> groupedAnnotations = annotations
        .groupBy((it) => it.classElement)
        .map((k, v) => .new(k, v.groupBy((it) => it.delegatedType)));

    // Generate delegating class augments for annotated types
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

  // /// Iterates over annotations for the given field, returning the [ElementAnnotation]
  // /// reprsenting the [Delegates] annotation.
  // ///
  // /// Returns null if no [Delegates] annotation is found.
  // ElementAnnotation? findDelegatesAnnotation(Element field) {
  //   for (final annotation in field.metadata.annotations) {
  //     final Element? element = annotation.element;
  //     if (element == null) continue;

  //     final LibraryElement? library = element.library;
  //     if (library == null) continue;

  //     final String libIdent = library.identifier;
  //     final String annotationName = element.displayName;
  //     final bool isDelegatesAnnotation =
  //         libIdent == annotationsLibPath && annotationName == delegatesTypeIdent;

  //     if (isDelegatesAnnotation) return annotation;
  //   }

  //   return null;
  // }

  /// Iterates over annotations for the given element
  ElementAnnotation? findAnnotation<T>(Element field, String libraryPath) {
    // TODO: Update this to accept a LibraryElement instead of a path or maybe make an
    //  AnnotationFinder class to encapsulate the library element.
    for (final annotation in field.metadata.annotations) {
      final Element? element = annotation.element;
      if (element == null) continue;

      final LibraryElement? library = element.library;
      if (library == null) continue;

      final String libIdent = library.identifier;
      final String annotationName = element.displayName;
      final bool isDelegatesAnnotation =
          libIdent == libraryPath && annotationName == (T).toString();

      if (isDelegatesAnnotation) return annotation;
    }

    return null;
  }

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
