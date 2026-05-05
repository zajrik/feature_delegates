import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:feature_delegates/annotations.dart';
import 'package:source_gen/source_gen.dart';

/// Holds the information needed to generate an interface implementation for a class
/// by delegating features of the interface type to a class property of the same type.
///
/// Gathered from class field/getter elements annotated with [Delegates].
extension type DelegatesAnnotationInfo._((ClassElement, Element, DartType) self) {
  const DelegatesAnnotationInfo(
    ClassElement delegatingClass,
    Element delegatingField,
    DartType delegatedType,
  ) : self = (delegatingClass, delegatingField, delegatedType);

  /// The [ClassElement] of the class that is implementing an interface via [Delegates].
  ClassElement get delegatingClass => self.$1;

  /// The class field/getter annotated with [Delegates].
  Element get delegatingField => self.$2;

  /// The interface type being delegated.
  DartType get delegatedType => self.$3;

  /// Throws if this [Delegates] annotation is not valid.
  void validate() {
    final Element? delegatedTypeElement = delegatedType.element;

    if (delegatedTypeElement == null) {
      throw InvalidGenerationSourceError('Failed to get element for type $delegatedType');
    }

    if (delegatedTypeElement is ClassElement) {
      final List<bool> invalidConditions = [
        !delegatedTypeElement.isImplementableOutside,
        delegatedTypeElement.isBase,
        delegatedTypeElement.isFinal,
        delegatedTypeElement.isSealed,
      ];

      if (invalidConditions.any((it) => it == true)) {
        throw InvalidGenerationSourceError(
          'Type ${delegatedTypeElement.displayName} cannot be delegated because '
          'it is base, final, sealed, or is otherwise not implementable.',
        );
      }
    }
  }
}
