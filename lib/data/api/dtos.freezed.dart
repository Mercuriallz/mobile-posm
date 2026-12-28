// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TokensDto {

 String get accessToken; String get refreshToken; int get expiresIn;
/// Create a copy of TokensDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TokensDtoCopyWith<TokensDto> get copyWith => _$TokensDtoCopyWithImpl<TokensDto>(this as TokensDto, _$identity);

  /// Serializes this TokensDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TokensDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TokensDto&&(identical(other.accessToken, _this.accessToken) || other.accessToken == _this.accessToken)&&(identical(other.refreshToken, _this.refreshToken) || other.refreshToken == _this.refreshToken)&&(identical(other.expiresIn, _this.expiresIn) || other.expiresIn == _this.expiresIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TokensDto;
  return Object.hash(runtimeType,_this.accessToken,_this.refreshToken,_this.expiresIn);
}

@override
String toString() {
  final _this = this as TokensDto;
  return 'TokensDto(accessToken: ${_this.accessToken}, refreshToken: ${_this.refreshToken}, expiresIn: ${_this.expiresIn})';
}


}

/// @nodoc
abstract mixin class $TokensDtoCopyWith<$Res>  {
  factory $TokensDtoCopyWith(TokensDto value, $Res Function(TokensDto) _then) = _$TokensDtoCopyWithImpl;
@useResult
$Res call({
 String accessToken, String refreshToken, int expiresIn
});




}
/// @nodoc
class _$TokensDtoCopyWithImpl<$Res>
    implements $TokensDtoCopyWith<$Res> {
  _$TokensDtoCopyWithImpl(this._self, this._then);

  final TokensDto _self;
  final $Res Function(TokensDto) _then;

/// Create a copy of TokensDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accessToken = null,Object? refreshToken = null,Object? expiresIn = null,}) {
  return _then(TokensDto(
accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TokensDto].
extension TokensDtoPatterns on TokensDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TokensDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TokensDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TokensDto value)  $default,){
final _that = this;
switch (_that) {
case _TokensDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TokensDto value)?  $default,){
final _that = this;
switch (_that) {
case _TokensDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accessToken,  String refreshToken,  int expiresIn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TokensDto() when $default != null:
return $default(_that.accessToken,_that.refreshToken,_that.expiresIn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accessToken,  String refreshToken,  int expiresIn)  $default,) {final _that = this;
switch (_that) {
case _TokensDto():
return $default(_that.accessToken,_that.refreshToken,_that.expiresIn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accessToken,  String refreshToken,  int expiresIn)?  $default,) {final _that = this;
switch (_that) {
case _TokensDto() when $default != null:
return $default(_that.accessToken,_that.refreshToken,_that.expiresIn);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TokensDto implements TokensDto {
  const _TokensDto({required this.accessToken, required this.refreshToken, this.expiresIn = 0});
  factory _TokensDto.fromJson(Map<String, dynamic> json) => _$TokensDtoFromJson(json);

@override final  String accessToken;
@override final  String refreshToken;
@override@JsonKey() final  int expiresIn;

/// Create a copy of TokensDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TokensDtoCopyWith<_TokensDto> get copyWith => __$TokensDtoCopyWithImpl<_TokensDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TokensDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TokensDto&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.refreshToken, refreshToken) || other.refreshToken == refreshToken)&&(identical(other.expiresIn, expiresIn) || other.expiresIn == expiresIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,accessToken,refreshToken,expiresIn);
}

@override
String toString() {
    return 'TokensDto(accessToken: $accessToken, refreshToken: $refreshToken, expiresIn: $expiresIn)';
}


}

/// @nodoc
abstract mixin class _$TokensDtoCopyWith<$Res> implements $TokensDtoCopyWith<$Res> {
  factory _$TokensDtoCopyWith(_TokensDto value, $Res Function(_TokensDto) _then) = __$TokensDtoCopyWithImpl;
@override @useResult
$Res call({
 String accessToken, String refreshToken, int expiresIn
});




}
/// @nodoc
class __$TokensDtoCopyWithImpl<$Res>
    implements _$TokensDtoCopyWith<$Res> {
  __$TokensDtoCopyWithImpl(this._self, this._then);

  final _TokensDto _self;
  final $Res Function(_TokensDto) _then;

/// Create a copy of TokensDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accessToken = null,Object? refreshToken = null,Object? expiresIn = null,}) {
  return _then(_TokensDto(
accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,expiresIn: null == expiresIn ? _self.expiresIn : expiresIn // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$OutletSettingsDto {

 num? get taxPercent; bool? get taxInclusive; num? get servicePercent; String? get receiptHeader; String? get receiptFooter; String? get logoUrl;
/// Create a copy of OutletSettingsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OutletSettingsDtoCopyWith<OutletSettingsDto> get copyWith => _$OutletSettingsDtoCopyWithImpl<OutletSettingsDto>(this as OutletSettingsDto, _$identity);

  /// Serializes this OutletSettingsDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OutletSettingsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OutletSettingsDto&&(identical(other.taxPercent, _this.taxPercent) || other.taxPercent == _this.taxPercent)&&(identical(other.taxInclusive, _this.taxInclusive) || other.taxInclusive == _this.taxInclusive)&&(identical(other.servicePercent, _this.servicePercent) || other.servicePercent == _this.servicePercent)&&(identical(other.receiptHeader, _this.receiptHeader) || other.receiptHeader == _this.receiptHeader)&&(identical(other.receiptFooter, _this.receiptFooter) || other.receiptFooter == _this.receiptFooter)&&(identical(other.logoUrl, _this.logoUrl) || other.logoUrl == _this.logoUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OutletSettingsDto;
  return Object.hash(runtimeType,_this.taxPercent,_this.taxInclusive,_this.servicePercent,_this.receiptHeader,_this.receiptFooter,_this.logoUrl);
}

@override
String toString() {
  final _this = this as OutletSettingsDto;
  return 'OutletSettingsDto(taxPercent: ${_this.taxPercent}, taxInclusive: ${_this.taxInclusive}, servicePercent: ${_this.servicePercent}, receiptHeader: ${_this.receiptHeader}, receiptFooter: ${_this.receiptFooter}, logoUrl: ${_this.logoUrl})';
}


}

/// @nodoc
abstract mixin class $OutletSettingsDtoCopyWith<$Res>  {
  factory $OutletSettingsDtoCopyWith(OutletSettingsDto value, $Res Function(OutletSettingsDto) _then) = _$OutletSettingsDtoCopyWithImpl;
@useResult
$Res call({
 num? taxPercent, bool? taxInclusive, num? servicePercent, String? receiptHeader, String? receiptFooter, String? logoUrl
});




}
/// @nodoc
class _$OutletSettingsDtoCopyWithImpl<$Res>
    implements $OutletSettingsDtoCopyWith<$Res> {
  _$OutletSettingsDtoCopyWithImpl(this._self, this._then);

  final OutletSettingsDto _self;
  final $Res Function(OutletSettingsDto) _then;

/// Create a copy of OutletSettingsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? taxPercent = freezed,Object? taxInclusive = freezed,Object? servicePercent = freezed,Object? receiptHeader = freezed,Object? receiptFooter = freezed,Object? logoUrl = freezed,}) {
  return _then(OutletSettingsDto(
taxPercent: freezed == taxPercent ? _self.taxPercent : taxPercent // ignore: cast_nullable_to_non_nullable
as num?,taxInclusive: freezed == taxInclusive ? _self.taxInclusive : taxInclusive // ignore: cast_nullable_to_non_nullable
as bool?,servicePercent: freezed == servicePercent ? _self.servicePercent : servicePercent // ignore: cast_nullable_to_non_nullable
as num?,receiptHeader: freezed == receiptHeader ? _self.receiptHeader : receiptHeader // ignore: cast_nullable_to_non_nullable
as String?,receiptFooter: freezed == receiptFooter ? _self.receiptFooter : receiptFooter // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OutletSettingsDto].
extension OutletSettingsDtoPatterns on OutletSettingsDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OutletSettingsDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OutletSettingsDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OutletSettingsDto value)  $default,){
final _that = this;
switch (_that) {
case _OutletSettingsDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OutletSettingsDto value)?  $default,){
final _that = this;
switch (_that) {
case _OutletSettingsDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( num? taxPercent,  bool? taxInclusive,  num? servicePercent,  String? receiptHeader,  String? receiptFooter,  String? logoUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OutletSettingsDto() when $default != null:
return $default(_that.taxPercent,_that.taxInclusive,_that.servicePercent,_that.receiptHeader,_that.receiptFooter,_that.logoUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( num? taxPercent,  bool? taxInclusive,  num? servicePercent,  String? receiptHeader,  String? receiptFooter,  String? logoUrl)  $default,) {final _that = this;
switch (_that) {
case _OutletSettingsDto():
return $default(_that.taxPercent,_that.taxInclusive,_that.servicePercent,_that.receiptHeader,_that.receiptFooter,_that.logoUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( num? taxPercent,  bool? taxInclusive,  num? servicePercent,  String? receiptHeader,  String? receiptFooter,  String? logoUrl)?  $default,) {final _that = this;
switch (_that) {
case _OutletSettingsDto() when $default != null:
return $default(_that.taxPercent,_that.taxInclusive,_that.servicePercent,_that.receiptHeader,_that.receiptFooter,_that.logoUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OutletSettingsDto implements OutletSettingsDto {
  const _OutletSettingsDto({this.taxPercent, this.taxInclusive, this.servicePercent, this.receiptHeader, this.receiptFooter, this.logoUrl});
  factory _OutletSettingsDto.fromJson(Map<String, dynamic> json) => _$OutletSettingsDtoFromJson(json);

@override final  num? taxPercent;
@override final  bool? taxInclusive;
@override final  num? servicePercent;
@override final  String? receiptHeader;
@override final  String? receiptFooter;
@override final  String? logoUrl;

/// Create a copy of OutletSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OutletSettingsDtoCopyWith<_OutletSettingsDto> get copyWith => __$OutletSettingsDtoCopyWithImpl<_OutletSettingsDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OutletSettingsDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OutletSettingsDto&&(identical(other.taxPercent, taxPercent) || other.taxPercent == taxPercent)&&(identical(other.taxInclusive, taxInclusive) || other.taxInclusive == taxInclusive)&&(identical(other.servicePercent, servicePercent) || other.servicePercent == servicePercent)&&(identical(other.receiptHeader, receiptHeader) || other.receiptHeader == receiptHeader)&&(identical(other.receiptFooter, receiptFooter) || other.receiptFooter == receiptFooter)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,taxPercent,taxInclusive,servicePercent,receiptHeader,receiptFooter,logoUrl);
}

@override
String toString() {
    return 'OutletSettingsDto(taxPercent: $taxPercent, taxInclusive: $taxInclusive, servicePercent: $servicePercent, receiptHeader: $receiptHeader, receiptFooter: $receiptFooter, logoUrl: $logoUrl)';
}


}

/// @nodoc
abstract mixin class _$OutletSettingsDtoCopyWith<$Res> implements $OutletSettingsDtoCopyWith<$Res> {
  factory _$OutletSettingsDtoCopyWith(_OutletSettingsDto value, $Res Function(_OutletSettingsDto) _then) = __$OutletSettingsDtoCopyWithImpl;
@override @useResult
$Res call({
 num? taxPercent, bool? taxInclusive, num? servicePercent, String? receiptHeader, String? receiptFooter, String? logoUrl
});




}
/// @nodoc
class __$OutletSettingsDtoCopyWithImpl<$Res>
    implements _$OutletSettingsDtoCopyWith<$Res> {
  __$OutletSettingsDtoCopyWithImpl(this._self, this._then);

  final _OutletSettingsDto _self;
  final $Res Function(_OutletSettingsDto) _then;

/// Create a copy of OutletSettingsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? taxPercent = freezed,Object? taxInclusive = freezed,Object? servicePercent = freezed,Object? receiptHeader = freezed,Object? receiptFooter = freezed,Object? logoUrl = freezed,}) {
  return _then(_OutletSettingsDto(
taxPercent: freezed == taxPercent ? _self.taxPercent : taxPercent // ignore: cast_nullable_to_non_nullable
as num?,taxInclusive: freezed == taxInclusive ? _self.taxInclusive : taxInclusive // ignore: cast_nullable_to_non_nullable
as bool?,servicePercent: freezed == servicePercent ? _self.servicePercent : servicePercent // ignore: cast_nullable_to_non_nullable
as num?,receiptHeader: freezed == receiptHeader ? _self.receiptHeader : receiptHeader // ignore: cast_nullable_to_non_nullable
as String?,receiptFooter: freezed == receiptFooter ? _self.receiptFooter : receiptFooter // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OutletDto {

 String get id; String get code; String get name; String? get address; String? get phone; String get timezone; OutletSettingsDto get settings;
/// Create a copy of OutletDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OutletDtoCopyWith<OutletDto> get copyWith => _$OutletDtoCopyWithImpl<OutletDto>(this as OutletDto, _$identity);

  /// Serializes this OutletDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OutletDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OutletDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.timezone, _this.timezone) || other.timezone == _this.timezone)&&(identical(other.settings, _this.settings) || other.settings == _this.settings));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OutletDto;
  return Object.hash(runtimeType,_this.id,_this.code,_this.name,_this.address,_this.phone,_this.timezone,_this.settings);
}

@override
String toString() {
  final _this = this as OutletDto;
  return 'OutletDto(id: ${_this.id}, code: ${_this.code}, name: ${_this.name}, address: ${_this.address}, phone: ${_this.phone}, timezone: ${_this.timezone}, settings: ${_this.settings})';
}


}

/// @nodoc
abstract mixin class $OutletDtoCopyWith<$Res>  {
  factory $OutletDtoCopyWith(OutletDto value, $Res Function(OutletDto) _then) = _$OutletDtoCopyWithImpl;
@useResult
$Res call({
 String id, String code, String name, String? address, String? phone, String timezone, OutletSettingsDto settings
});


$OutletSettingsDtoCopyWith<$Res> get settings;

}
/// @nodoc
class _$OutletDtoCopyWithImpl<$Res>
    implements $OutletDtoCopyWith<$Res> {
  _$OutletDtoCopyWithImpl(this._self, this._then);

  final OutletDto _self;
  final $Res Function(OutletDto) _then;

/// Create a copy of OutletDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? code = null,Object? name = null,Object? address = freezed,Object? phone = freezed,Object? timezone = null,Object? settings = null,}) {
  return _then(OutletDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as OutletSettingsDto,
  ));
}
/// Create a copy of OutletDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OutletSettingsDtoCopyWith<$Res> get settings {
  
  return $OutletSettingsDtoCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}


/// Adds pattern-matching-related methods to [OutletDto].
extension OutletDtoPatterns on OutletDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OutletDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OutletDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OutletDto value)  $default,){
final _that = this;
switch (_that) {
case _OutletDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OutletDto value)?  $default,){
final _that = this;
switch (_that) {
case _OutletDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String code,  String name,  String? address,  String? phone,  String timezone,  OutletSettingsDto settings)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OutletDto() when $default != null:
return $default(_that.id,_that.code,_that.name,_that.address,_that.phone,_that.timezone,_that.settings);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String code,  String name,  String? address,  String? phone,  String timezone,  OutletSettingsDto settings)  $default,) {final _that = this;
switch (_that) {
case _OutletDto():
return $default(_that.id,_that.code,_that.name,_that.address,_that.phone,_that.timezone,_that.settings);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String code,  String name,  String? address,  String? phone,  String timezone,  OutletSettingsDto settings)?  $default,) {final _that = this;
switch (_that) {
case _OutletDto() when $default != null:
return $default(_that.id,_that.code,_that.name,_that.address,_that.phone,_that.timezone,_that.settings);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OutletDto implements OutletDto {
  const _OutletDto({required this.id, required this.code, required this.name, this.address, this.phone, this.timezone = 'Asia/Jakarta', this.settings = const OutletSettingsDto()});
  factory _OutletDto.fromJson(Map<String, dynamic> json) => _$OutletDtoFromJson(json);

@override final  String id;
@override final  String code;
@override final  String name;
@override final  String? address;
@override final  String? phone;
@override@JsonKey() final  String timezone;
@override@JsonKey() final  OutletSettingsDto settings;

/// Create a copy of OutletDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OutletDtoCopyWith<_OutletDto> get copyWith => __$OutletDtoCopyWithImpl<_OutletDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OutletDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OutletDto&&(identical(other.id, id) || other.id == id)&&(identical(other.code, code) || other.code == code)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.settings, settings) || other.settings == settings));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,code,name,address,phone,timezone,settings);
}

@override
String toString() {
    return 'OutletDto(id: $id, code: $code, name: $name, address: $address, phone: $phone, timezone: $timezone, settings: $settings)';
}


}

/// @nodoc
abstract mixin class _$OutletDtoCopyWith<$Res> implements $OutletDtoCopyWith<$Res> {
  factory _$OutletDtoCopyWith(_OutletDto value, $Res Function(_OutletDto) _then) = __$OutletDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String code, String name, String? address, String? phone, String timezone, OutletSettingsDto settings
});


@override $OutletSettingsDtoCopyWith<$Res> get settings;

}
/// @nodoc
class __$OutletDtoCopyWithImpl<$Res>
    implements _$OutletDtoCopyWith<$Res> {
  __$OutletDtoCopyWithImpl(this._self, this._then);

  final _OutletDto _self;
  final $Res Function(_OutletDto) _then;

/// Create a copy of OutletDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? code = null,Object? name = null,Object? address = freezed,Object? phone = freezed,Object? timezone = null,Object? settings = null,}) {
  return _then(_OutletDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as OutletSettingsDto,
  ));
}

/// Create a copy of OutletDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OutletSettingsDtoCopyWith<$Res> get settings {
  
  return $OutletSettingsDtoCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}


/// @nodoc
mixin _$CategoryDto {

 String get id; String get name; int get sortOrder; int get version; DateTime? get deletedAt;
/// Create a copy of CategoryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CategoryDtoCopyWith<CategoryDto> get copyWith => _$CategoryDtoCopyWithImpl<CategoryDto>(this as CategoryDto, _$identity);

  /// Serializes this CategoryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CategoryDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CategoryDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CategoryDto;
  return Object.hash(runtimeType,_this.id,_this.name,_this.sortOrder,_this.version,_this.deletedAt);
}

@override
String toString() {
  final _this = this as CategoryDto;
  return 'CategoryDto(id: ${_this.id}, name: ${_this.name}, sortOrder: ${_this.sortOrder}, version: ${_this.version}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $CategoryDtoCopyWith<$Res>  {
  factory $CategoryDtoCopyWith(CategoryDto value, $Res Function(CategoryDto) _then) = _$CategoryDtoCopyWithImpl;
@useResult
$Res call({
 String id, String name, int sortOrder, int version, DateTime? deletedAt
});




}
/// @nodoc
class _$CategoryDtoCopyWithImpl<$Res>
    implements $CategoryDtoCopyWith<$Res> {
  _$CategoryDtoCopyWithImpl(this._self, this._then);

  final CategoryDto _self;
  final $Res Function(CategoryDto) _then;

/// Create a copy of CategoryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(CategoryDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CategoryDto].
extension CategoryDtoPatterns on CategoryDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CategoryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CategoryDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CategoryDto value)  $default,){
final _that = this;
switch (_that) {
case _CategoryDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CategoryDto value)?  $default,){
final _that = this;
switch (_that) {
case _CategoryDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int sortOrder,  int version,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CategoryDto() when $default != null:
return $default(_that.id,_that.name,_that.sortOrder,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int sortOrder,  int version,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _CategoryDto():
return $default(_that.id,_that.name,_that.sortOrder,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int sortOrder,  int version,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _CategoryDto() when $default != null:
return $default(_that.id,_that.name,_that.sortOrder,_that.version,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CategoryDto implements CategoryDto {
  const _CategoryDto({required this.id, required this.name, this.sortOrder = 0, this.version = 1, this.deletedAt});
  factory _CategoryDto.fromJson(Map<String, dynamic> json) => _$CategoryDtoFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  int sortOrder;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;

/// Create a copy of CategoryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CategoryDtoCopyWith<_CategoryDto> get copyWith => __$CategoryDtoCopyWithImpl<_CategoryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CategoryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CategoryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,sortOrder,version,deletedAt);
}

@override
String toString() {
    return 'CategoryDto(id: $id, name: $name, sortOrder: $sortOrder, version: $version, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$CategoryDtoCopyWith<$Res> implements $CategoryDtoCopyWith<$Res> {
  factory _$CategoryDtoCopyWith(_CategoryDto value, $Res Function(_CategoryDto) _then) = __$CategoryDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int sortOrder, int version, DateTime? deletedAt
});




}
/// @nodoc
class __$CategoryDtoCopyWithImpl<$Res>
    implements _$CategoryDtoCopyWith<$Res> {
  __$CategoryDtoCopyWithImpl(this._self, this._then);

  final _CategoryDto _self;
  final $Res Function(_CategoryDto) _then;

/// Create a copy of CategoryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(_CategoryDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$VariantDto {

 String get id; String get productId; String get name; String? get sku; String? get barcode; int get price; bool get isActive; int get sortOrder; int get version; DateTime? get deletedAt;
/// Create a copy of VariantDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VariantDtoCopyWith<VariantDto> get copyWith => _$VariantDtoCopyWithImpl<VariantDto>(this as VariantDto, _$identity);

  /// Serializes this VariantDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VariantDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VariantDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.sku, _this.sku) || other.sku == _this.sku)&&(identical(other.barcode, _this.barcode) || other.barcode == _this.barcode)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VariantDto;
  return Object.hash(runtimeType,_this.id,_this.productId,_this.name,_this.sku,_this.barcode,_this.price,_this.isActive,_this.sortOrder,_this.version,_this.deletedAt);
}

@override
String toString() {
  final _this = this as VariantDto;
  return 'VariantDto(id: ${_this.id}, productId: ${_this.productId}, name: ${_this.name}, sku: ${_this.sku}, barcode: ${_this.barcode}, price: ${_this.price}, isActive: ${_this.isActive}, sortOrder: ${_this.sortOrder}, version: ${_this.version}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $VariantDtoCopyWith<$Res>  {
  factory $VariantDtoCopyWith(VariantDto value, $Res Function(VariantDto) _then) = _$VariantDtoCopyWithImpl;
@useResult
$Res call({
 String id, String productId, String name, String? sku, String? barcode, int price, bool isActive, int sortOrder, int version, DateTime? deletedAt
});




}
/// @nodoc
class _$VariantDtoCopyWithImpl<$Res>
    implements $VariantDtoCopyWith<$Res> {
  _$VariantDtoCopyWithImpl(this._self, this._then);

  final VariantDto _self;
  final $Res Function(VariantDto) _then;

/// Create a copy of VariantDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? productId = null,Object? name = null,Object? sku = freezed,Object? barcode = freezed,Object? price = null,Object? isActive = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(VariantDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [VariantDto].
extension VariantDtoPatterns on VariantDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VariantDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VariantDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VariantDto value)  $default,){
final _that = this;
switch (_that) {
case _VariantDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VariantDto value)?  $default,){
final _that = this;
switch (_that) {
case _VariantDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String productId,  String name,  String? sku,  String? barcode,  int price,  bool isActive,  int sortOrder,  int version,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VariantDto() when $default != null:
return $default(_that.id,_that.productId,_that.name,_that.sku,_that.barcode,_that.price,_that.isActive,_that.sortOrder,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String productId,  String name,  String? sku,  String? barcode,  int price,  bool isActive,  int sortOrder,  int version,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _VariantDto():
return $default(_that.id,_that.productId,_that.name,_that.sku,_that.barcode,_that.price,_that.isActive,_that.sortOrder,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String productId,  String name,  String? sku,  String? barcode,  int price,  bool isActive,  int sortOrder,  int version,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _VariantDto() when $default != null:
return $default(_that.id,_that.productId,_that.name,_that.sku,_that.barcode,_that.price,_that.isActive,_that.sortOrder,_that.version,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VariantDto implements VariantDto {
  const _VariantDto({required this.id, required this.productId, required this.name, this.sku, this.barcode, required this.price, this.isActive = true, this.sortOrder = 0, this.version = 1, this.deletedAt});
  factory _VariantDto.fromJson(Map<String, dynamic> json) => _$VariantDtoFromJson(json);

@override final  String id;
@override final  String productId;
@override final  String name;
@override final  String? sku;
@override final  String? barcode;
@override final  int price;
@override@JsonKey() final  bool isActive;
@override@JsonKey() final  int sortOrder;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;

/// Create a copy of VariantDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VariantDtoCopyWith<_VariantDto> get copyWith => __$VariantDtoCopyWithImpl<_VariantDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VariantDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VariantDto&&(identical(other.id, id) || other.id == id)&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.name, name) || other.name == name)&&(identical(other.sku, sku) || other.sku == sku)&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.price, price) || other.price == price)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,productId,name,sku,barcode,price,isActive,sortOrder,version,deletedAt);
}

@override
String toString() {
    return 'VariantDto(id: $id, productId: $productId, name: $name, sku: $sku, barcode: $barcode, price: $price, isActive: $isActive, sortOrder: $sortOrder, version: $version, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$VariantDtoCopyWith<$Res> implements $VariantDtoCopyWith<$Res> {
  factory _$VariantDtoCopyWith(_VariantDto value, $Res Function(_VariantDto) _then) = __$VariantDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String productId, String name, String? sku, String? barcode, int price, bool isActive, int sortOrder, int version, DateTime? deletedAt
});




}
/// @nodoc
class __$VariantDtoCopyWithImpl<$Res>
    implements _$VariantDtoCopyWith<$Res> {
  __$VariantDtoCopyWithImpl(this._self, this._then);

  final _VariantDto _self;
  final $Res Function(_VariantDto) _then;

/// Create a copy of VariantDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? productId = null,Object? name = null,Object? sku = freezed,Object? barcode = freezed,Object? price = null,Object? isActive = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(_VariantDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$ModifierOptionDto {

 String get id; String get groupId; String get name; int get priceDelta; bool get isActive; int get sortOrder; int get version; DateTime? get deletedAt;
/// Create a copy of ModifierOptionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModifierOptionDtoCopyWith<ModifierOptionDto> get copyWith => _$ModifierOptionDtoCopyWithImpl<ModifierOptionDto>(this as ModifierOptionDto, _$identity);

  /// Serializes this ModifierOptionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ModifierOptionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModifierOptionDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceDelta, _this.priceDelta) || other.priceDelta == _this.priceDelta)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ModifierOptionDto;
  return Object.hash(runtimeType,_this.id,_this.groupId,_this.name,_this.priceDelta,_this.isActive,_this.sortOrder,_this.version,_this.deletedAt);
}

@override
String toString() {
  final _this = this as ModifierOptionDto;
  return 'ModifierOptionDto(id: ${_this.id}, groupId: ${_this.groupId}, name: ${_this.name}, priceDelta: ${_this.priceDelta}, isActive: ${_this.isActive}, sortOrder: ${_this.sortOrder}, version: ${_this.version}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $ModifierOptionDtoCopyWith<$Res>  {
  factory $ModifierOptionDtoCopyWith(ModifierOptionDto value, $Res Function(ModifierOptionDto) _then) = _$ModifierOptionDtoCopyWithImpl;
@useResult
$Res call({
 String id, String groupId, String name, int priceDelta, bool isActive, int sortOrder, int version, DateTime? deletedAt
});




}
/// @nodoc
class _$ModifierOptionDtoCopyWithImpl<$Res>
    implements $ModifierOptionDtoCopyWith<$Res> {
  _$ModifierOptionDtoCopyWithImpl(this._self, this._then);

  final ModifierOptionDto _self;
  final $Res Function(ModifierOptionDto) _then;

/// Create a copy of ModifierOptionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? groupId = null,Object? name = null,Object? priceDelta = null,Object? isActive = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(ModifierOptionDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceDelta: null == priceDelta ? _self.priceDelta : priceDelta // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ModifierOptionDto].
extension ModifierOptionDtoPatterns on ModifierOptionDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ModifierOptionDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ModifierOptionDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ModifierOptionDto value)  $default,){
final _that = this;
switch (_that) {
case _ModifierOptionDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ModifierOptionDto value)?  $default,){
final _that = this;
switch (_that) {
case _ModifierOptionDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String groupId,  String name,  int priceDelta,  bool isActive,  int sortOrder,  int version,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ModifierOptionDto() when $default != null:
return $default(_that.id,_that.groupId,_that.name,_that.priceDelta,_that.isActive,_that.sortOrder,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String groupId,  String name,  int priceDelta,  bool isActive,  int sortOrder,  int version,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _ModifierOptionDto():
return $default(_that.id,_that.groupId,_that.name,_that.priceDelta,_that.isActive,_that.sortOrder,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String groupId,  String name,  int priceDelta,  bool isActive,  int sortOrder,  int version,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _ModifierOptionDto() when $default != null:
return $default(_that.id,_that.groupId,_that.name,_that.priceDelta,_that.isActive,_that.sortOrder,_that.version,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ModifierOptionDto implements ModifierOptionDto {
  const _ModifierOptionDto({required this.id, required this.groupId, required this.name, this.priceDelta = 0, this.isActive = true, this.sortOrder = 0, this.version = 1, this.deletedAt});
  factory _ModifierOptionDto.fromJson(Map<String, dynamic> json) => _$ModifierOptionDtoFromJson(json);

@override final  String id;
@override final  String groupId;
@override final  String name;
@override@JsonKey() final  int priceDelta;
@override@JsonKey() final  bool isActive;
@override@JsonKey() final  int sortOrder;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;

/// Create a copy of ModifierOptionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModifierOptionDtoCopyWith<_ModifierOptionDto> get copyWith => __$ModifierOptionDtoCopyWithImpl<_ModifierOptionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModifierOptionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModifierOptionDto&&(identical(other.id, id) || other.id == id)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.name, name) || other.name == name)&&(identical(other.priceDelta, priceDelta) || other.priceDelta == priceDelta)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,groupId,name,priceDelta,isActive,sortOrder,version,deletedAt);
}

@override
String toString() {
    return 'ModifierOptionDto(id: $id, groupId: $groupId, name: $name, priceDelta: $priceDelta, isActive: $isActive, sortOrder: $sortOrder, version: $version, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$ModifierOptionDtoCopyWith<$Res> implements $ModifierOptionDtoCopyWith<$Res> {
  factory _$ModifierOptionDtoCopyWith(_ModifierOptionDto value, $Res Function(_ModifierOptionDto) _then) = __$ModifierOptionDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String groupId, String name, int priceDelta, bool isActive, int sortOrder, int version, DateTime? deletedAt
});




}
/// @nodoc
class __$ModifierOptionDtoCopyWithImpl<$Res>
    implements _$ModifierOptionDtoCopyWith<$Res> {
  __$ModifierOptionDtoCopyWithImpl(this._self, this._then);

  final _ModifierOptionDto _self;
  final $Res Function(_ModifierOptionDto) _then;

/// Create a copy of ModifierOptionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? groupId = null,Object? name = null,Object? priceDelta = null,Object? isActive = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(_ModifierOptionDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceDelta: null == priceDelta ? _self.priceDelta : priceDelta // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$ModifierGroupDto {

 String get id; String get name; bool get required; int get minSelect; int get maxSelect; int get sortOrder; int get version; DateTime? get deletedAt; List<ModifierOptionDto> get options;
/// Create a copy of ModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModifierGroupDtoCopyWith<ModifierGroupDto> get copyWith => _$ModifierGroupDtoCopyWithImpl<ModifierGroupDto>(this as ModifierGroupDto, _$identity);

  /// Serializes this ModifierGroupDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ModifierGroupDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModifierGroupDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.required, _this.required) || other.required == _this.required)&&(identical(other.minSelect, _this.minSelect) || other.minSelect == _this.minSelect)&&(identical(other.maxSelect, _this.maxSelect) || other.maxSelect == _this.maxSelect)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt)&&const DeepCollectionEquality().equals(other.options, _this.options));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ModifierGroupDto;
  return Object.hash(runtimeType,_this.id,_this.name,_this.required,_this.minSelect,_this.maxSelect,_this.sortOrder,_this.version,_this.deletedAt,const DeepCollectionEquality().hash(_this.options));
}

@override
String toString() {
  final _this = this as ModifierGroupDto;
  return 'ModifierGroupDto(id: ${_this.id}, name: ${_this.name}, required: ${_this.required}, minSelect: ${_this.minSelect}, maxSelect: ${_this.maxSelect}, sortOrder: ${_this.sortOrder}, version: ${_this.version}, deletedAt: ${_this.deletedAt}, options: ${_this.options})';
}


}

/// @nodoc
abstract mixin class $ModifierGroupDtoCopyWith<$Res>  {
  factory $ModifierGroupDtoCopyWith(ModifierGroupDto value, $Res Function(ModifierGroupDto) _then) = _$ModifierGroupDtoCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool required, int minSelect, int maxSelect, int sortOrder, int version, DateTime? deletedAt, List<ModifierOptionDto> options
});




}
/// @nodoc
class _$ModifierGroupDtoCopyWithImpl<$Res>
    implements $ModifierGroupDtoCopyWith<$Res> {
  _$ModifierGroupDtoCopyWithImpl(this._self, this._then);

  final ModifierGroupDto _self;
  final $Res Function(ModifierGroupDto) _then;

/// Create a copy of ModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? required = null,Object? minSelect = null,Object? maxSelect = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,Object? options = null,}) {
  return _then(ModifierGroupDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,required: null == required ? _self.required : required // ignore: cast_nullable_to_non_nullable
as bool,minSelect: null == minSelect ? _self.minSelect : minSelect // ignore: cast_nullable_to_non_nullable
as int,maxSelect: null == maxSelect ? _self.maxSelect : maxSelect // ignore: cast_nullable_to_non_nullable
as int,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as List<ModifierOptionDto>,
  ));
}

}


/// Adds pattern-matching-related methods to [ModifierGroupDto].
extension ModifierGroupDtoPatterns on ModifierGroupDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ModifierGroupDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ModifierGroupDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ModifierGroupDto value)  $default,){
final _that = this;
switch (_that) {
case _ModifierGroupDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ModifierGroupDto value)?  $default,){
final _that = this;
switch (_that) {
case _ModifierGroupDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool required,  int minSelect,  int maxSelect,  int sortOrder,  int version,  DateTime? deletedAt,  List<ModifierOptionDto> options)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ModifierGroupDto() when $default != null:
return $default(_that.id,_that.name,_that.required,_that.minSelect,_that.maxSelect,_that.sortOrder,_that.version,_that.deletedAt,_that.options);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool required,  int minSelect,  int maxSelect,  int sortOrder,  int version,  DateTime? deletedAt,  List<ModifierOptionDto> options)  $default,) {final _that = this;
switch (_that) {
case _ModifierGroupDto():
return $default(_that.id,_that.name,_that.required,_that.minSelect,_that.maxSelect,_that.sortOrder,_that.version,_that.deletedAt,_that.options);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool required,  int minSelect,  int maxSelect,  int sortOrder,  int version,  DateTime? deletedAt,  List<ModifierOptionDto> options)?  $default,) {final _that = this;
switch (_that) {
case _ModifierGroupDto() when $default != null:
return $default(_that.id,_that.name,_that.required,_that.minSelect,_that.maxSelect,_that.sortOrder,_that.version,_that.deletedAt,_that.options);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ModifierGroupDto implements ModifierGroupDto {
  const _ModifierGroupDto({required this.id, required this.name, this.required = false, this.minSelect = 0, this.maxSelect = 1, this.sortOrder = 0, this.version = 1, this.deletedAt,  List<ModifierOptionDto> options = const <ModifierOptionDto>[]}): _options = options;
  factory _ModifierGroupDto.fromJson(Map<String, dynamic> json) => _$ModifierGroupDtoFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  bool required;
@override@JsonKey() final  int minSelect;
@override@JsonKey() final  int maxSelect;
@override@JsonKey() final  int sortOrder;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;
 final  List<ModifierOptionDto> _options;
@override@JsonKey() List<ModifierOptionDto> get options {
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_options);
}


/// Create a copy of ModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModifierGroupDtoCopyWith<_ModifierGroupDto> get copyWith => __$ModifierGroupDtoCopyWithImpl<_ModifierGroupDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModifierGroupDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModifierGroupDto&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.required, required) || other.required == required)&&(identical(other.minSelect, minSelect) || other.minSelect == minSelect)&&(identical(other.maxSelect, maxSelect) || other.maxSelect == maxSelect)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt)&&const DeepCollectionEquality().equals(other.options, _options));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,required,minSelect,maxSelect,sortOrder,version,deletedAt,const DeepCollectionEquality().hash(_options));
}

@override
String toString() {
    return 'ModifierGroupDto(id: $id, name: $name, required: $required, minSelect: $minSelect, maxSelect: $maxSelect, sortOrder: $sortOrder, version: $version, deletedAt: $deletedAt, options: $options)';
}


}

/// @nodoc
abstract mixin class _$ModifierGroupDtoCopyWith<$Res> implements $ModifierGroupDtoCopyWith<$Res> {
  factory _$ModifierGroupDtoCopyWith(_ModifierGroupDto value, $Res Function(_ModifierGroupDto) _then) = __$ModifierGroupDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool required, int minSelect, int maxSelect, int sortOrder, int version, DateTime? deletedAt, List<ModifierOptionDto> options
});




}
/// @nodoc
class __$ModifierGroupDtoCopyWithImpl<$Res>
    implements _$ModifierGroupDtoCopyWith<$Res> {
  __$ModifierGroupDtoCopyWithImpl(this._self, this._then);

  final _ModifierGroupDto _self;
  final $Res Function(_ModifierGroupDto) _then;

/// Create a copy of ModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? required = null,Object? minSelect = null,Object? maxSelect = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,Object? options = null,}) {
  return _then(_ModifierGroupDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,required: null == required ? _self.required : required // ignore: cast_nullable_to_non_nullable
as bool,minSelect: null == minSelect ? _self.minSelect : minSelect // ignore: cast_nullable_to_non_nullable
as int,maxSelect: null == maxSelect ? _self.maxSelect : maxSelect // ignore: cast_nullable_to_non_nullable
as int,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,options: null == options ? _self._options : options // ignore: cast_nullable_to_non_nullable
as List<ModifierOptionDto>,
  ));
}


}


/// @nodoc
mixin _$ProductModifierGroupDto {

 String get id; String get productId; String get groupId; int get sortOrder; int get version; DateTime? get deletedAt; ModifierGroupDto get group;
/// Create a copy of ProductModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductModifierGroupDtoCopyWith<ProductModifierGroupDto> get copyWith => _$ProductModifierGroupDtoCopyWithImpl<ProductModifierGroupDto>(this as ProductModifierGroupDto, _$identity);

  /// Serializes this ProductModifierGroupDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ProductModifierGroupDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductModifierGroupDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt)&&(identical(other.group, _this.group) || other.group == _this.group));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ProductModifierGroupDto;
  return Object.hash(runtimeType,_this.id,_this.productId,_this.groupId,_this.sortOrder,_this.version,_this.deletedAt,_this.group);
}

@override
String toString() {
  final _this = this as ProductModifierGroupDto;
  return 'ProductModifierGroupDto(id: ${_this.id}, productId: ${_this.productId}, groupId: ${_this.groupId}, sortOrder: ${_this.sortOrder}, version: ${_this.version}, deletedAt: ${_this.deletedAt}, group: ${_this.group})';
}


}

/// @nodoc
abstract mixin class $ProductModifierGroupDtoCopyWith<$Res>  {
  factory $ProductModifierGroupDtoCopyWith(ProductModifierGroupDto value, $Res Function(ProductModifierGroupDto) _then) = _$ProductModifierGroupDtoCopyWithImpl;
@useResult
$Res call({
 String id, String productId, String groupId, int sortOrder, int version, DateTime? deletedAt, ModifierGroupDto group
});


$ModifierGroupDtoCopyWith<$Res> get group;

}
/// @nodoc
class _$ProductModifierGroupDtoCopyWithImpl<$Res>
    implements $ProductModifierGroupDtoCopyWith<$Res> {
  _$ProductModifierGroupDtoCopyWithImpl(this._self, this._then);

  final ProductModifierGroupDto _self;
  final $Res Function(ProductModifierGroupDto) _then;

/// Create a copy of ProductModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? productId = null,Object? groupId = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,Object? group = null,}) {
  return _then(ProductModifierGroupDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as ModifierGroupDto,
  ));
}
/// Create a copy of ProductModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ModifierGroupDtoCopyWith<$Res> get group {
  
  return $ModifierGroupDtoCopyWith<$Res>(_self.group, (value) {
    return _then(_self.copyWith(group: value));
  });
}
}


/// Adds pattern-matching-related methods to [ProductModifierGroupDto].
extension ProductModifierGroupDtoPatterns on ProductModifierGroupDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductModifierGroupDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductModifierGroupDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductModifierGroupDto value)  $default,){
final _that = this;
switch (_that) {
case _ProductModifierGroupDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductModifierGroupDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProductModifierGroupDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String productId,  String groupId,  int sortOrder,  int version,  DateTime? deletedAt,  ModifierGroupDto group)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductModifierGroupDto() when $default != null:
return $default(_that.id,_that.productId,_that.groupId,_that.sortOrder,_that.version,_that.deletedAt,_that.group);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String productId,  String groupId,  int sortOrder,  int version,  DateTime? deletedAt,  ModifierGroupDto group)  $default,) {final _that = this;
switch (_that) {
case _ProductModifierGroupDto():
return $default(_that.id,_that.productId,_that.groupId,_that.sortOrder,_that.version,_that.deletedAt,_that.group);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String productId,  String groupId,  int sortOrder,  int version,  DateTime? deletedAt,  ModifierGroupDto group)?  $default,) {final _that = this;
switch (_that) {
case _ProductModifierGroupDto() when $default != null:
return $default(_that.id,_that.productId,_that.groupId,_that.sortOrder,_that.version,_that.deletedAt,_that.group);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProductModifierGroupDto implements ProductModifierGroupDto {
  const _ProductModifierGroupDto({required this.id, required this.productId, required this.groupId, this.sortOrder = 0, this.version = 1, this.deletedAt, required this.group});
  factory _ProductModifierGroupDto.fromJson(Map<String, dynamic> json) => _$ProductModifierGroupDtoFromJson(json);

@override final  String id;
@override final  String productId;
@override final  String groupId;
@override@JsonKey() final  int sortOrder;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;
@override final  ModifierGroupDto group;

/// Create a copy of ProductModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductModifierGroupDtoCopyWith<_ProductModifierGroupDto> get copyWith => __$ProductModifierGroupDtoCopyWithImpl<_ProductModifierGroupDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProductModifierGroupDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductModifierGroupDto&&(identical(other.id, id) || other.id == id)&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt)&&(identical(other.group, group) || other.group == group));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,productId,groupId,sortOrder,version,deletedAt,group);
}

@override
String toString() {
    return 'ProductModifierGroupDto(id: $id, productId: $productId, groupId: $groupId, sortOrder: $sortOrder, version: $version, deletedAt: $deletedAt, group: $group)';
}


}

/// @nodoc
abstract mixin class _$ProductModifierGroupDtoCopyWith<$Res> implements $ProductModifierGroupDtoCopyWith<$Res> {
  factory _$ProductModifierGroupDtoCopyWith(_ProductModifierGroupDto value, $Res Function(_ProductModifierGroupDto) _then) = __$ProductModifierGroupDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String productId, String groupId, int sortOrder, int version, DateTime? deletedAt, ModifierGroupDto group
});


@override $ModifierGroupDtoCopyWith<$Res> get group;

}
/// @nodoc
class __$ProductModifierGroupDtoCopyWithImpl<$Res>
    implements _$ProductModifierGroupDtoCopyWith<$Res> {
  __$ProductModifierGroupDtoCopyWithImpl(this._self, this._then);

  final _ProductModifierGroupDto _self;
  final $Res Function(_ProductModifierGroupDto) _then;

/// Create a copy of ProductModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? productId = null,Object? groupId = null,Object? sortOrder = null,Object? version = null,Object? deletedAt = freezed,Object? group = null,}) {
  return _then(_ProductModifierGroupDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as ModifierGroupDto,
  ));
}

/// Create a copy of ProductModifierGroupDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ModifierGroupDtoCopyWith<$Res> get group {
  
  return $ModifierGroupDtoCopyWith<$Res>(_self.group, (value) {
    return _then(_self.copyWith(group: value));
  });
}
}


/// @nodoc
mixin _$OutletPriceDto {

 String get id; String get outletId; String get productId; String? get variantId; int? get price; bool get isAvailable; int get version; DateTime? get deletedAt;
/// Create a copy of OutletPriceDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OutletPriceDtoCopyWith<OutletPriceDto> get copyWith => _$OutletPriceDtoCopyWithImpl<OutletPriceDto>(this as OutletPriceDto, _$identity);

  /// Serializes this OutletPriceDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OutletPriceDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OutletPriceDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.outletId, _this.outletId) || other.outletId == _this.outletId)&&(identical(other.productId, _this.productId) || other.productId == _this.productId)&&(identical(other.variantId, _this.variantId) || other.variantId == _this.variantId)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.isAvailable, _this.isAvailable) || other.isAvailable == _this.isAvailable)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OutletPriceDto;
  return Object.hash(runtimeType,_this.id,_this.outletId,_this.productId,_this.variantId,_this.price,_this.isAvailable,_this.version,_this.deletedAt);
}

@override
String toString() {
  final _this = this as OutletPriceDto;
  return 'OutletPriceDto(id: ${_this.id}, outletId: ${_this.outletId}, productId: ${_this.productId}, variantId: ${_this.variantId}, price: ${_this.price}, isAvailable: ${_this.isAvailable}, version: ${_this.version}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $OutletPriceDtoCopyWith<$Res>  {
  factory $OutletPriceDtoCopyWith(OutletPriceDto value, $Res Function(OutletPriceDto) _then) = _$OutletPriceDtoCopyWithImpl;
@useResult
$Res call({
 String id, String outletId, String productId, String? variantId, int? price, bool isAvailable, int version, DateTime? deletedAt
});




}
/// @nodoc
class _$OutletPriceDtoCopyWithImpl<$Res>
    implements $OutletPriceDtoCopyWith<$Res> {
  _$OutletPriceDtoCopyWithImpl(this._self, this._then);

  final OutletPriceDto _self;
  final $Res Function(OutletPriceDto) _then;

/// Create a copy of OutletPriceDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? outletId = null,Object? productId = null,Object? variantId = freezed,Object? price = freezed,Object? isAvailable = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(OutletPriceDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,outletId: null == outletId ? _self.outletId : outletId // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,variantId: freezed == variantId ? _self.variantId : variantId // ignore: cast_nullable_to_non_nullable
as String?,price: freezed == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int?,isAvailable: null == isAvailable ? _self.isAvailable : isAvailable // ignore: cast_nullable_to_non_nullable
as bool,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [OutletPriceDto].
extension OutletPriceDtoPatterns on OutletPriceDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OutletPriceDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OutletPriceDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OutletPriceDto value)  $default,){
final _that = this;
switch (_that) {
case _OutletPriceDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OutletPriceDto value)?  $default,){
final _that = this;
switch (_that) {
case _OutletPriceDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String outletId,  String productId,  String? variantId,  int? price,  bool isAvailable,  int version,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OutletPriceDto() when $default != null:
return $default(_that.id,_that.outletId,_that.productId,_that.variantId,_that.price,_that.isAvailable,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String outletId,  String productId,  String? variantId,  int? price,  bool isAvailable,  int version,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _OutletPriceDto():
return $default(_that.id,_that.outletId,_that.productId,_that.variantId,_that.price,_that.isAvailable,_that.version,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String outletId,  String productId,  String? variantId,  int? price,  bool isAvailable,  int version,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _OutletPriceDto() when $default != null:
return $default(_that.id,_that.outletId,_that.productId,_that.variantId,_that.price,_that.isAvailable,_that.version,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OutletPriceDto implements OutletPriceDto {
  const _OutletPriceDto({required this.id, required this.outletId, required this.productId, this.variantId, this.price, this.isAvailable = true, this.version = 1, this.deletedAt});
  factory _OutletPriceDto.fromJson(Map<String, dynamic> json) => _$OutletPriceDtoFromJson(json);

@override final  String id;
@override final  String outletId;
@override final  String productId;
@override final  String? variantId;
@override final  int? price;
@override@JsonKey() final  bool isAvailable;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;

/// Create a copy of OutletPriceDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OutletPriceDtoCopyWith<_OutletPriceDto> get copyWith => __$OutletPriceDtoCopyWithImpl<_OutletPriceDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OutletPriceDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OutletPriceDto&&(identical(other.id, id) || other.id == id)&&(identical(other.outletId, outletId) || other.outletId == outletId)&&(identical(other.productId, productId) || other.productId == productId)&&(identical(other.variantId, variantId) || other.variantId == variantId)&&(identical(other.price, price) || other.price == price)&&(identical(other.isAvailable, isAvailable) || other.isAvailable == isAvailable)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,outletId,productId,variantId,price,isAvailable,version,deletedAt);
}

@override
String toString() {
    return 'OutletPriceDto(id: $id, outletId: $outletId, productId: $productId, variantId: $variantId, price: $price, isAvailable: $isAvailable, version: $version, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$OutletPriceDtoCopyWith<$Res> implements $OutletPriceDtoCopyWith<$Res> {
  factory _$OutletPriceDtoCopyWith(_OutletPriceDto value, $Res Function(_OutletPriceDto) _then) = __$OutletPriceDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String outletId, String productId, String? variantId, int? price, bool isAvailable, int version, DateTime? deletedAt
});




}
/// @nodoc
class __$OutletPriceDtoCopyWithImpl<$Res>
    implements _$OutletPriceDtoCopyWith<$Res> {
  __$OutletPriceDtoCopyWithImpl(this._self, this._then);

  final _OutletPriceDto _self;
  final $Res Function(_OutletPriceDto) _then;

/// Create a copy of OutletPriceDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? outletId = null,Object? productId = null,Object? variantId = freezed,Object? price = freezed,Object? isAvailable = null,Object? version = null,Object? deletedAt = freezed,}) {
  return _then(_OutletPriceDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,outletId: null == outletId ? _self.outletId : outletId // ignore: cast_nullable_to_non_nullable
as String,productId: null == productId ? _self.productId : productId // ignore: cast_nullable_to_non_nullable
as String,variantId: freezed == variantId ? _self.variantId : variantId // ignore: cast_nullable_to_non_nullable
as String?,price: freezed == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int?,isAvailable: null == isAvailable ? _self.isAvailable : isAvailable // ignore: cast_nullable_to_non_nullable
as bool,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$ProductDto {

 String get id; String? get categoryId; String get name; String? get description; String? get sku; String? get barcode; int get price; String? get imageUrl; bool get isActive; int get version; DateTime? get deletedAt; List<VariantDto> get variants; List<ProductModifierGroupDto> get modifierGroups; List<OutletPriceDto> get outletPrices;
/// Create a copy of ProductDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductDtoCopyWith<ProductDto> get copyWith => _$ProductDtoCopyWithImpl<ProductDto>(this as ProductDto, _$identity);

  /// Serializes this ProductDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ProductDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.sku, _this.sku) || other.sku == _this.sku)&&(identical(other.barcode, _this.barcode) || other.barcode == _this.barcode)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt)&&const DeepCollectionEquality().equals(other.variants, _this.variants)&&const DeepCollectionEquality().equals(other.modifierGroups, _this.modifierGroups)&&const DeepCollectionEquality().equals(other.outletPrices, _this.outletPrices));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ProductDto;
  return Object.hash(runtimeType,_this.id,_this.categoryId,_this.name,_this.description,_this.sku,_this.barcode,_this.price,_this.imageUrl,_this.isActive,_this.version,_this.deletedAt,const DeepCollectionEquality().hash(_this.variants),const DeepCollectionEquality().hash(_this.modifierGroups),const DeepCollectionEquality().hash(_this.outletPrices));
}

@override
String toString() {
  final _this = this as ProductDto;
  return 'ProductDto(id: ${_this.id}, categoryId: ${_this.categoryId}, name: ${_this.name}, description: ${_this.description}, sku: ${_this.sku}, barcode: ${_this.barcode}, price: ${_this.price}, imageUrl: ${_this.imageUrl}, isActive: ${_this.isActive}, version: ${_this.version}, deletedAt: ${_this.deletedAt}, variants: ${_this.variants}, modifierGroups: ${_this.modifierGroups}, outletPrices: ${_this.outletPrices})';
}


}

/// @nodoc
abstract mixin class $ProductDtoCopyWith<$Res>  {
  factory $ProductDtoCopyWith(ProductDto value, $Res Function(ProductDto) _then) = _$ProductDtoCopyWithImpl;
@useResult
$Res call({
 String id, String? categoryId, String name, String? description, String? sku, String? barcode, int price, String? imageUrl, bool isActive, int version, DateTime? deletedAt, List<VariantDto> variants, List<ProductModifierGroupDto> modifierGroups, List<OutletPriceDto> outletPrices
});




}
/// @nodoc
class _$ProductDtoCopyWithImpl<$Res>
    implements $ProductDtoCopyWith<$Res> {
  _$ProductDtoCopyWithImpl(this._self, this._then);

  final ProductDto _self;
  final $Res Function(ProductDto) _then;

/// Create a copy of ProductDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? categoryId = freezed,Object? name = null,Object? description = freezed,Object? sku = freezed,Object? barcode = freezed,Object? price = null,Object? imageUrl = freezed,Object? isActive = null,Object? version = null,Object? deletedAt = freezed,Object? variants = null,Object? modifierGroups = null,Object? outletPrices = null,}) {
  return _then(ProductDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,variants: null == variants ? _self.variants : variants // ignore: cast_nullable_to_non_nullable
as List<VariantDto>,modifierGroups: null == modifierGroups ? _self.modifierGroups : modifierGroups // ignore: cast_nullable_to_non_nullable
as List<ProductModifierGroupDto>,outletPrices: null == outletPrices ? _self.outletPrices : outletPrices // ignore: cast_nullable_to_non_nullable
as List<OutletPriceDto>,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductDto].
extension ProductDtoPatterns on ProductDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductDto value)  $default,){
final _that = this;
switch (_that) {
case _ProductDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProductDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? categoryId,  String name,  String? description,  String? sku,  String? barcode,  int price,  String? imageUrl,  bool isActive,  int version,  DateTime? deletedAt,  List<VariantDto> variants,  List<ProductModifierGroupDto> modifierGroups,  List<OutletPriceDto> outletPrices)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductDto() when $default != null:
return $default(_that.id,_that.categoryId,_that.name,_that.description,_that.sku,_that.barcode,_that.price,_that.imageUrl,_that.isActive,_that.version,_that.deletedAt,_that.variants,_that.modifierGroups,_that.outletPrices);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? categoryId,  String name,  String? description,  String? sku,  String? barcode,  int price,  String? imageUrl,  bool isActive,  int version,  DateTime? deletedAt,  List<VariantDto> variants,  List<ProductModifierGroupDto> modifierGroups,  List<OutletPriceDto> outletPrices)  $default,) {final _that = this;
switch (_that) {
case _ProductDto():
return $default(_that.id,_that.categoryId,_that.name,_that.description,_that.sku,_that.barcode,_that.price,_that.imageUrl,_that.isActive,_that.version,_that.deletedAt,_that.variants,_that.modifierGroups,_that.outletPrices);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? categoryId,  String name,  String? description,  String? sku,  String? barcode,  int price,  String? imageUrl,  bool isActive,  int version,  DateTime? deletedAt,  List<VariantDto> variants,  List<ProductModifierGroupDto> modifierGroups,  List<OutletPriceDto> outletPrices)?  $default,) {final _that = this;
switch (_that) {
case _ProductDto() when $default != null:
return $default(_that.id,_that.categoryId,_that.name,_that.description,_that.sku,_that.barcode,_that.price,_that.imageUrl,_that.isActive,_that.version,_that.deletedAt,_that.variants,_that.modifierGroups,_that.outletPrices);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProductDto implements ProductDto {
  const _ProductDto({required this.id, this.categoryId, required this.name, this.description, this.sku, this.barcode, required this.price, this.imageUrl, this.isActive = true, this.version = 1, this.deletedAt,  List<VariantDto> variants = const <VariantDto>[],  List<ProductModifierGroupDto> modifierGroups = const <ProductModifierGroupDto>[],  List<OutletPriceDto> outletPrices = const <OutletPriceDto>[]}): _variants = variants,_modifierGroups = modifierGroups,_outletPrices = outletPrices;
  factory _ProductDto.fromJson(Map<String, dynamic> json) => _$ProductDtoFromJson(json);

@override final  String id;
@override final  String? categoryId;
@override final  String name;
@override final  String? description;
@override final  String? sku;
@override final  String? barcode;
@override final  int price;
@override final  String? imageUrl;
@override@JsonKey() final  bool isActive;
@override@JsonKey() final  int version;
@override final  DateTime? deletedAt;
 final  List<VariantDto> _variants;
@override@JsonKey() List<VariantDto> get variants {
  if (_variants is EqualUnmodifiableListView) return _variants;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_variants);
}

 final  List<ProductModifierGroupDto> _modifierGroups;
@override@JsonKey() List<ProductModifierGroupDto> get modifierGroups {
  if (_modifierGroups is EqualUnmodifiableListView) return _modifierGroups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modifierGroups);
}

 final  List<OutletPriceDto> _outletPrices;
@override@JsonKey() List<OutletPriceDto> get outletPrices {
  if (_outletPrices is EqualUnmodifiableListView) return _outletPrices;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_outletPrices);
}


/// Create a copy of ProductDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductDtoCopyWith<_ProductDto> get copyWith => __$ProductDtoCopyWithImpl<_ProductDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProductDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductDto&&(identical(other.id, id) || other.id == id)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.sku, sku) || other.sku == sku)&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.price, price) || other.price == price)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.version, version) || other.version == version)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt)&&const DeepCollectionEquality().equals(other.variants, _variants)&&const DeepCollectionEquality().equals(other.modifierGroups, _modifierGroups)&&const DeepCollectionEquality().equals(other.outletPrices, _outletPrices));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,categoryId,name,description,sku,barcode,price,imageUrl,isActive,version,deletedAt,const DeepCollectionEquality().hash(_variants),const DeepCollectionEquality().hash(_modifierGroups),const DeepCollectionEquality().hash(_outletPrices));
}

@override
String toString() {
    return 'ProductDto(id: $id, categoryId: $categoryId, name: $name, description: $description, sku: $sku, barcode: $barcode, price: $price, imageUrl: $imageUrl, isActive: $isActive, version: $version, deletedAt: $deletedAt, variants: $variants, modifierGroups: $modifierGroups, outletPrices: $outletPrices)';
}


}

/// @nodoc
abstract mixin class _$ProductDtoCopyWith<$Res> implements $ProductDtoCopyWith<$Res> {
  factory _$ProductDtoCopyWith(_ProductDto value, $Res Function(_ProductDto) _then) = __$ProductDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String? categoryId, String name, String? description, String? sku, String? barcode, int price, String? imageUrl, bool isActive, int version, DateTime? deletedAt, List<VariantDto> variants, List<ProductModifierGroupDto> modifierGroups, List<OutletPriceDto> outletPrices
});




}
/// @nodoc
class __$ProductDtoCopyWithImpl<$Res>
    implements _$ProductDtoCopyWith<$Res> {
  __$ProductDtoCopyWithImpl(this._self, this._then);

  final _ProductDto _self;
  final $Res Function(_ProductDto) _then;

/// Create a copy of ProductDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? categoryId = freezed,Object? name = null,Object? description = freezed,Object? sku = freezed,Object? barcode = freezed,Object? price = null,Object? imageUrl = freezed,Object? isActive = null,Object? version = null,Object? deletedAt = freezed,Object? variants = null,Object? modifierGroups = null,Object? outletPrices = null,}) {
  return _then(_ProductDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,sku: freezed == sku ? _self.sku : sku // ignore: cast_nullable_to_non_nullable
as String?,barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,variants: null == variants ? _self._variants : variants // ignore: cast_nullable_to_non_nullable
as List<VariantDto>,modifierGroups: null == modifierGroups ? _self._modifierGroups : modifierGroups // ignore: cast_nullable_to_non_nullable
as List<ProductModifierGroupDto>,outletPrices: null == outletPrices ? _self._outletPrices : outletPrices // ignore: cast_nullable_to_non_nullable
as List<OutletPriceDto>,
  ));
}


}

// dart format on
