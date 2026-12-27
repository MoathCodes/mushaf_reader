// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mushaf_page_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MushafPageInfo {

/// The page number in the Mushaf (1-604).
 int get pageNumber;/// The Juz (part) number for this page (1-30).
 int get juzNumber;/// The Hizb of the first verse on this page (1-60), when known.
 int? get hizbNumber;/// List of Surah numbers present on this page.
///
/// A page may contain multiple Surahs (e.g., the end of one
/// and the beginning of another). Ordered by appearance.
 List<int> get surahNumbers;/// List of Surah names (Arabic glyphs) present on this page.
///
/// Corresponds to [surahNumbers] in the same order.
 List<String> get surahNames;/// The global ID of the first Ayah on this page.
 int get firstAyahId;/// The global ID of the last Ayah on this page.
 int get lastAyahId;/// All Ayah IDs present on this page, in order.
 List<int> get ayahIds;
/// Create a copy of MushafPageInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MushafPageInfoCopyWith<MushafPageInfo> get copyWith => _$MushafPageInfoCopyWithImpl<MushafPageInfo>(this as MushafPageInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MushafPageInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MushafPageInfo&&(identical(other.pageNumber, _this.pageNumber) || other.pageNumber == _this.pageNumber)&&(identical(other.juzNumber, _this.juzNumber) || other.juzNumber == _this.juzNumber)&&(identical(other.hizbNumber, _this.hizbNumber) || other.hizbNumber == _this.hizbNumber)&&const DeepCollectionEquality().equals(other.surahNumbers, _this.surahNumbers)&&const DeepCollectionEquality().equals(other.surahNames, _this.surahNames)&&(identical(other.firstAyahId, _this.firstAyahId) || other.firstAyahId == _this.firstAyahId)&&(identical(other.lastAyahId, _this.lastAyahId) || other.lastAyahId == _this.lastAyahId)&&const DeepCollectionEquality().equals(other.ayahIds, _this.ayahIds));
}


@override
int get hashCode {
  final _this = this as MushafPageInfo;
  return Object.hash(runtimeType,_this.pageNumber,_this.juzNumber,_this.hizbNumber,const DeepCollectionEquality().hash(_this.surahNumbers),const DeepCollectionEquality().hash(_this.surahNames),_this.firstAyahId,_this.lastAyahId,const DeepCollectionEquality().hash(_this.ayahIds));
}

@override
String toString() {
  final _this = this as MushafPageInfo;
  return 'MushafPageInfo(pageNumber: ${_this.pageNumber}, juzNumber: ${_this.juzNumber}, hizbNumber: ${_this.hizbNumber}, surahNumbers: ${_this.surahNumbers}, surahNames: ${_this.surahNames}, firstAyahId: ${_this.firstAyahId}, lastAyahId: ${_this.lastAyahId}, ayahIds: ${_this.ayahIds})';
}


}

/// @nodoc
abstract mixin class $MushafPageInfoCopyWith<$Res>  {
  factory $MushafPageInfoCopyWith(MushafPageInfo value, $Res Function(MushafPageInfo) _then) = _$MushafPageInfoCopyWithImpl;
@useResult
$Res call({
 int pageNumber, int juzNumber, int? hizbNumber, List<int> surahNumbers, List<String> surahNames, int firstAyahId, int lastAyahId, List<int> ayahIds
});




}
/// @nodoc
class _$MushafPageInfoCopyWithImpl<$Res>
    implements $MushafPageInfoCopyWith<$Res> {
  _$MushafPageInfoCopyWithImpl(this._self, this._then);

  final MushafPageInfo _self;
  final $Res Function(MushafPageInfo) _then;

/// Create a copy of MushafPageInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pageNumber = null,Object? juzNumber = null,Object? hizbNumber = freezed,Object? surahNumbers = null,Object? surahNames = null,Object? firstAyahId = null,Object? lastAyahId = null,Object? ayahIds = null,}) {
  return _then(MushafPageInfo(
pageNumber: null == pageNumber ? _self.pageNumber : pageNumber // ignore: cast_nullable_to_non_nullable
as int,juzNumber: null == juzNumber ? _self.juzNumber : juzNumber // ignore: cast_nullable_to_non_nullable
as int,hizbNumber: freezed == hizbNumber ? _self.hizbNumber : hizbNumber // ignore: cast_nullable_to_non_nullable
as int?,surahNumbers: null == surahNumbers ? _self.surahNumbers : surahNumbers // ignore: cast_nullable_to_non_nullable
as List<int>,surahNames: null == surahNames ? _self.surahNames : surahNames // ignore: cast_nullable_to_non_nullable
as List<String>,firstAyahId: null == firstAyahId ? _self.firstAyahId : firstAyahId // ignore: cast_nullable_to_non_nullable
as int,lastAyahId: null == lastAyahId ? _self.lastAyahId : lastAyahId // ignore: cast_nullable_to_non_nullable
as int,ayahIds: null == ayahIds ? _self.ayahIds : ayahIds // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [MushafPageInfo].
extension MushafPageInfoPatterns on MushafPageInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MushafPageInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MushafPageInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MushafPageInfo value)  $default,){
final _that = this;
switch (_that) {
case _MushafPageInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MushafPageInfo value)?  $default,){
final _that = this;
switch (_that) {
case _MushafPageInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int pageNumber,  int juzNumber,  int? hizbNumber,  List<int> surahNumbers,  List<String> surahNames,  int firstAyahId,  int lastAyahId,  List<int> ayahIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MushafPageInfo() when $default != null:
return $default(_that.pageNumber,_that.juzNumber,_that.hizbNumber,_that.surahNumbers,_that.surahNames,_that.firstAyahId,_that.lastAyahId,_that.ayahIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int pageNumber,  int juzNumber,  int? hizbNumber,  List<int> surahNumbers,  List<String> surahNames,  int firstAyahId,  int lastAyahId,  List<int> ayahIds)  $default,) {final _that = this;
switch (_that) {
case _MushafPageInfo():
return $default(_that.pageNumber,_that.juzNumber,_that.hizbNumber,_that.surahNumbers,_that.surahNames,_that.firstAyahId,_that.lastAyahId,_that.ayahIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int pageNumber,  int juzNumber,  int? hizbNumber,  List<int> surahNumbers,  List<String> surahNames,  int firstAyahId,  int lastAyahId,  List<int> ayahIds)?  $default,) {final _that = this;
switch (_that) {
case _MushafPageInfo() when $default != null:
return $default(_that.pageNumber,_that.juzNumber,_that.hizbNumber,_that.surahNumbers,_that.surahNames,_that.firstAyahId,_that.lastAyahId,_that.ayahIds);case _:
  return null;

}
}

}

/// @nodoc


class _MushafPageInfo extends MushafPageInfo {
   _MushafPageInfo({required this.pageNumber, required this.juzNumber, this.hizbNumber, required this.surahNumbers, required this.surahNames, required this.firstAyahId, required this.lastAyahId, required this.ayahIds}): super._();
  

/// The page number in the Mushaf (1-604).
@override final  int pageNumber;
/// The Juz (part) number for this page (1-30).
@override final  int juzNumber;
/// The Hizb of the first verse on this page (1-60), when known.
@override final  int? hizbNumber;
/// List of Surah numbers present on this page.
///
/// A page may contain multiple Surahs (e.g., the end of one
/// and the beginning of another). Ordered by appearance.
@override final  List<int> surahNumbers;
/// List of Surah names (Arabic glyphs) present on this page.
///
/// Corresponds to [surahNumbers] in the same order.
@override final  List<String> surahNames;
/// The global ID of the first Ayah on this page.
@override final  int firstAyahId;
/// The global ID of the last Ayah on this page.
@override final  int lastAyahId;
/// All Ayah IDs present on this page, in order.
@override final  List<int> ayahIds;

/// Create a copy of MushafPageInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MushafPageInfoCopyWith<_MushafPageInfo> get copyWith => __$MushafPageInfoCopyWithImpl<_MushafPageInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MushafPageInfo&&(identical(other.pageNumber, pageNumber) || other.pageNumber == pageNumber)&&(identical(other.juzNumber, juzNumber) || other.juzNumber == juzNumber)&&(identical(other.hizbNumber, hizbNumber) || other.hizbNumber == hizbNumber)&&const DeepCollectionEquality().equals(other.surahNumbers, surahNumbers)&&const DeepCollectionEquality().equals(other.surahNames, surahNames)&&(identical(other.firstAyahId, firstAyahId) || other.firstAyahId == firstAyahId)&&(identical(other.lastAyahId, lastAyahId) || other.lastAyahId == lastAyahId)&&const DeepCollectionEquality().equals(other.ayahIds, ayahIds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pageNumber,juzNumber,hizbNumber,const DeepCollectionEquality().hash(surahNumbers),const DeepCollectionEquality().hash(surahNames),firstAyahId,lastAyahId,const DeepCollectionEquality().hash(ayahIds));
}

@override
String toString() {
    return 'MushafPageInfo(pageNumber: $pageNumber, juzNumber: $juzNumber, hizbNumber: $hizbNumber, surahNumbers: $surahNumbers, surahNames: $surahNames, firstAyahId: $firstAyahId, lastAyahId: $lastAyahId, ayahIds: $ayahIds)';
}


}

/// @nodoc
abstract mixin class _$MushafPageInfoCopyWith<$Res> implements $MushafPageInfoCopyWith<$Res> {
  factory _$MushafPageInfoCopyWith(_MushafPageInfo value, $Res Function(_MushafPageInfo) _then) = __$MushafPageInfoCopyWithImpl;
@override @useResult
$Res call({
 int pageNumber, int juzNumber, int? hizbNumber, List<int> surahNumbers, List<String> surahNames, int firstAyahId, int lastAyahId, List<int> ayahIds
});




}
/// @nodoc
class __$MushafPageInfoCopyWithImpl<$Res>
    implements _$MushafPageInfoCopyWith<$Res> {
  __$MushafPageInfoCopyWithImpl(this._self, this._then);

  final _MushafPageInfo _self;
  final $Res Function(_MushafPageInfo) _then;

/// Create a copy of MushafPageInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pageNumber = null,Object? juzNumber = null,Object? hizbNumber = freezed,Object? surahNumbers = null,Object? surahNames = null,Object? firstAyahId = null,Object? lastAyahId = null,Object? ayahIds = null,}) {
  return _then(_MushafPageInfo(
pageNumber: null == pageNumber ? _self.pageNumber : pageNumber // ignore: cast_nullable_to_non_nullable
as int,juzNumber: null == juzNumber ? _self.juzNumber : juzNumber // ignore: cast_nullable_to_non_nullable
as int,hizbNumber: freezed == hizbNumber ? _self.hizbNumber : hizbNumber // ignore: cast_nullable_to_non_nullable
as int?,surahNumbers: null == surahNumbers ? _self.surahNumbers : surahNumbers // ignore: cast_nullable_to_non_nullable
as List<int>,surahNames: null == surahNames ? _self.surahNames : surahNames // ignore: cast_nullable_to_non_nullable
as List<String>,firstAyahId: null == firstAyahId ? _self.firstAyahId : firstAyahId // ignore: cast_nullable_to_non_nullable
as int,lastAyahId: null == lastAyahId ? _self.lastAyahId : lastAyahId // ignore: cast_nullable_to_non_nullable
as int,ayahIds: null == ayahIds ? _self.ayahIds : ayahIds // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}

// dart format on
