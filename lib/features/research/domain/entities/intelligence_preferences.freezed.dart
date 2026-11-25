// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'intelligence_preferences.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$IntelligencePreferences {

 IntelligenceMode get mode; bool get cloudConsent;
/// Create a copy of IntelligencePreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IntelligencePreferencesCopyWith<IntelligencePreferences> get copyWith => _$IntelligencePreferencesCopyWithImpl<IntelligencePreferences>(this as IntelligencePreferences, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as IntelligencePreferences;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IntelligencePreferences&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.cloudConsent, _this.cloudConsent) || other.cloudConsent == _this.cloudConsent));
}


@override
int get hashCode {
  final _this = this as IntelligencePreferences;
  return Object.hash(runtimeType,_this.mode,_this.cloudConsent);
}

@override
String toString() {
  final _this = this as IntelligencePreferences;
  return 'IntelligencePreferences(mode: ${_this.mode}, cloudConsent: ${_this.cloudConsent})';
}


}

/// @nodoc
abstract mixin class $IntelligencePreferencesCopyWith<$Res>  {
  factory $IntelligencePreferencesCopyWith(IntelligencePreferences value, $Res Function(IntelligencePreferences) _then) = _$IntelligencePreferencesCopyWithImpl;
@useResult
$Res call({
 IntelligenceMode mode, bool cloudConsent
});




}
/// @nodoc
class _$IntelligencePreferencesCopyWithImpl<$Res>
    implements $IntelligencePreferencesCopyWith<$Res> {
  _$IntelligencePreferencesCopyWithImpl(this._self, this._then);

  final IntelligencePreferences _self;
  final $Res Function(IntelligencePreferences) _then;

/// Create a copy of IntelligencePreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? cloudConsent = null,}) {
  return _then(IntelligencePreferences(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as IntelligenceMode,cloudConsent: null == cloudConsent ? _self.cloudConsent : cloudConsent // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [IntelligencePreferences].
extension IntelligencePreferencesPatterns on IntelligencePreferences {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IntelligencePreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IntelligencePreferences() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IntelligencePreferences value)  $default,){
final _that = this;
switch (_that) {
case _IntelligencePreferences():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IntelligencePreferences value)?  $default,){
final _that = this;
switch (_that) {
case _IntelligencePreferences() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( IntelligenceMode mode,  bool cloudConsent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IntelligencePreferences() when $default != null:
return $default(_that.mode,_that.cloudConsent);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( IntelligenceMode mode,  bool cloudConsent)  $default,) {final _that = this;
switch (_that) {
case _IntelligencePreferences():
return $default(_that.mode,_that.cloudConsent);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( IntelligenceMode mode,  bool cloudConsent)?  $default,) {final _that = this;
switch (_that) {
case _IntelligencePreferences() when $default != null:
return $default(_that.mode,_that.cloudConsent);case _:
  return null;

}
}

}

/// @nodoc


class _IntelligencePreferences implements IntelligencePreferences {
  const _IntelligencePreferences({this.mode = IntelligenceMode.automatic, this.cloudConsent = false});
  

@override@JsonKey() final  IntelligenceMode mode;
@override@JsonKey() final  bool cloudConsent;

/// Create a copy of IntelligencePreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IntelligencePreferencesCopyWith<_IntelligencePreferences> get copyWith => __$IntelligencePreferencesCopyWithImpl<_IntelligencePreferences>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IntelligencePreferences&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.cloudConsent, cloudConsent) || other.cloudConsent == cloudConsent));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mode,cloudConsent);
}

@override
String toString() {
    return 'IntelligencePreferences(mode: $mode, cloudConsent: $cloudConsent)';
}


}

/// @nodoc
abstract mixin class _$IntelligencePreferencesCopyWith<$Res> implements $IntelligencePreferencesCopyWith<$Res> {
  factory _$IntelligencePreferencesCopyWith(_IntelligencePreferences value, $Res Function(_IntelligencePreferences) _then) = __$IntelligencePreferencesCopyWithImpl;
@override @useResult
$Res call({
 IntelligenceMode mode, bool cloudConsent
});




}
/// @nodoc
class __$IntelligencePreferencesCopyWithImpl<$Res>
    implements _$IntelligencePreferencesCopyWith<$Res> {
  __$IntelligencePreferencesCopyWithImpl(this._self, this._then);

  final _IntelligencePreferences _self;
  final $Res Function(_IntelligencePreferences) _then;

/// Create a copy of IntelligencePreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? cloudConsent = null,}) {
  return _then(_IntelligencePreferences(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as IntelligenceMode,cloudConsent: null == cloudConsent ? _self.cloudConsent : cloudConsent // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
