// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ayah_fragment.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AyahFragment {

/// The global unique identifier of the Ayah this fragment belongs to.
///
/// Range: 1-6236 (Al-Fatiha:1 to An-Nas:6)
 int get ayahId;/// The start index (inclusive) in the page's glyph text.
///
/// Use with [end] to extract this fragment: `glyphText.substring(start, end)`
 int get start;/// The end index (exclusive) in the page's glyph text.
///
/// Use with [start] to extract this fragment: `glyphText.substring(start, end)`
 int get end;/// The verse number inside its surah, when the repository supplies it.
///
/// It is 0 for a basmalah that the riwayah does not count as a verse.
 int? get numberInSurah;/// The first and last of the verses 1-6236 this one holds, when it is not
/// [ayahId] alone.
///
/// A riwayah may count two verses of Hafs as one. Its fragment then stands
/// for both, and is highlighted when either is selected.
 int? get firstAyahId; int? get lastAyahId;/// The verse in readable Arabic, for screen readers.
///
/// [QuranPage.glyphText] holds page-font codes that no screen reader can
/// speak. When this is `null`, only the verse number is announced.
 String? get spokenText;
/// Create a copy of AyahFragment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AyahFragmentCopyWith<AyahFragment> get copyWith => _$AyahFragmentCopyWithImpl<AyahFragment>(this as AyahFragment, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AyahFragment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AyahFragment&&(identical(other.ayahId, _this.ayahId) || other.ayahId == _this.ayahId)&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.end, _this.end) || other.end == _this.end)&&(identical(other.numberInSurah, _this.numberInSurah) || other.numberInSurah == _this.numberInSurah)&&(identical(other.firstAyahId, _this.firstAyahId) || other.firstAyahId == _this.firstAyahId)&&(identical(other.lastAyahId, _this.lastAyahId) || other.lastAyahId == _this.lastAyahId)&&(identical(other.spokenText, _this.spokenText) || other.spokenText == _this.spokenText));
}


@override
int get hashCode {
  final _this = this as AyahFragment;
  return Object.hash(runtimeType,_this.ayahId,_this.start,_this.end,_this.numberInSurah,_this.firstAyahId,_this.lastAyahId,_this.spokenText);
}

@override
String toString() {
  final _this = this as AyahFragment;
  return 'AyahFragment(ayahId: ${_this.ayahId}, start: ${_this.start}, end: ${_this.end}, numberInSurah: ${_this.numberInSurah}, firstAyahId: ${_this.firstAyahId}, lastAyahId: ${_this.lastAyahId}, spokenText: ${_this.spokenText})';
}


}

/// @nodoc
abstract mixin class $AyahFragmentCopyWith<$Res>  {
  factory $AyahFragmentCopyWith(AyahFragment value, $Res Function(AyahFragment) _then) = _$AyahFragmentCopyWithImpl;
@useResult
$Res call({
 int ayahId, int start, int end, int? numberInSurah, int? firstAyahId, int? lastAyahId, String? spokenText
});




}
/// @nodoc
class _$AyahFragmentCopyWithImpl<$Res>
    implements $AyahFragmentCopyWith<$Res> {
  _$AyahFragmentCopyWithImpl(this._self, this._then);

  final AyahFragment _self;
  final $Res Function(AyahFragment) _then;

/// Create a copy of AyahFragment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ayahId = null,Object? start = null,Object? end = null,Object? numberInSurah = freezed,Object? firstAyahId = freezed,Object? lastAyahId = freezed,Object? spokenText = freezed,}) {
  return _then(AyahFragment(
ayahId: null == ayahId ? _self.ayahId : ayahId // ignore: cast_nullable_to_non_nullable
as int,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as int,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as int,numberInSurah: freezed == numberInSurah ? _self.numberInSurah : numberInSurah // ignore: cast_nullable_to_non_nullable
as int?,firstAyahId: freezed == firstAyahId ? _self.firstAyahId : firstAyahId // ignore: cast_nullable_to_non_nullable
as int?,lastAyahId: freezed == lastAyahId ? _self.lastAyahId : lastAyahId // ignore: cast_nullable_to_non_nullable
as int?,spokenText: freezed == spokenText ? _self.spokenText : spokenText // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AyahFragment].
extension AyahFragmentPatterns on AyahFragment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AyahFragment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AyahFragment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AyahFragment value)  $default,){
final _that = this;
switch (_that) {
case _AyahFragment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AyahFragment value)?  $default,){
final _that = this;
switch (_that) {
case _AyahFragment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int ayahId,  int start,  int end,  int? numberInSurah,  int? firstAyahId,  int? lastAyahId,  String? spokenText)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AyahFragment() when $default != null:
return $default(_that.ayahId,_that.start,_that.end,_that.numberInSurah,_that.firstAyahId,_that.lastAyahId,_that.spokenText);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int ayahId,  int start,  int end,  int? numberInSurah,  int? firstAyahId,  int? lastAyahId,  String? spokenText)  $default,) {final _that = this;
switch (_that) {
case _AyahFragment():
return $default(_that.ayahId,_that.start,_that.end,_that.numberInSurah,_that.firstAyahId,_that.lastAyahId,_that.spokenText);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int ayahId,  int start,  int end,  int? numberInSurah,  int? firstAyahId,  int? lastAyahId,  String? spokenText)?  $default,) {final _that = this;
switch (_that) {
case _AyahFragment() when $default != null:
return $default(_that.ayahId,_that.start,_that.end,_that.numberInSurah,_that.firstAyahId,_that.lastAyahId,_that.spokenText);case _:
  return null;

}
}

}

/// @nodoc


class _AyahFragment extends AyahFragment {
  const _AyahFragment({required this.ayahId, required this.start, required this.end, this.numberInSurah, this.firstAyahId, this.lastAyahId, this.spokenText}): super._();
  

/// The global unique identifier of the Ayah this fragment belongs to.
///
/// Range: 1-6236 (Al-Fatiha:1 to An-Nas:6)
@override final  int ayahId;
/// The start index (inclusive) in the page's glyph text.
///
/// Use with [end] to extract this fragment: `glyphText.substring(start, end)`
@override final  int start;
/// The end index (exclusive) in the page's glyph text.
///
/// Use with [start] to extract this fragment: `glyphText.substring(start, end)`
@override final  int end;
/// The verse number inside its surah, when the repository supplies it.
///
/// It is 0 for a basmalah that the riwayah does not count as a verse.
@override final  int? numberInSurah;
/// The first and last of the verses 1-6236 this one holds, when it is not
/// [ayahId] alone.
///
/// A riwayah may count two verses of Hafs as one. Its fragment then stands
/// for both, and is highlighted when either is selected.
@override final  int? firstAyahId;
@override final  int? lastAyahId;
/// The verse in readable Arabic, for screen readers.
///
/// [QuranPage.glyphText] holds page-font codes that no screen reader can
/// speak. When this is `null`, only the verse number is announced.
@override final  String? spokenText;

/// Create a copy of AyahFragment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AyahFragmentCopyWith<_AyahFragment> get copyWith => __$AyahFragmentCopyWithImpl<_AyahFragment>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AyahFragment&&(identical(other.ayahId, ayahId) || other.ayahId == ayahId)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.numberInSurah, numberInSurah) || other.numberInSurah == numberInSurah)&&(identical(other.firstAyahId, firstAyahId) || other.firstAyahId == firstAyahId)&&(identical(other.lastAyahId, lastAyahId) || other.lastAyahId == lastAyahId)&&(identical(other.spokenText, spokenText) || other.spokenText == spokenText));
}


@override
int get hashCode {
    return Object.hash(runtimeType,ayahId,start,end,numberInSurah,firstAyahId,lastAyahId,spokenText);
}

@override
String toString() {
    return 'AyahFragment(ayahId: $ayahId, start: $start, end: $end, numberInSurah: $numberInSurah, firstAyahId: $firstAyahId, lastAyahId: $lastAyahId, spokenText: $spokenText)';
}


}

/// @nodoc
abstract mixin class _$AyahFragmentCopyWith<$Res> implements $AyahFragmentCopyWith<$Res> {
  factory _$AyahFragmentCopyWith(_AyahFragment value, $Res Function(_AyahFragment) _then) = __$AyahFragmentCopyWithImpl;
@override @useResult
$Res call({
 int ayahId, int start, int end, int? numberInSurah, int? firstAyahId, int? lastAyahId, String? spokenText
});




}
/// @nodoc
class __$AyahFragmentCopyWithImpl<$Res>
    implements _$AyahFragmentCopyWith<$Res> {
  __$AyahFragmentCopyWithImpl(this._self, this._then);

  final _AyahFragment _self;
  final $Res Function(_AyahFragment) _then;

/// Create a copy of AyahFragment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ayahId = null,Object? start = null,Object? end = null,Object? numberInSurah = freezed,Object? firstAyahId = freezed,Object? lastAyahId = freezed,Object? spokenText = freezed,}) {
  return _then(_AyahFragment(
ayahId: null == ayahId ? _self.ayahId : ayahId // ignore: cast_nullable_to_non_nullable
as int,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as int,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as int,numberInSurah: freezed == numberInSurah ? _self.numberInSurah : numberInSurah // ignore: cast_nullable_to_non_nullable
as int?,firstAyahId: freezed == firstAyahId ? _self.firstAyahId : firstAyahId // ignore: cast_nullable_to_non_nullable
as int?,lastAyahId: freezed == lastAyahId ? _self.lastAyahId : lastAyahId // ignore: cast_nullable_to_non_nullable
as int?,spokenText: freezed == spokenText ? _self.spokenText : spokenText // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
