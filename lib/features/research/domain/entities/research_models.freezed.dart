// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'research_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Profile {

 int get id; String get phone; String get query; String get status; int? get lastId; String? get lastName;
/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileCopyWith<Profile> get copyWith => _$ProfileCopyWithImpl<Profile>(this as Profile, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Profile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Profile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.lastId, _this.lastId) || other.lastId == _this.lastId)&&(identical(other.lastName, _this.lastName) || other.lastName == _this.lastName));
}


@override
int get hashCode {
  final _this = this as Profile;
  return Object.hash(runtimeType,_this.id,_this.phone,_this.query,_this.status,_this.lastId,_this.lastName);
}

@override
String toString() {
  final _this = this as Profile;
  return 'Profile(id: ${_this.id}, phone: ${_this.phone}, query: ${_this.query}, status: ${_this.status}, lastId: ${_this.lastId}, lastName: ${_this.lastName})';
}


}

/// @nodoc
abstract mixin class $ProfileCopyWith<$Res>  {
  factory $ProfileCopyWith(Profile value, $Res Function(Profile) _then) = _$ProfileCopyWithImpl;
@useResult
$Res call({
 int id, String phone, String query, String status, int? lastId, String? lastName
});




}
/// @nodoc
class _$ProfileCopyWithImpl<$Res>
    implements $ProfileCopyWith<$Res> {
  _$ProfileCopyWithImpl(this._self, this._then);

  final Profile _self;
  final $Res Function(Profile) _then;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? phone = null,Object? query = null,Object? status = null,Object? lastId = freezed,Object? lastName = freezed,}) {
  return _then(Profile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,lastId: freezed == lastId ? _self.lastId : lastId // ignore: cast_nullable_to_non_nullable
as int?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Profile].
extension ProfilePatterns on Profile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Profile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Profile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Profile value)  $default,){
final _that = this;
switch (_that) {
case _Profile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Profile value)?  $default,){
final _that = this;
switch (_that) {
case _Profile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String phone,  String query,  String status,  int? lastId,  String? lastName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Profile() when $default != null:
return $default(_that.id,_that.phone,_that.query,_that.status,_that.lastId,_that.lastName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String phone,  String query,  String status,  int? lastId,  String? lastName)  $default,) {final _that = this;
switch (_that) {
case _Profile():
return $default(_that.id,_that.phone,_that.query,_that.status,_that.lastId,_that.lastName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String phone,  String query,  String status,  int? lastId,  String? lastName)?  $default,) {final _that = this;
switch (_that) {
case _Profile() when $default != null:
return $default(_that.id,_that.phone,_that.query,_that.status,_that.lastId,_that.lastName);case _:
  return null;

}
}

}

/// @nodoc


class _Profile implements Profile {
  const _Profile({required this.id, required this.phone, this.query = '', this.status = '', this.lastId, this.lastName});
  

@override final  int id;
@override final  String phone;
@override@JsonKey() final  String query;
@override@JsonKey() final  String status;
@override final  int? lastId;
@override final  String? lastName;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileCopyWith<_Profile> get copyWith => __$ProfileCopyWithImpl<_Profile>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Profile&&(identical(other.id, id) || other.id == id)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.query, query) || other.query == query)&&(identical(other.status, status) || other.status == status)&&(identical(other.lastId, lastId) || other.lastId == lastId)&&(identical(other.lastName, lastName) || other.lastName == lastName));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,phone,query,status,lastId,lastName);
}

@override
String toString() {
    return 'Profile(id: $id, phone: $phone, query: $query, status: $status, lastId: $lastId, lastName: $lastName)';
}


}

/// @nodoc
abstract mixin class _$ProfileCopyWith<$Res> implements $ProfileCopyWith<$Res> {
  factory _$ProfileCopyWith(_Profile value, $Res Function(_Profile) _then) = __$ProfileCopyWithImpl;
@override @useResult
$Res call({
 int id, String phone, String query, String status, int? lastId, String? lastName
});




}
/// @nodoc
class __$ProfileCopyWithImpl<$Res>
    implements _$ProfileCopyWith<$Res> {
  __$ProfileCopyWithImpl(this._self, this._then);

  final _Profile _self;
  final $Res Function(_Profile) _then;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? phone = null,Object? query = null,Object? status = null,Object? lastId = freezed,Object? lastName = freezed,}) {
  return _then(_Profile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,lastId: freezed == lastId ? _self.lastId : lastId // ignore: cast_nullable_to_non_nullable
as int?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$Dossier {

 Character get character; String get savedAt; int? get generation; bool get hasPortrait; int? get atlasSlot;
/// Create a copy of Dossier
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DossierCopyWith<Dossier> get copyWith => _$DossierCopyWithImpl<Dossier>(this as Dossier, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Dossier;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Dossier&&(identical(other.character, _this.character) || other.character == _this.character)&&(identical(other.savedAt, _this.savedAt) || other.savedAt == _this.savedAt)&&(identical(other.generation, _this.generation) || other.generation == _this.generation)&&(identical(other.hasPortrait, _this.hasPortrait) || other.hasPortrait == _this.hasPortrait)&&(identical(other.atlasSlot, _this.atlasSlot) || other.atlasSlot == _this.atlasSlot));
}


@override
int get hashCode {
  final _this = this as Dossier;
  return Object.hash(runtimeType,_this.character,_this.savedAt,_this.generation,_this.hasPortrait,_this.atlasSlot);
}

@override
String toString() {
  final _this = this as Dossier;
  return 'Dossier(character: ${_this.character}, savedAt: ${_this.savedAt}, generation: ${_this.generation}, hasPortrait: ${_this.hasPortrait}, atlasSlot: ${_this.atlasSlot})';
}


}

/// @nodoc
abstract mixin class $DossierCopyWith<$Res>  {
  factory $DossierCopyWith(Dossier value, $Res Function(Dossier) _then) = _$DossierCopyWithImpl;
@useResult
$Res call({
 Character character, String savedAt, int? generation, bool hasPortrait, int? atlasSlot
});


$CharacterCopyWith<$Res> get character;

}
/// @nodoc
class _$DossierCopyWithImpl<$Res>
    implements $DossierCopyWith<$Res> {
  _$DossierCopyWithImpl(this._self, this._then);

  final Dossier _self;
  final $Res Function(Dossier) _then;

/// Create a copy of Dossier
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? character = null,Object? savedAt = null,Object? generation = freezed,Object? hasPortrait = null,Object? atlasSlot = freezed,}) {
  return _then(Dossier(
character: null == character ? _self.character : character // ignore: cast_nullable_to_non_nullable
as Character,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as String,generation: freezed == generation ? _self.generation : generation // ignore: cast_nullable_to_non_nullable
as int?,hasPortrait: null == hasPortrait ? _self.hasPortrait : hasPortrait // ignore: cast_nullable_to_non_nullable
as bool,atlasSlot: freezed == atlasSlot ? _self.atlasSlot : atlasSlot // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of Dossier
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CharacterCopyWith<$Res> get character {
  
  return $CharacterCopyWith<$Res>(_self.character, (value) {
    return _then(_self.copyWith(character: value));
  });
}
}


/// Adds pattern-matching-related methods to [Dossier].
extension DossierPatterns on Dossier {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Dossier value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Dossier() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Dossier value)  $default,){
final _that = this;
switch (_that) {
case _Dossier():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Dossier value)?  $default,){
final _that = this;
switch (_that) {
case _Dossier() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Character character,  String savedAt,  int? generation,  bool hasPortrait,  int? atlasSlot)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Dossier() when $default != null:
return $default(_that.character,_that.savedAt,_that.generation,_that.hasPortrait,_that.atlasSlot);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Character character,  String savedAt,  int? generation,  bool hasPortrait,  int? atlasSlot)  $default,) {final _that = this;
switch (_that) {
case _Dossier():
return $default(_that.character,_that.savedAt,_that.generation,_that.hasPortrait,_that.atlasSlot);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Character character,  String savedAt,  int? generation,  bool hasPortrait,  int? atlasSlot)?  $default,) {final _that = this;
switch (_that) {
case _Dossier() when $default != null:
return $default(_that.character,_that.savedAt,_that.generation,_that.hasPortrait,_that.atlasSlot);case _:
  return null;

}
}

}

/// @nodoc


class _Dossier implements Dossier {
  const _Dossier({required this.character, required this.savedAt, this.generation, this.hasPortrait = false, this.atlasSlot});
  

@override final  Character character;
@override final  String savedAt;
@override final  int? generation;
@override@JsonKey() final  bool hasPortrait;
@override final  int? atlasSlot;

/// Create a copy of Dossier
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DossierCopyWith<_Dossier> get copyWith => __$DossierCopyWithImpl<_Dossier>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Dossier&&(identical(other.character, character) || other.character == character)&&(identical(other.savedAt, savedAt) || other.savedAt == savedAt)&&(identical(other.generation, generation) || other.generation == generation)&&(identical(other.hasPortrait, hasPortrait) || other.hasPortrait == hasPortrait)&&(identical(other.atlasSlot, atlasSlot) || other.atlasSlot == atlasSlot));
}


@override
int get hashCode {
    return Object.hash(runtimeType,character,savedAt,generation,hasPortrait,atlasSlot);
}

@override
String toString() {
    return 'Dossier(character: $character, savedAt: $savedAt, generation: $generation, hasPortrait: $hasPortrait, atlasSlot: $atlasSlot)';
}


}

/// @nodoc
abstract mixin class _$DossierCopyWith<$Res> implements $DossierCopyWith<$Res> {
  factory _$DossierCopyWith(_Dossier value, $Res Function(_Dossier) _then) = __$DossierCopyWithImpl;
@override @useResult
$Res call({
 Character character, String savedAt, int? generation, bool hasPortrait, int? atlasSlot
});


@override $CharacterCopyWith<$Res> get character;

}
/// @nodoc
class __$DossierCopyWithImpl<$Res>
    implements _$DossierCopyWith<$Res> {
  __$DossierCopyWithImpl(this._self, this._then);

  final _Dossier _self;
  final $Res Function(_Dossier) _then;

/// Create a copy of Dossier
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? character = null,Object? savedAt = null,Object? generation = freezed,Object? hasPortrait = null,Object? atlasSlot = freezed,}) {
  return _then(_Dossier(
character: null == character ? _self.character : character // ignore: cast_nullable_to_non_nullable
as Character,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as String,generation: freezed == generation ? _self.generation : generation // ignore: cast_nullable_to_non_nullable
as int?,hasPortrait: null == hasPortrait ? _self.hasPortrait : hasPortrait // ignore: cast_nullable_to_non_nullable
as bool,atlasSlot: freezed == atlasSlot ? _self.atlasSlot : atlasSlot // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of Dossier
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CharacterCopyWith<$Res> get character {
  
  return $CharacterCopyWith<$Res>(_self.character, (value) {
    return _then(_self.copyWith(character: value));
  });
}
}

/// @nodoc
mixin _$CatalogPage {

 List<Character> get characters; bool get hasNext;
/// Create a copy of CatalogPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CatalogPageCopyWith<CatalogPage> get copyWith => _$CatalogPageCopyWithImpl<CatalogPage>(this as CatalogPage, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CatalogPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CatalogPage&&const DeepCollectionEquality().equals(other.characters, _this.characters)&&(identical(other.hasNext, _this.hasNext) || other.hasNext == _this.hasNext));
}


@override
int get hashCode {
  final _this = this as CatalogPage;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.characters),_this.hasNext);
}

@override
String toString() {
  final _this = this as CatalogPage;
  return 'CatalogPage(characters: ${_this.characters}, hasNext: ${_this.hasNext})';
}


}

/// @nodoc
abstract mixin class $CatalogPageCopyWith<$Res>  {
  factory $CatalogPageCopyWith(CatalogPage value, $Res Function(CatalogPage) _then) = _$CatalogPageCopyWithImpl;
@useResult
$Res call({
 List<Character> characters, bool hasNext
});




}
/// @nodoc
class _$CatalogPageCopyWithImpl<$Res>
    implements $CatalogPageCopyWith<$Res> {
  _$CatalogPageCopyWithImpl(this._self, this._then);

  final CatalogPage _self;
  final $Res Function(CatalogPage) _then;

/// Create a copy of CatalogPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? characters = null,Object? hasNext = null,}) {
  return _then(CatalogPage(
characters: null == characters ? _self.characters : characters // ignore: cast_nullable_to_non_nullable
as List<Character>,hasNext: null == hasNext ? _self.hasNext : hasNext // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CatalogPage].
extension CatalogPagePatterns on CatalogPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CatalogPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CatalogPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CatalogPage value)  $default,){
final _that = this;
switch (_that) {
case _CatalogPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CatalogPage value)?  $default,){
final _that = this;
switch (_that) {
case _CatalogPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Character> characters,  bool hasNext)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CatalogPage() when $default != null:
return $default(_that.characters,_that.hasNext);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Character> characters,  bool hasNext)  $default,) {final _that = this;
switch (_that) {
case _CatalogPage():
return $default(_that.characters,_that.hasNext);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Character> characters,  bool hasNext)?  $default,) {final _that = this;
switch (_that) {
case _CatalogPage() when $default != null:
return $default(_that.characters,_that.hasNext);case _:
  return null;

}
}

}

/// @nodoc


class _CatalogPage implements CatalogPage {
  const _CatalogPage({required  List<Character> characters, required this.hasNext}): _characters = characters;
  

 final  List<Character> _characters;
@override List<Character> get characters {
  if (_characters is EqualUnmodifiableListView) return _characters;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_characters);
}

@override final  bool hasNext;

/// Create a copy of CatalogPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CatalogPageCopyWith<_CatalogPage> get copyWith => __$CatalogPageCopyWithImpl<_CatalogPage>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CatalogPage&&const DeepCollectionEquality().equals(other.characters, _characters)&&(identical(other.hasNext, hasNext) || other.hasNext == hasNext));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_characters),hasNext);
}

@override
String toString() {
    return 'CatalogPage(characters: $characters, hasNext: $hasNext)';
}


}

/// @nodoc
abstract mixin class _$CatalogPageCopyWith<$Res> implements $CatalogPageCopyWith<$Res> {
  factory _$CatalogPageCopyWith(_CatalogPage value, $Res Function(_CatalogPage) _then) = __$CatalogPageCopyWithImpl;
@override @useResult
$Res call({
 List<Character> characters, bool hasNext
});




}
/// @nodoc
class __$CatalogPageCopyWithImpl<$Res>
    implements _$CatalogPageCopyWith<$Res> {
  __$CatalogPageCopyWithImpl(this._self, this._then);

  final _CatalogPage _self;
  final $Res Function(_CatalogPage) _then;

/// Create a copy of CatalogPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? characters = null,Object? hasNext = null,}) {
  return _then(_CatalogPage(
characters: null == characters ? _self._characters : characters // ignore: cast_nullable_to_non_nullable
as List<Character>,hasNext: null == hasNext ? _self.hasNext : hasNext // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
