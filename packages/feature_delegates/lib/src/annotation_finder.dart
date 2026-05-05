import 'package:analyzer/dart/element/element.dart';

/// Utility class to facilitate locating annotations from the given library (by
/// library package path) on a given [Element].
///
/// ```dart
/// final annotationFinder = AnnotationFinder('package:feature_delegates/annotations.dart');
/// final delegatesAnnotation = annotationFinder.find<Delegates>(someElement);
/// ```
class AnnotationFinder {
  const AnnotationFinder(this._libraryIdentifier);

  final String _libraryIdentifier;

  /// Finds and returns an [ElementAnnotation] of type [T] that is attached to
  /// the given [element].
  ElementAnnotation? find<T>(Element element) {
    for (final annotation in element.metadata.annotations) {
      final Element? annotationElement = annotation.element;
      if (annotationElement == null) continue;

      final LibraryElement? annotationLib = annotationElement.library;
      if (annotationLib == null) continue;

      final String libIdent = annotationLib.identifier;
      final String annotationName = annotationElement.displayName;
      final bool isDesiredAnnotation =
          libIdent == _libraryIdentifier && annotationName == (T).toString();

      if (isDesiredAnnotation) return annotation;
    }

    return null;
  }
}
