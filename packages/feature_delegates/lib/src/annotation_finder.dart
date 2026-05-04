import 'package:analyzer/dart/element/element.dart';

class AnnotationFinder {
  const AnnotationFinder(this._libraryIdentifier);

  final String _libraryIdentifier;

  ElementAnnotationFinder element(Element e) => .new(_libraryIdentifier, e);
  AnnotationFinderDelegate<T> find<T>() => AnnotationFinderDelegate<T>();
}

class AnnotationFinderDelegate<T> {
  ElementAnnotation? forElement(Element element) {
    
  }
}

class ElementAnnotationFinder {
  const ElementAnnotationFinder(this._libraryIdentifier, this._element);

  final String _libraryIdentifier;
  final Element _element;

  ElementAnnotation? find<T>() {
    for (final annotation in _element.metadata.annotations) {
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
