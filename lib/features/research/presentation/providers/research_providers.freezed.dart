// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'research_providers.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ResearchState {

 Profile? get profile; List<Dossier> get saved; List<Character> get results; bool get starting; bool get loading; bool get needsInitialSearch; bool get moreLoading; bool get hasNext; bool get error; bool get moreError; Failure? get contextFailure; bool get signingOut; List<int> get dossierWrites; Map<int, Failure> get dossierFailures; int get page; String get query; String get status;
/// Create a copy of ResearchState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ResearchStateCopyWith<ResearchState> get copyWith => _$ResearchStateCopyWithImpl<ResearchState>(this as ResearchState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ResearchState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ResearchState&&(identical(other.profile, _this.profile) || other.profile == _this.profile)&&const DeepCollectionEquality().equals(other.saved, _this.saved)&&const DeepCollectionEquality().equals(other.results, _this.results)&&(identical(other.starting, _this.starting) || other.starting == _this.starting)&&(identical(other.loading, _this.loading) || other.loading == _this.loading)&&(identical(other.needsInitialSearch, _this.needsInitialSearch) || other.needsInitialSearch == _this.needsInitialSearch)&&(identical(other.moreLoading, _this.moreLoading) || other.moreLoading == _this.moreLoading)&&(identical(other.hasNext, _this.hasNext) || other.hasNext == _this.hasNext)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.moreError, _this.moreError) || other.moreError == _this.moreError)&&(identical(other.contextFailure, _this.contextFailure) || other.contextFailure == _this.contextFailure)&&(identical(other.signingOut, _this.signingOut) || other.signingOut == _this.signingOut)&&const DeepCollectionEquality().equals(other.dossierWrites, _this.dossierWrites)&&const DeepCollectionEquality().equals(other.dossierFailures, _this.dossierFailures)&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.status, _this.status) || other.status == _this.status));
}


@override
int get hashCode {
  final _this = this as ResearchState;
  return Object.hash(runtimeType,_this.profile,const DeepCollectionEquality().hash(_this.saved),const DeepCollectionEquality().hash(_this.results),_this.starting,_this.loading,_this.needsInitialSearch,_this.moreLoading,_this.hasNext,_this.error,_this.moreError,_this.contextFailure,_this.signingOut,const DeepCollectionEquality().hash(_this.dossierWrites),const DeepCollectionEquality().hash(_this.dossierFailures),_this.page,_this.query,_this.status);
}

@override
String toString() {
  final _this = this as ResearchState;
  return 'ResearchState(profile: ${_this.profile}, saved: ${_this.saved}, results: ${_this.results}, starting: ${_this.starting}, loading: ${_this.loading}, needsInitialSearch: ${_this.needsInitialSearch}, moreLoading: ${_this.moreLoading}, hasNext: ${_this.hasNext}, error: ${_this.error}, moreError: ${_this.moreError}, contextFailure: ${_this.contextFailure}, signingOut: ${_this.signingOut}, dossierWrites: ${_this.dossierWrites}, dossierFailures: ${_this.dossierFailures}, page: ${_this.page}, query: ${_this.query}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $ResearchStateCopyWith<$Res>  {
  factory $ResearchStateCopyWith(ResearchState value, $Res Function(ResearchState) _then) = _$ResearchStateCopyWithImpl;
@useResult
$Res call({
 Profile? profile, List<Dossier> saved, List<Character> results, bool starting, bool loading, bool needsInitialSearch, bool moreLoading, bool hasNext, bool error, bool moreError, Failure? contextFailure, bool signingOut, List<int> dossierWrites, Map<int, Failure> dossierFailures, int page, String query, String status
});


$ProfileCopyWith<$Res>? get profile;

}
/// @nodoc
class _$ResearchStateCopyWithImpl<$Res>
    implements $ResearchStateCopyWith<$Res> {
  _$ResearchStateCopyWithImpl(this._self, this._then);

  final ResearchState _self;
  final $Res Function(ResearchState) _then;

/// Create a copy of ResearchState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profile = freezed,Object? saved = null,Object? results = null,Object? starting = null,Object? loading = null,Object? needsInitialSearch = null,Object? moreLoading = null,Object? hasNext = null,Object? error = null,Object? moreError = null,Object? contextFailure = freezed,Object? signingOut = null,Object? dossierWrites = null,Object? dossierFailures = null,Object? page = null,Object? query = null,Object? status = null,}) {
  return _then(ResearchState(
profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as Profile?,saved: null == saved ? _self.saved : saved // ignore: cast_nullable_to_non_nullable
as List<Dossier>,results: null == results ? _self.results : results // ignore: cast_nullable_to_non_nullable
as List<Character>,starting: null == starting ? _self.starting : starting // ignore: cast_nullable_to_non_nullable
as bool,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,needsInitialSearch: null == needsInitialSearch ? _self.needsInitialSearch : needsInitialSearch // ignore: cast_nullable_to_non_nullable
as bool,moreLoading: null == moreLoading ? _self.moreLoading : moreLoading // ignore: cast_nullable_to_non_nullable
as bool,hasNext: null == hasNext ? _self.hasNext : hasNext // ignore: cast_nullable_to_non_nullable
as bool,error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as bool,moreError: null == moreError ? _self.moreError : moreError // ignore: cast_nullable_to_non_nullable
as bool,contextFailure: freezed == contextFailure ? _self.contextFailure : contextFailure // ignore: cast_nullable_to_non_nullable
as Failure?,signingOut: null == signingOut ? _self.signingOut : signingOut // ignore: cast_nullable_to_non_nullable
as bool,dossierWrites: null == dossierWrites ? _self.dossierWrites : dossierWrites // ignore: cast_nullable_to_non_nullable
as List<int>,dossierFailures: null == dossierFailures ? _self.dossierFailures : dossierFailures // ignore: cast_nullable_to_non_nullable
as Map<int, Failure>,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of ResearchState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProfileCopyWith<$Res>? get profile {
    if (_self.profile == null) {
    return null;
  }

  return $ProfileCopyWith<$Res>(_self.profile!, (value) {
    return _then(_self.copyWith(profile: value));
  });
}
}


/// Adds pattern-matching-related methods to [ResearchState].
extension ResearchStatePatterns on ResearchState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ResearchState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ResearchState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ResearchState value)  $default,){
final _that = this;
switch (_that) {
case _ResearchState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ResearchState value)?  $default,){
final _that = this;
switch (_that) {
case _ResearchState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Profile? profile,  List<Dossier> saved,  List<Character> results,  bool starting,  bool loading,  bool needsInitialSearch,  bool moreLoading,  bool hasNext,  bool error,  bool moreError,  Failure? contextFailure,  bool signingOut,  List<int> dossierWrites,  Map<int, Failure> dossierFailures,  int page,  String query,  String status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ResearchState() when $default != null:
return $default(_that.profile,_that.saved,_that.results,_that.starting,_that.loading,_that.needsInitialSearch,_that.moreLoading,_that.hasNext,_that.error,_that.moreError,_that.contextFailure,_that.signingOut,_that.dossierWrites,_that.dossierFailures,_that.page,_that.query,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Profile? profile,  List<Dossier> saved,  List<Character> results,  bool starting,  bool loading,  bool needsInitialSearch,  bool moreLoading,  bool hasNext,  bool error,  bool moreError,  Failure? contextFailure,  bool signingOut,  List<int> dossierWrites,  Map<int, Failure> dossierFailures,  int page,  String query,  String status)  $default,) {final _that = this;
switch (_that) {
case _ResearchState():
return $default(_that.profile,_that.saved,_that.results,_that.starting,_that.loading,_that.needsInitialSearch,_that.moreLoading,_that.hasNext,_that.error,_that.moreError,_that.contextFailure,_that.signingOut,_that.dossierWrites,_that.dossierFailures,_that.page,_that.query,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Profile? profile,  List<Dossier> saved,  List<Character> results,  bool starting,  bool loading,  bool needsInitialSearch,  bool moreLoading,  bool hasNext,  bool error,  bool moreError,  Failure? contextFailure,  bool signingOut,  List<int> dossierWrites,  Map<int, Failure> dossierFailures,  int page,  String query,  String status)?  $default,) {final _that = this;
switch (_that) {
case _ResearchState() when $default != null:
return $default(_that.profile,_that.saved,_that.results,_that.starting,_that.loading,_that.needsInitialSearch,_that.moreLoading,_that.hasNext,_that.error,_that.moreError,_that.contextFailure,_that.signingOut,_that.dossierWrites,_that.dossierFailures,_that.page,_that.query,_that.status);case _:
  return null;

}
}

}

/// @nodoc


class _ResearchState implements ResearchState {
  const _ResearchState({this.profile,  List<Dossier> saved = const [],  List<Character> results = const [], this.starting = true, this.loading = false, this.needsInitialSearch = false, this.moreLoading = false, this.hasNext = false, this.error = false, this.moreError = false, this.contextFailure, this.signingOut = false,  List<int> dossierWrites = const [],  Map<int, Failure> dossierFailures = const {}, this.page = 1, this.query = '', this.status = ''}): _saved = saved,_results = results,_dossierWrites = dossierWrites,_dossierFailures = dossierFailures;
  

@override final  Profile? profile;
 final  List<Dossier> _saved;
@override@JsonKey() List<Dossier> get saved {
  if (_saved is EqualUnmodifiableListView) return _saved;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_saved);
}

 final  List<Character> _results;
@override@JsonKey() List<Character> get results {
  if (_results is EqualUnmodifiableListView) return _results;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_results);
}

@override@JsonKey() final  bool starting;
@override@JsonKey() final  bool loading;
@override@JsonKey() final  bool needsInitialSearch;
@override@JsonKey() final  bool moreLoading;
@override@JsonKey() final  bool hasNext;
@override@JsonKey() final  bool error;
@override@JsonKey() final  bool moreError;
@override final  Failure? contextFailure;
@override@JsonKey() final  bool signingOut;
 final  List<int> _dossierWrites;
@override@JsonKey() List<int> get dossierWrites {
  if (_dossierWrites is EqualUnmodifiableListView) return _dossierWrites;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dossierWrites);
}

 final  Map<int, Failure> _dossierFailures;
@override@JsonKey() Map<int, Failure> get dossierFailures {
  if (_dossierFailures is EqualUnmodifiableMapView) return _dossierFailures;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_dossierFailures);
}

@override@JsonKey() final  int page;
@override@JsonKey() final  String query;
@override@JsonKey() final  String status;

/// Create a copy of ResearchState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ResearchStateCopyWith<_ResearchState> get copyWith => __$ResearchStateCopyWithImpl<_ResearchState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ResearchState&&(identical(other.profile, profile) || other.profile == profile)&&const DeepCollectionEquality().equals(other.saved, _saved)&&const DeepCollectionEquality().equals(other.results, _results)&&(identical(other.starting, starting) || other.starting == starting)&&(identical(other.loading, loading) || other.loading == loading)&&(identical(other.needsInitialSearch, needsInitialSearch) || other.needsInitialSearch == needsInitialSearch)&&(identical(other.moreLoading, moreLoading) || other.moreLoading == moreLoading)&&(identical(other.hasNext, hasNext) || other.hasNext == hasNext)&&(identical(other.error, error) || other.error == error)&&(identical(other.moreError, moreError) || other.moreError == moreError)&&(identical(other.contextFailure, contextFailure) || other.contextFailure == contextFailure)&&(identical(other.signingOut, signingOut) || other.signingOut == signingOut)&&const DeepCollectionEquality().equals(other.dossierWrites, _dossierWrites)&&const DeepCollectionEquality().equals(other.dossierFailures, _dossierFailures)&&(identical(other.page, page) || other.page == page)&&(identical(other.query, query) || other.query == query)&&(identical(other.status, status) || other.status == status));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profile,const DeepCollectionEquality().hash(_saved),const DeepCollectionEquality().hash(_results),starting,loading,needsInitialSearch,moreLoading,hasNext,error,moreError,contextFailure,signingOut,const DeepCollectionEquality().hash(_dossierWrites),const DeepCollectionEquality().hash(_dossierFailures),page,query,status);
}

@override
String toString() {
    return 'ResearchState(profile: $profile, saved: $saved, results: $results, starting: $starting, loading: $loading, needsInitialSearch: $needsInitialSearch, moreLoading: $moreLoading, hasNext: $hasNext, error: $error, moreError: $moreError, contextFailure: $contextFailure, signingOut: $signingOut, dossierWrites: $dossierWrites, dossierFailures: $dossierFailures, page: $page, query: $query, status: $status)';
}


}

/// @nodoc
abstract mixin class _$ResearchStateCopyWith<$Res> implements $ResearchStateCopyWith<$Res> {
  factory _$ResearchStateCopyWith(_ResearchState value, $Res Function(_ResearchState) _then) = __$ResearchStateCopyWithImpl;
@override @useResult
$Res call({
 Profile? profile, List<Dossier> saved, List<Character> results, bool starting, bool loading, bool needsInitialSearch, bool moreLoading, bool hasNext, bool error, bool moreError, Failure? contextFailure, bool signingOut, List<int> dossierWrites, Map<int, Failure> dossierFailures, int page, String query, String status
});


@override $ProfileCopyWith<$Res>? get profile;

}
/// @nodoc
class __$ResearchStateCopyWithImpl<$Res>
    implements _$ResearchStateCopyWith<$Res> {
  __$ResearchStateCopyWithImpl(this._self, this._then);

  final _ResearchState _self;
  final $Res Function(_ResearchState) _then;

/// Create a copy of ResearchState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profile = freezed,Object? saved = null,Object? results = null,Object? starting = null,Object? loading = null,Object? needsInitialSearch = null,Object? moreLoading = null,Object? hasNext = null,Object? error = null,Object? moreError = null,Object? contextFailure = freezed,Object? signingOut = null,Object? dossierWrites = null,Object? dossierFailures = null,Object? page = null,Object? query = null,Object? status = null,}) {
  return _then(_ResearchState(
profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as Profile?,saved: null == saved ? _self._saved : saved // ignore: cast_nullable_to_non_nullable
as List<Dossier>,results: null == results ? _self._results : results // ignore: cast_nullable_to_non_nullable
as List<Character>,starting: null == starting ? _self.starting : starting // ignore: cast_nullable_to_non_nullable
as bool,loading: null == loading ? _self.loading : loading // ignore: cast_nullable_to_non_nullable
as bool,needsInitialSearch: null == needsInitialSearch ? _self.needsInitialSearch : needsInitialSearch // ignore: cast_nullable_to_non_nullable
as bool,moreLoading: null == moreLoading ? _self.moreLoading : moreLoading // ignore: cast_nullable_to_non_nullable
as bool,hasNext: null == hasNext ? _self.hasNext : hasNext // ignore: cast_nullable_to_non_nullable
as bool,error: null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as bool,moreError: null == moreError ? _self.moreError : moreError // ignore: cast_nullable_to_non_nullable
as bool,contextFailure: freezed == contextFailure ? _self.contextFailure : contextFailure // ignore: cast_nullable_to_non_nullable
as Failure?,signingOut: null == signingOut ? _self.signingOut : signingOut // ignore: cast_nullable_to_non_nullable
as bool,dossierWrites: null == dossierWrites ? _self._dossierWrites : dossierWrites // ignore: cast_nullable_to_non_nullable
as List<int>,dossierFailures: null == dossierFailures ? _self._dossierFailures : dossierFailures // ignore: cast_nullable_to_non_nullable
as Map<int, Failure>,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of ResearchState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProfileCopyWith<$Res>? get profile {
    if (_self.profile == null) {
    return null;
  }

  return $ProfileCopyWith<$Res>(_self.profile!, (value) {
    return _then(_self.copyWith(profile: value));
  });
}
}

// dart format on
