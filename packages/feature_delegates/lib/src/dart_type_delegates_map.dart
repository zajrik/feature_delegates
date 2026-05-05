import 'package:analyzer/dart/element/type.dart';
import 'package:feature_delegates/annotations.dart';
import 'package:feature_delegates/src/delegates_annotation_info.dart';

/// Maps [DartType] objects to lists of [DelegatesAnnotationInfo] objects.
///
/// This pairing represents an interface type to be implemented for a class,
/// mapped to all [Delegates] annotations that class has for that type.
///
/// More than one [Delegates] annotation per type is an error. A class cannot
/// delegate the same interface to more than one field.
typedef DartTypeDelegatesMap = Map<DartType, List<DelegatesAnnotationInfo>>;
