import 'package:freezed_annotation/freezed_annotation.dart';

part 'dtos.freezed.dart';
part 'dtos.g.dart';

// DTO ditulis manual karena openapi.json backend tidak mendeskripsikan skema respons
// (kecuali TokensResponse); bentuknya diambil dari kode backend & respons nyata.
// Uang di JSON = number bulat (BigInt backend di-serialisasi jadi Number).

@freezed
abstract class TokensDto with _$TokensDto {
  const factory TokensDto({
    required String accessToken,
    required String refreshToken,
    @Default(0) int expiresIn,
  }) = _TokensDto;
  factory TokensDto.fromJson(Map<String, dynamic> json) =>
      _$TokensDtoFromJson(json);
}

/// `outlet.settings`: persentase bisa desimal (11 atau 2.5).
@freezed
abstract class OutletSettingsDto with _$OutletSettingsDto {
  const factory OutletSettingsDto({
    num? taxPercent,
    bool? taxInclusive,
    num? servicePercent,
    String? receiptHeader,
    String? receiptFooter,
    String? logoUrl,
  }) = _OutletSettingsDto;
  factory OutletSettingsDto.fromJson(Map<String, dynamic> json) =>
      _$OutletSettingsDtoFromJson(json);
}

@freezed
abstract class OutletDto with _$OutletDto {
  const factory OutletDto({
    required String id,
    required String code,
    required String name,
    String? address,
    String? phone,
    @Default('Asia/Jakarta') String timezone,
    @Default(OutletSettingsDto()) OutletSettingsDto settings,
  }) = _OutletDto;
  factory OutletDto.fromJson(Map<String, dynamic> json) =>
      _$OutletDtoFromJson(json);
}

@freezed
abstract class CategoryDto with _$CategoryDto {
  const factory CategoryDto({
    required String id,
    required String name,
    @Default(0) int sortOrder,
    @Default(1) int version,
    DateTime? deletedAt,
  }) = _CategoryDto;
  factory CategoryDto.fromJson(Map<String, dynamic> json) =>
      _$CategoryDtoFromJson(json);
}

@freezed
abstract class VariantDto with _$VariantDto {
  const factory VariantDto({
    required String id,
    required String productId,
    required String name,
    String? sku,
    String? barcode,
    required int price,
    @Default(true) bool isActive,
    @Default(0) int sortOrder,
    @Default(1) int version,
    DateTime? deletedAt,
  }) = _VariantDto;
  factory VariantDto.fromJson(Map<String, dynamic> json) =>
      _$VariantDtoFromJson(json);
}

@freezed
abstract class ModifierOptionDto with _$ModifierOptionDto {
  const factory ModifierOptionDto({
    required String id,
    required String groupId,
    required String name,
    @Default(0) int priceDelta,
    @Default(true) bool isActive,
    @Default(0) int sortOrder,
    @Default(1) int version,
    DateTime? deletedAt,
  }) = _ModifierOptionDto;
  factory ModifierOptionDto.fromJson(Map<String, dynamic> json) =>
      _$ModifierOptionDtoFromJson(json);
}

@freezed
abstract class ModifierGroupDto with _$ModifierGroupDto {
  const factory ModifierGroupDto({
    required String id,
    required String name,
    @Default(false) bool required,
    @Default(0) int minSelect,
    @Default(1) int maxSelect,
    @Default(0) int sortOrder,
    @Default(1) int version,
    DateTime? deletedAt,
    @Default(<ModifierOptionDto>[]) List<ModifierOptionDto> options,
  }) = _ModifierGroupDto;
  factory ModifierGroupDto.fromJson(Map<String, dynamic> json) =>
      _$ModifierGroupDtoFromJson(json);
}

/// Baris tautan produk -> grup modifier (di detail produk memuat `group` + opsinya).
@freezed
abstract class ProductModifierGroupDto with _$ProductModifierGroupDto {
  const factory ProductModifierGroupDto({
    required String id,
    required String productId,
    required String groupId,
    @Default(0) int sortOrder,
    @Default(1) int version,
    DateTime? deletedAt,
    required ModifierGroupDto group,
  }) = _ProductModifierGroupDto;
  factory ProductModifierGroupDto.fromJson(Map<String, dynamic> json) =>
      _$ProductModifierGroupDtoFromJson(json);
}

@freezed
abstract class OutletPriceDto with _$OutletPriceDto {
  const factory OutletPriceDto({
    required String id,
    required String outletId,
    required String productId,
    String? variantId,
    int? price,
    @Default(true) bool isAvailable,
    @Default(1) int version,
    DateTime? deletedAt,
  }) = _OutletPriceDto;
  factory OutletPriceDto.fromJson(Map<String, dynamic> json) =>
      _$OutletPriceDtoFromJson(json);
}

/// Produk dari GET /products (daftar: memuat variants) atau GET /products/:id (detail lengkap).
@freezed
abstract class ProductDto with _$ProductDto {
  const factory ProductDto({
    required String id,
    String? categoryId,
    required String name,
    String? description,
    String? sku,
    String? barcode,
    required int price,
    String? imageUrl,
    @Default(true) bool isActive,
    @Default(1) int version,
    DateTime? deletedAt,
    @Default(<VariantDto>[]) List<VariantDto> variants,
    @Default(<ProductModifierGroupDto>[])
    List<ProductModifierGroupDto> modifierGroups,
    @Default(<OutletPriceDto>[]) List<OutletPriceDto> outletPrices,
  }) = _ProductDto;
  factory ProductDto.fromJson(Map<String, dynamic> json) =>
      _$ProductDtoFromJson(json);
}

/// Halaman cursor `{data,nextCursor}`.
class PageDto<T> {
  const PageDto({required this.data, required this.nextCursor});
  final List<T> data;
  final String? nextCursor;

  factory PageDto.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) {
    return PageDto(
      data: (json['data'] as List<dynamic>)
          .map((e) => item(e as Map<String, dynamic>))
          .toList(),
      nextCursor: json['nextCursor'] as String?,
    );
  }
}
