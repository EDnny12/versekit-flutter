// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'copilot_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CopilotState implements DiagnosticableTreeMixin {

 String get filter; String get activeName; bool get nameSearchActive; bool get comparisonMode; bool get comparisonResult; String get message; List<Character>? get matches; int get surfaceRevision; bool get publicResults; bool get loading; String? get summary; String? get localSearchSource; List<Character>? get comparisonFirst; List<Character>? get comparisonSecond; int? get firstChoice; int? get secondChoice; bool get comparisonPublic; String? get assistantExplanation;
/// Create a copy of CopilotState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CopilotStateCopyWith<CopilotState> get copyWith => _$CopilotStateCopyWithImpl<CopilotState>(this as CopilotState, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  final _this = this as CopilotState;
  properties
    ..add(DiagnosticsProperty('type', 'CopilotState'))
    ..add(DiagnosticsProperty('filter', _this.filter))..add(DiagnosticsProperty('activeName', _this.activeName))..add(DiagnosticsProperty('nameSearchActive', _this.nameSearchActive))..add(DiagnosticsProperty('comparisonMode', _this.comparisonMode))..add(DiagnosticsProperty('comparisonResult', _this.comparisonResult))..add(DiagnosticsProperty('message', _this.message))..add(DiagnosticsProperty('matches', _this.matches))..add(DiagnosticsProperty('surfaceRevision', _this.surfaceRevision))..add(DiagnosticsProperty('publicResults', _this.publicResults))..add(DiagnosticsProperty('loading', _this.loading))..add(DiagnosticsProperty('summary', _this.summary))..add(DiagnosticsProperty('localSearchSource', _this.localSearchSource))..add(DiagnosticsProperty('comparisonFirst', _this.comparisonFirst))..add(DiagnosticsProperty('comparisonSecond', _this.comparisonSecond))..add(DiagnosticsProperty('firstChoice', _this.firstChoice))..add(DiagnosticsProperty('secondChoice', _this.secondChoice))..add(DiagnosticsProperty('comparisonPublic', _this.comparisonPublic))..add(DiagnosticsProperty('assistantExplanation', _this.assistantExplanation));
}

@override
bool operator ==(Object other) {
  final _this = this as CopilotState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CopilotState&&(identical(other.filter, _this.filter) || other.filter == _this.filter)&&(identical(other.activeName, _this.activeName) || other.activeName == _this.activeName)&&(identical(other.nameSearchActive, _this.nameSearchActive) || other.nameSearchActive == _this.nameSearchActive)&&(identical(other.comparisonMode, _this.comparisonMode) || other.comparisonMode == _this.comparisonMode)&&(identical(other.comparisonResult, _this.comparisonResult) || other.comparisonResult == _this.comparisonResult)&&(identical(other.message, _this.message) || other.message == _this.message)&&const DeepCollectionEquality().equals(other.matches, _this.matches)&&(identical(other.surfaceRevision, _this.surfaceRevision) || other.surfaceRevision == _this.surfaceRevision)&&(identical(other.publicResults, _this.publicResults) || other.publicResults == _this.publicResults)&&(identical(other.loading, _this.loading) || other.loading == _this.loading)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.localSearchSource, _this.localSearchSource) || other.localSearchSource == _this.localSearchSource)&&const DeepCollectionEquality().equals(other.comparisonFirst, _this.comparisonFirst)&&const DeepCollectionEquality().equals(other.comparisonSecond, _this.comparisonSecond)&&(identical(other.firstChoice, _this.firstChoice) || other.firstChoice == _this.firstChoice)&&(identical(other.secondChoice, _this.secondChoice) || other.secondChoice == _this.secondChoice)&&(identical(other.comparisonPublic, _this.comparisonPublic) || other.comparisonPublic == _this.comparisonPublic)&&(identical(other.assistantExplanation, _this.assistantExplanation) || other.assistantExplanation == _this.assistantExplanation));
}


@override
int get hashCode {
  final _this = this as CopilotState;
  return Object.hash(runtimeType,_this.filter,_this.activeName,_this.nameSearchActive,_this.comparisonMode,_this.comparisonResult,_this.message,const DeepCollectionEquality().hash(_this.matches),_this.surfaceRevision,_this.publicResults,_this.loading,_this.summary,_this.localSearchSource,const DeepCollectionEquality().hash(_this.comparisonFirst),const DeepCollectionEquality().hash(_this.comparisonSecond),_this.firstChoice,_this.secondChoice,_this.comparisonPublic,_this.assistantExplanation);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  final _this = this as CopilotState;
  return 'CopilotState(filter: ${_this.filter}, activeName: ${_this.activeName}, nameSearchActive: ${_this.nameSearchActive}, comparisonMode: ${_this.comparisonMode}, comparisonResult: ${_this.comparisonResult}, message: ${_this.message}, matches: ${_this.matches}, surfaceRevision: ${_this.surfaceRevision}, publicResults: ${_this.publicResults}, loading: ${_this.loading}, summary: ${_this.summary}, localSearchSource: ${_this.localSearchSource}, comparisonFirst: ${_this.comparisonFirst}, comparisonSecond: ${_this.comparisonSecond}, firstChoice: ${_this.firstChoice}, secondChoice: ${_this.secondChoice}, comparisonPublic: ${_this.comparisonPublic}, assistantExplanation: ${_this.assistantExplanation})';
}


}

/// @nodoc
abstract mixin class $CopilotStateCopyWith<$Res>  {
  factory $CopilotStateCopyWith(CopilotState value, $Res Function(CopilotState) _then) = _$CopilotStateCopyWithImpl;
@useResult
$Res call({
 String filter, String activeName, bool nameSearchActive, bool comparisonMode, bool comparisonResult, String message, List<Character>? matches, int surfaceRevision, bool publicResults, bool loading, String? summary, String? localSearchSource, List<Character>? comparisonFirst, List<Character>? comparisonSecond, int? firstChoice, int? secondChoice, bool comparisonPublic, String? assistantExplanation
});




}
/// @nodoc
class _$CopilotStateCopyWithImpl<$Res>
    implements $CopilotStateCopyWith<$Res> {
  _$CopilotStateCopyWithImpl(this._self, this._then);

  final CopilotState _self;
  final $Res Function(CopilotState) _then;

/// Create a copy of CopilotState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? filter = null,Object? activeName = null,Object? nameSearchActive = null,Object? comparisonMode = null,Object? comparisonResult = null,Object? message = null,Object? matches = freezed,Object? surfaceRevision = null,Object? publicResults = null,Object? loading = null,Object? summary = freezed,Object? localSearchSource = freezed,Object? comparisonFirst = freezed,Object? comparisonSecond = freezed,Object? firstChoice = freezed,Object? secondChoice = freezed,Object? comparisonPublic = null,Object? assistantExplanation = freezed,}) {
  return _then(CopilotState(
filter: null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as String,activeName: null == activeName ? _self.activeName : activeName // ignore: cast_nullable_to_non_nullable
as String,nameSearchActive: null == nameSearchActive ? _self.nameSearchActive : nameSearchActive // ignore: cast_nullable_to_non_nullable
as bool,comparisonMode: null == comparisonMode ? _self.comparisonMode : comparisonMode // ignore: cast_nullable_to_non_nullable
as bool,comparisonResult: null == comparisonResult ? _self.comparisonResult : comparisonResult // ignore: cast_nullable_to_non_nullable
as bool,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,matches: freezed == matches ? _self.matches : matches // ignore: cast_nullable_to_non_nullable
as List<Character>?,surfaceRevision: null == surfaceRevision ? _self.surfaceRevision : surfaceRevision // ignore: cast_nullable_to_non_nullable
as int,publicResults: null == publicResults ? _self.publicResults : publicResults // ignore: cast_nullable_to_non_nullable
as bool,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,localSearchSource: freezed == localSearchSource ? _self.localSearchSource : localSearchSource // ignore: cast_nullable_to_non_nullable
as String?,comparisonFirst: freezed == comparisonFirst ? _self.comparisonFirst : comparisonFirst // ignore: cast_nullable_to_non_nullable
as List<Character>?,comparisonSecond: freezed == comparisonSecond ? _self.comparisonSecond : comparisonSecond // ignore: cast_nullable_to_non_nullable
as List<Character>?,firstChoice: freezed == firstChoice ? _self.firstChoice : firstChoice // ignore: cast_nullable_to_non_nullable
as int?,secondChoice: freezed == secondChoice ? _self.secondChoice : secondChoice // ignore: cast_nullable_to_non_nullable
as int?,comparisonPublic: null == comparisonPublic ? _self.comparisonPublic : comparisonPublic // ignore: cast_nullable_to_non_nullable
as bool,assistantExplanation: freezed == assistantExplanation ? _self.assistantExplanation : assistantExplanation // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CopilotState].
extension CopilotStatePatterns on CopilotState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CopilotState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CopilotState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CopilotState value)  $default,){
final _that = this;
switch (_that) {
case _CopilotState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CopilotState value)?  $default,){
final _that = this;
switch (_that) {
case _CopilotState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String filter,  String activeName,  bool nameSearchActive,  bool comparisonMode,  bool comparisonResult,  String message,  List<Character>? matches,  int surfaceRevision,  bool publicResults,  bool loading,  String? summary,  String? localSearchSource,  List<Character>? comparisonFirst,  List<Character>? comparisonSecond,  int? firstChoice,  int? secondChoice,  bool comparisonPublic,  String? assistantExplanation)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CopilotState() when $default != null:
return $default(_that.filter,_that.activeName,_that.nameSearchActive,_that.comparisonMode,_that.comparisonResult,_that.message,_that.matches,_that.surfaceRevision,_that.publicResults,_that.loading,_that.summary,_that.localSearchSource,_that.comparisonFirst,_that.comparisonSecond,_that.firstChoice,_that.secondChoice,_that.comparisonPublic,_that.assistantExplanation);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String filter,  String activeName,  bool nameSearchActive,  bool comparisonMode,  bool comparisonResult,  String message,  List<Character>? matches,  int surfaceRevision,  bool publicResults,  bool loading,  String? summary,  String? localSearchSource,  List<Character>? comparisonFirst,  List<Character>? comparisonSecond,  int? firstChoice,  int? secondChoice,  bool comparisonPublic,  String? assistantExplanation)  $default,) {final _that = this;
switch (_that) {
case _CopilotState():
return $default(_that.filter,_that.activeName,_that.nameSearchActive,_that.comparisonMode,_that.comparisonResult,_that.message,_that.matches,_that.surfaceRevision,_that.publicResults,_that.loading,_that.summary,_that.localSearchSource,_that.comparisonFirst,_that.comparisonSecond,_that.firstChoice,_that.secondChoice,_that.comparisonPublic,_that.assistantExplanation);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String filter,  String activeName,  bool nameSearchActive,  bool comparisonMode,  bool comparisonResult,  String message,  List<Character>? matches,  int surfaceRevision,  bool publicResults,  bool loading,  String? summary,  String? localSearchSource,  List<Character>? comparisonFirst,  List<Character>? comparisonSecond,  int? firstChoice,  int? secondChoice,  bool comparisonPublic,  String? assistantExplanation)?  $default,) {final _that = this;
switch (_that) {
case _CopilotState() when $default != null:
return $default(_that.filter,_that.activeName,_that.nameSearchActive,_that.comparisonMode,_that.comparisonResult,_that.message,_that.matches,_that.surfaceRevision,_that.publicResults,_that.loading,_that.summary,_that.localSearchSource,_that.comparisonFirst,_that.comparisonSecond,_that.firstChoice,_that.secondChoice,_that.comparisonPublic,_that.assistantExplanation);case _:
  return null;

}
}

}

/// @nodoc


class _CopilotState with DiagnosticableTreeMixin implements CopilotState {
  const _CopilotState({this.filter = '', this.activeName = '', this.nameSearchActive = false, this.comparisonMode = false, this.comparisonResult = false, this.message = 'Escribe un nombre para buscar en tus expedientes.',  List<Character>? matches, this.surfaceRevision = 0, this.publicResults = false, this.loading = false, this.summary, this.localSearchSource,  List<Character>? comparisonFirst,  List<Character>? comparisonSecond, this.firstChoice, this.secondChoice, this.comparisonPublic = false, this.assistantExplanation}): _matches = matches,_comparisonFirst = comparisonFirst,_comparisonSecond = comparisonSecond;
  

@override@JsonKey() final  String filter;
@override@JsonKey() final  String activeName;
@override@JsonKey() final  bool nameSearchActive;
@override@JsonKey() final  bool comparisonMode;
@override@JsonKey() final  bool comparisonResult;
@override@JsonKey() final  String message;
 final  List<Character>? _matches;
@override List<Character>? get matches {
  final value = _matches;
  if (value == null) return null;
  if (_matches is EqualUnmodifiableListView) return _matches;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey() final  int surfaceRevision;
@override@JsonKey() final  bool publicResults;
@override@JsonKey() final  bool loading;
@override final  String? summary;
@override final  String? localSearchSource;
 final  List<Character>? _comparisonFirst;
@override List<Character>? get comparisonFirst {
  final value = _comparisonFirst;
  if (value == null) return null;
  if (_comparisonFirst is EqualUnmodifiableListView) return _comparisonFirst;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<Character>? _comparisonSecond;
@override List<Character>? get comparisonSecond {
  final value = _comparisonSecond;
  if (value == null) return null;
  if (_comparisonSecond is EqualUnmodifiableListView) return _comparisonSecond;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  int? firstChoice;
@override final  int? secondChoice;
@override@JsonKey() final  bool comparisonPublic;
@override final  String? assistantExplanation;

/// Create a copy of CopilotState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CopilotStateCopyWith<_CopilotState> get copyWith => __$CopilotStateCopyWithImpl<_CopilotState>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'CopilotState'))
    ..add(DiagnosticsProperty('filter', filter))..add(DiagnosticsProperty('activeName', activeName))..add(DiagnosticsProperty('nameSearchActive', nameSearchActive))..add(DiagnosticsProperty('comparisonMode', comparisonMode))..add(DiagnosticsProperty('comparisonResult', comparisonResult))..add(DiagnosticsProperty('message', message))..add(DiagnosticsProperty('matches', matches))..add(DiagnosticsProperty('surfaceRevision', surfaceRevision))..add(DiagnosticsProperty('publicResults', publicResults))..add(DiagnosticsProperty('loading', loading))..add(DiagnosticsProperty('summary', summary))..add(DiagnosticsProperty('localSearchSource', localSearchSource))..add(DiagnosticsProperty('comparisonFirst', comparisonFirst))..add(DiagnosticsProperty('comparisonSecond', comparisonSecond))..add(DiagnosticsProperty('firstChoice', firstChoice))..add(DiagnosticsProperty('secondChoice', secondChoice))..add(DiagnosticsProperty('comparisonPublic', comparisonPublic))..add(DiagnosticsProperty('assistantExplanation', assistantExplanation));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CopilotState&&(identical(other.filter, filter) || other.filter == filter)&&(identical(other.activeName, activeName) || other.activeName == activeName)&&(identical(other.nameSearchActive, nameSearchActive) || other.nameSearchActive == nameSearchActive)&&(identical(other.comparisonMode, comparisonMode) || other.comparisonMode == comparisonMode)&&(identical(other.comparisonResult, comparisonResult) || other.comparisonResult == comparisonResult)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other.matches, _matches)&&(identical(other.surfaceRevision, surfaceRevision) || other.surfaceRevision == surfaceRevision)&&(identical(other.publicResults, publicResults) || other.publicResults == publicResults)&&(identical(other.loading, loading) || other.loading == loading)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.localSearchSource, localSearchSource) || other.localSearchSource == localSearchSource)&&const DeepCollectionEquality().equals(other.comparisonFirst, _comparisonFirst)&&const DeepCollectionEquality().equals(other.comparisonSecond, _comparisonSecond)&&(identical(other.firstChoice, firstChoice) || other.firstChoice == firstChoice)&&(identical(other.secondChoice, secondChoice) || other.secondChoice == secondChoice)&&(identical(other.comparisonPublic, comparisonPublic) || other.comparisonPublic == comparisonPublic)&&(identical(other.assistantExplanation, assistantExplanation) || other.assistantExplanation == assistantExplanation));
}


@override
int get hashCode {
    return Object.hash(runtimeType,filter,activeName,nameSearchActive,comparisonMode,comparisonResult,message,const DeepCollectionEquality().hash(_matches),surfaceRevision,publicResults,loading,summary,localSearchSource,const DeepCollectionEquality().hash(_comparisonFirst),const DeepCollectionEquality().hash(_comparisonSecond),firstChoice,secondChoice,comparisonPublic,assistantExplanation);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'CopilotState(filter: $filter, activeName: $activeName, nameSearchActive: $nameSearchActive, comparisonMode: $comparisonMode, comparisonResult: $comparisonResult, message: $message, matches: $matches, surfaceRevision: $surfaceRevision, publicResults: $publicResults, loading: $loading, summary: $summary, localSearchSource: $localSearchSource, comparisonFirst: $comparisonFirst, comparisonSecond: $comparisonSecond, firstChoice: $firstChoice, secondChoice: $secondChoice, comparisonPublic: $comparisonPublic, assistantExplanation: $assistantExplanation)';
}


}

/// @nodoc
abstract mixin class _$CopilotStateCopyWith<$Res> implements $CopilotStateCopyWith<$Res> {
  factory _$CopilotStateCopyWith(_CopilotState value, $Res Function(_CopilotState) _then) = __$CopilotStateCopyWithImpl;
@override @useResult
$Res call({
 String filter, String activeName, bool nameSearchActive, bool comparisonMode, bool comparisonResult, String message, List<Character>? matches, int surfaceRevision, bool publicResults, bool loading, String? summary, String? localSearchSource, List<Character>? comparisonFirst, List<Character>? comparisonSecond, int? firstChoice, int? secondChoice, bool comparisonPublic, String? assistantExplanation
});




}
/// @nodoc
class __$CopilotStateCopyWithImpl<$Res>
    implements _$CopilotStateCopyWith<$Res> {
  __$CopilotStateCopyWithImpl(this._self, this._then);

  final _CopilotState _self;
  final $Res Function(_CopilotState) _then;

/// Create a copy of CopilotState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? filter = null,Object? activeName = null,Object? nameSearchActive = null,Object? comparisonMode = null,Object? comparisonResult = null,Object? message = null,Object? matches = freezed,Object? surfaceRevision = null,Object? publicResults = null,Object? loading = null,Object? summary = freezed,Object? localSearchSource = freezed,Object? comparisonFirst = freezed,Object? comparisonSecond = freezed,Object? firstChoice = freezed,Object? secondChoice = freezed,Object? comparisonPublic = null,Object? assistantExplanation = freezed,}) {
  return _then(_CopilotState(
filter: null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as String,activeName: null == activeName ? _self.activeName : activeName // ignore: cast_nullable_to_non_nullable
as String,nameSearchActive: null == nameSearchActive ? _self.nameSearchActive : nameSearchActive // ignore: cast_nullable_to_non_nullable
as bool,comparisonMode: null == comparisonMode ? _self.comparisonMode : comparisonMode // ignore: cast_nullable_to_non_nullable
as bool,comparisonResult: null == comparisonResult ? _self.comparisonResult : comparisonResult // ignore: cast_nullable_to_non_nullable
as bool,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,matches: freezed == matches ? _self._matches : matches // ignore: cast_nullable_to_non_nullable
as List<Character>?,surfaceRevision: null == surfaceRevision ? _self.surfaceRevision : surfaceRevision // ignore: cast_nullable_to_non_nullable
as int,publicResults: null == publicResults ? _self.publicResults : publicResults // ignore: cast_nullable_to_non_nullable
as bool,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,localSearchSource: freezed == localSearchSource ? _self.localSearchSource : localSearchSource // ignore: cast_nullable_to_non_nullable
as String?,comparisonFirst: freezed == comparisonFirst ? _self._comparisonFirst : comparisonFirst // ignore: cast_nullable_to_non_nullable
as List<Character>?,comparisonSecond: freezed == comparisonSecond ? _self._comparisonSecond : comparisonSecond // ignore: cast_nullable_to_non_nullable
as List<Character>?,firstChoice: freezed == firstChoice ? _self.firstChoice : firstChoice // ignore: cast_nullable_to_non_nullable
as int?,secondChoice: freezed == secondChoice ? _self.secondChoice : secondChoice // ignore: cast_nullable_to_non_nullable
as int?,comparisonPublic: null == comparisonPublic ? _self.comparisonPublic : comparisonPublic // ignore: cast_nullable_to_non_nullable
as bool,assistantExplanation: freezed == assistantExplanation ? _self.assistantExplanation : assistantExplanation // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
