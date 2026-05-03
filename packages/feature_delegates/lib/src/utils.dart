import 'package:analyzer/dart/analysis/analysis_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/element/element.dart';

/// Returns the given code string with all lines commented out.
String commentOut(String code) => code.split('\n').map((it) => '// $it').join('\n');

extension IterableExt<T> on Iterable<T> {
  /// Returns a Map mapping values returned by [key] to lists of all [T] values
  /// from this iterable for which [key] returns that value.
  Map<U, List<T>> groupBy<U extends Object>(U Function(T) key) =>
      fold({}, (acc, e) => acc.also((it) => (it[key(e)] ??= []).add(e)));

  /// Returns whether this iterable contains any item from [other].
  bool containsAnyOf(Iterable<T> other) => other.any(contains);

  /// Returns whether any item in this iterable is of type [U].
  bool anyIsT<U extends T>() => any((it) => it is U);
}

extension KtLikeScopeFns<T extends Object> on T {
  /// Calls [fn] with `this` as its argument and returns the result.
  U let<U>(U Function(T) fn) => fn(this);

  /// Calls [fn] with `this` as its argument and returns `this`.
  T also(void Function(T) fn) {
    fn(this);
    return this;
  }
}

extension MapEntryIterableExt<K, V> on Iterable<MapEntry<K, V>> {
  /// Convert this iterable of map entries into a map.
  Map<K, V> toMap() => Map.fromEntries(this);

  /// Convert this iterable of map entries into an iterable of `(K, V)` record pairs.
  Iterable<(K, V)> toPairs() => map((it) => (it.key, it.value));
}

extension MapExt<K, V> on Map<K, V> {
  /// The map entries of this [Map] as `(K, V)` record pairs.
  Iterable<(K, V)> get pairs => entries.toPairs();
}

extension RecordPairIterableExt<K, V> on Iterable<(K, V)> {
  /// Convert this iterable of key/value record pairs into a map.
  Map<K, V> toMap() => {for (final it in this) it.$1: it.$2};
}

Future<LibraryElement?> getLibraryElement(String libraryPath) async {
  final AnalysisContextCollection collection = .new(includedPaths: [libraryPath]);
  final AnalysisContext context = collection.contextFor(libraryPath);
  final AnalysisSession session = context.currentSession;

  final SomeResolvedLibraryResult result = await session.getResolvedLibrary(libraryPath);

  return switch (result) {
    final LibraryElement library => library,
    _ => null,
  };
}
