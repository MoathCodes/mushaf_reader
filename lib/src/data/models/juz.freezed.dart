// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'juz.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Juz {

/// The Juz number (1-30).
///
/// Juz 1 starts with Al-Fatiha, and Juz 30 ends with An-Nas.
 int get number;/// The QCF4-encoded glyph for displaying the Juz marker.
///
/// This glyph should be rendered using the Basmalah font family
/// (QCF4_BSML) for correct display.
 String get glyph;/// The page number where this Juz begins (1-604).
///
/// Useful for quick navigation to the start of a Juz.
 int? get startPage;/// The global Ayah ID where this Juz begins (1-6236).
///
/// This is the ID of the first Ayah in the Juz.
 int? get startAyahId;/// The global Ayah ID where this Juz ends (1-6236).
///
/// This is the ID of the last Ayah in the Juz.
 int? get endAyahId;/// Surah number of the first ayah in this Juz (1–114).
 int? get startSurahNumber;/// Ayah number within [startSurahNumber] for the first ayah in this Juz.
 int? get startAyahInSurah;
/// Create a copy of Juz
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JuzCopyWith<Juz> get copyWith => _$JuzCopyWithImpl<Juz>(this as Juz, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Juz;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Juz&&(identical(other.number, _this.number) || other.number == _this.number)&&(identical(other.glyph, _this.glyph) || other.glyph == _this.glyph)&&(identical(other.startPage, _this.startPage) || other.startPage == _this.startPage)&&(identical(other.startAyahId, _this.startAyahId) || other.startAyahId == _this.startAyahId)&&(identical(other.endAyahId, _this.endAyahId) || other.endAyahId == _this.endAyahId)&&(identical(other.startSurahNumber, _this.startSurahNumber) || other.startSurahNumber == _this.startSurahNumber)&&(identical(other.startAyahInSurah, _this.startAyahInSurah) || other.startAyahInSurah == _this.startAyahInSurah));
}


@override
int get hashCode {
  final _this = this as Juz;
  return Object.hash(runtimeType,_this.number,_this.glyph,_this.startPage,_this.startAyahId,_this.endAyahId,_this.startSurahNumber,_this.startAyahInSurah);
}

@override
String toString() {
  final _this = this as Juz;
  return 'Juz(number: ${_this.number}, glyph: ${_this.glyph}, startPage: ${_this.startPage}, startAyahId: ${_this.startAyahId}, endAyahId: ${_this.endAyahId}, startSurahNumber: ${_this.startSurahNumber}, startAyahInSurah: ${_this.startAyahInSurah})';
}


}

/// @nodoc
abstract mixin class $JuzCopyWith<$Res>  {
  factory $JuzCopyWith(Juz value, $Res Function(Juz) _then) = _$JuzCopyWithImpl;
@useResult
$Res call({
 int number, String glyph, int? startPage, int? startAyahId, int? endAyahId, int? startSurahNumber, int? startAyahInSurah
});




}
/// @nodoc
class _$JuzCopyWithImpl<$Res>
    implements $JuzCopyWith<$Res> {
  _$JuzCopyWithImpl(this._self, this._then);

  final Juz _self;
  final $Res Function(Juz) _then;

/// Create a copy of Juz
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? number = null,Object? glyph = null,Object? startPage = freezed,Object? startAyahId = freezed,Object? endAyahId = freezed,Object? startSurahNumber = freezed,Object? startAyahInSurah = freezed,}) {
  return _then(Juz(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,glyph: null == glyph ? _self.glyph : glyph // ignore: cast_nullable_to_non_nullable
as String,startPage: freezed == startPage ? _self.startPage : startPage // ignore: cast_nullable_to_non_nullable
as int?,startAyahId: freezed == startAyahId ? _self.startAyahId : startAyahId // ignore: cast_nullable_to_non_nullable
as int?,endAyahId: freezed == endAyahId ? _self.endAyahId : endAyahId // ignore: cast_nullable_to_non_nullable
as int?,startSurahNumber: freezed == startSurahNumber ? _self.startSurahNumber : startSurahNumber // ignore: cast_nullable_to_non_nullable
as int?,startAyahInSurah: freezed == startAyahInSurah ? _self.startAyahInSurah : startAyahInSurah // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [Juz].
extension JuzPatterns on Juz {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Juz value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Juz() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Juz value)  $default,){
final _that = this;
switch (_that) {
case _Juz():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Juz value)?  $default,){
final _that = this;
switch (_that) {
case _Juz() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int number,  String glyph,  int? startPage,  int? startAyahId,  int? endAyahId,  int? startSurahNumber,  int? startAyahInSurah)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Juz() when $default != null:
return $default(_that.number,_that.glyph,_that.startPage,_that.startAyahId,_that.endAyahId,_that.startSurahNumber,_that.startAyahInSurah);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int number,  String glyph,  int? startPage,  int? startAyahId,  int? endAyahId,  int? startSurahNumber,  int? startAyahInSurah)  $default,) {final _that = this;
switch (_that) {
case _Juz():
return $default(_that.number,_that.glyph,_that.startPage,_that.startAyahId,_that.endAyahId,_that.startSurahNumber,_that.startAyahInSurah);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int number,  String glyph,  int? startPage,  int? startAyahId,  int? endAyahId,  int? startSurahNumber,  int? startAyahInSurah)?  $default,) {final _that = this;
switch (_that) {
case _Juz() when $default != null:
return $default(_that.number,_that.glyph,_that.startPage,_that.startAyahId,_that.endAyahId,_that.startSurahNumber,_that.startAyahInSurah);case _:
  return null;

}
}

}

/// @nodoc


class _Juz extends Juz {
   _Juz({required this.number, required this.glyph, this.startPage, this.startAyahId, this.endAyahId, this.startSurahNumber, this.startAyahInSurah}): super._();
  

/// The Juz number (1-30).
///
/// Juz 1 starts with Al-Fatiha, and Juz 30 ends with An-Nas.
@override final  int number;
/// The QCF4-encoded glyph for displaying the Juz marker.
///
/// This glyph should be rendered using the Basmalah font family
/// (QCF4_BSML) for correct display.
@override final  String glyph;
/// The page number where this Juz begins (1-604).
///
/// Useful for quick navigation to the start of a Juz.
@override final  int? startPage;
/// The global Ayah ID where this Juz begins (1-6236).
///
/// This is the ID of the first Ayah in the Juz.
@override final  int? startAyahId;
/// The global Ayah ID where this Juz ends (1-6236).
///
/// This is the ID of the last Ayah in the Juz.
@override final  int? endAyahId;
/// Surah number of the first ayah in this Juz (1–114).
@override final  int? startSurahNumber;
/// Ayah number within [startSurahNumber] for the first ayah in this Juz.
@override final  int? startAyahInSurah;

/// Create a copy of Juz
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JuzCopyWith<_Juz> get copyWith => __$JuzCopyWithImpl<_Juz>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Juz&&(identical(other.number, number) || other.number == number)&&(identical(other.glyph, glyph) || other.glyph == glyph)&&(identical(other.startPage, startPage) || other.startPage == startPage)&&(identical(other.startAyahId, startAyahId) || other.startAyahId == startAyahId)&&(identical(other.endAyahId, endAyahId) || other.endAyahId == endAyahId)&&(identical(other.startSurahNumber, startSurahNumber) || other.startSurahNumber == startSurahNumber)&&(identical(other.startAyahInSurah, startAyahInSurah) || other.startAyahInSurah == startAyahInSurah));
}


@override
int get hashCode {
    return Object.hash(runtimeType,number,glyph,startPage,startAyahId,endAyahId,startSurahNumber,startAyahInSurah);
}

@override
String toString() {
    return 'Juz(number: $number, glyph: $glyph, startPage: $startPage, startAyahId: $startAyahId, endAyahId: $endAyahId, startSurahNumber: $startSurahNumber, startAyahInSurah: $startAyahInSurah)';
}


}

/// @nodoc
abstract mixin class _$JuzCopyWith<$Res> implements $JuzCopyWith<$Res> {
  factory _$JuzCopyWith(_Juz value, $Res Function(_Juz) _then) = __$JuzCopyWithImpl;
@override @useResult
$Res call({
 int number, String glyph, int? startPage, int? startAyahId, int? endAyahId, int? startSurahNumber, int? startAyahInSurah
});




}
/// @nodoc
class __$JuzCopyWithImpl<$Res>
    implements _$JuzCopyWith<$Res> {
  __$JuzCopyWithImpl(this._self, this._then);

  final _Juz _self;
  final $Res Function(_Juz) _then;

/// Create a copy of Juz
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? number = null,Object? glyph = null,Object? startPage = freezed,Object? startAyahId = freezed,Object? endAyahId = freezed,Object? startSurahNumber = freezed,Object? startAyahInSurah = freezed,}) {
  return _then(_Juz(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,glyph: null == glyph ? _self.glyph : glyph // ignore: cast_nullable_to_non_nullable
as String,startPage: freezed == startPage ? _self.startPage : startPage // ignore: cast_nullable_to_non_nullable
as int?,startAyahId: freezed == startAyahId ? _self.startAyahId : startAyahId // ignore: cast_nullable_to_non_nullable
as int?,endAyahId: freezed == endAyahId ? _self.endAyahId : endAyahId // ignore: cast_nullable_to_non_nullable
as int?,startSurahNumber: freezed == startSurahNumber ? _self.startSurahNumber : startSurahNumber // ignore: cast_nullable_to_non_nullable
as int?,startAyahInSurah: freezed == startAyahInSurah ? _self.startAyahInSurah : startAyahInSurah // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
