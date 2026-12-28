// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TokensDto _$TokensDtoFromJson(Map<String, dynamic> json) => _TokensDto(
  accessToken: json['accessToken'] as String,
  refreshToken: json['refreshToken'] as String,
  expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$TokensDtoToJson(_TokensDto instance) =>
    <String, dynamic>{
      'accessToken': instance.accessToken,
      'refreshToken': instance.refreshToken,
      'expiresIn': instance.expiresIn,
    };

_OutletSettingsDto _$OutletSettingsDtoFromJson(Map<String, dynamic> json) =>
    _OutletSettingsDto(
      taxPercent: json['taxPercent'] as num?,
      taxInclusive: json['taxInclusive'] as bool?,
      servicePercent: json['servicePercent'] as num?,
      receiptHeader: json['receiptHeader'] as String?,
      receiptFooter: json['receiptFooter'] as String?,
      logoUrl: json['logoUrl'] as String?,
    );

Map<String, dynamic> _$OutletSettingsDtoToJson(_OutletSettingsDto instance) =>
    <String, dynamic>{
      'taxPercent': instance.taxPercent,
      'taxInclusive': instance.taxInclusive,
      'servicePercent': instance.servicePercent,
      'receiptHeader': instance.receiptHeader,
      'receiptFooter': instance.receiptFooter,
      'logoUrl': instance.logoUrl,
    };

_OutletDto _$OutletDtoFromJson(Map<String, dynamic> json) => _OutletDto(
  id: json['id'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
  address: json['address'] as String?,
  phone: json['phone'] as String?,
  timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
  settings: json['settings'] == null
      ? const OutletSettingsDto()
      : OutletSettingsDto.fromJson(json['settings'] as Map<String, dynamic>),
);

Map<String, dynamic> _$OutletDtoToJson(_OutletDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'name': instance.name,
      'address': instance.address,
      'phone': instance.phone,
      'timezone': instance.timezone,
      'settings': instance.settings,
    };

_CategoryDto _$CategoryDtoFromJson(Map<String, dynamic> json) => _CategoryDto(
  id: json['id'] as String,
  name: json['name'] as String,
  sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
  version: (json['version'] as num?)?.toInt() ?? 1,
  deletedAt: json['deletedAt'] == null
      ? null
      : DateTime.parse(json['deletedAt'] as String),
);

Map<String, dynamic> _$CategoryDtoToJson(_CategoryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'sortOrder': instance.sortOrder,
      'version': instance.version,
      'deletedAt': instance.deletedAt?.toIso8601String(),
    };

_VariantDto _$VariantDtoFromJson(Map<String, dynamic> json) => _VariantDto(
  id: json['id'] as String,
  productId: json['productId'] as String,
  name: json['name'] as String,
  sku: json['sku'] as String?,
  barcode: json['barcode'] as String?,
  price: (json['price'] as num).toInt(),
  isActive: json['isActive'] as bool? ?? true,
  sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
  version: (json['version'] as num?)?.toInt() ?? 1,
  deletedAt: json['deletedAt'] == null
      ? null
      : DateTime.parse(json['deletedAt'] as String),
);

Map<String, dynamic> _$VariantDtoToJson(_VariantDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'productId': instance.productId,
      'name': instance.name,
      'sku': instance.sku,
      'barcode': instance.barcode,
      'price': instance.price,
      'isActive': instance.isActive,
      'sortOrder': instance.sortOrder,
      'version': instance.version,
      'deletedAt': instance.deletedAt?.toIso8601String(),
    };

_ModifierOptionDto _$ModifierOptionDtoFromJson(Map<String, dynamic> json) =>
    _ModifierOptionDto(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      name: json['name'] as String,
      priceDelta: (json['priceDelta'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      version: (json['version'] as num?)?.toInt() ?? 1,
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.parse(json['deletedAt'] as String),
    );

Map<String, dynamic> _$ModifierOptionDtoToJson(_ModifierOptionDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'groupId': instance.groupId,
      'name': instance.name,
      'priceDelta': instance.priceDelta,
      'isActive': instance.isActive,
      'sortOrder': instance.sortOrder,
      'version': instance.version,
      'deletedAt': instance.deletedAt?.toIso8601String(),
    };

_ModifierGroupDto _$ModifierGroupDtoFromJson(Map<String, dynamic> json) =>
    _ModifierGroupDto(
      id: json['id'] as String,
      name: json['name'] as String,
      required: json['required'] as bool? ?? false,
      minSelect: (json['minSelect'] as num?)?.toInt() ?? 0,
      maxSelect: (json['maxSelect'] as num?)?.toInt() ?? 1,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      version: (json['version'] as num?)?.toInt() ?? 1,
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.parse(json['deletedAt'] as String),
      options:
          (json['options'] as List<dynamic>?)
              ?.map(
                (e) => ModifierOptionDto.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ModifierOptionDto>[],
    );

Map<String, dynamic> _$ModifierGroupDtoToJson(_ModifierGroupDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'required': instance.required,
      'minSelect': instance.minSelect,
      'maxSelect': instance.maxSelect,
      'sortOrder': instance.sortOrder,
      'version': instance.version,
      'deletedAt': instance.deletedAt?.toIso8601String(),
      'options': instance.options,
    };

_ProductModifierGroupDto _$ProductModifierGroupDtoFromJson(
  Map<String, dynamic> json,
) => _ProductModifierGroupDto(
  id: json['id'] as String,
  productId: json['productId'] as String,
  groupId: json['groupId'] as String,
  sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
  version: (json['version'] as num?)?.toInt() ?? 1,
  deletedAt: json['deletedAt'] == null
      ? null
      : DateTime.parse(json['deletedAt'] as String),
  group: ModifierGroupDto.fromJson(json['group'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ProductModifierGroupDtoToJson(
  _ProductModifierGroupDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'productId': instance.productId,
  'groupId': instance.groupId,
  'sortOrder': instance.sortOrder,
  'version': instance.version,
  'deletedAt': instance.deletedAt?.toIso8601String(),
  'group': instance.group,
};

_OutletPriceDto _$OutletPriceDtoFromJson(Map<String, dynamic> json) =>
    _OutletPriceDto(
      id: json['id'] as String,
      outletId: json['outletId'] as String,
      productId: json['productId'] as String,
      variantId: json['variantId'] as String?,
      price: (json['price'] as num?)?.toInt(),
      isAvailable: json['isAvailable'] as bool? ?? true,
      version: (json['version'] as num?)?.toInt() ?? 1,
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.parse(json['deletedAt'] as String),
    );

Map<String, dynamic> _$OutletPriceDtoToJson(_OutletPriceDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'outletId': instance.outletId,
      'productId': instance.productId,
      'variantId': instance.variantId,
      'price': instance.price,
      'isAvailable': instance.isAvailable,
      'version': instance.version,
      'deletedAt': instance.deletedAt?.toIso8601String(),
    };

_ProductDto _$ProductDtoFromJson(Map<String, dynamic> json) => _ProductDto(
  id: json['id'] as String,
  categoryId: json['categoryId'] as String?,
  name: json['name'] as String,
  description: json['description'] as String?,
  sku: json['sku'] as String?,
  barcode: json['barcode'] as String?,
  price: (json['price'] as num).toInt(),
  imageUrl: json['imageUrl'] as String?,
  isActive: json['isActive'] as bool? ?? true,
  version: (json['version'] as num?)?.toInt() ?? 1,
  deletedAt: json['deletedAt'] == null
      ? null
      : DateTime.parse(json['deletedAt'] as String),
  variants:
      (json['variants'] as List<dynamic>?)
          ?.map((e) => VariantDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <VariantDto>[],
  modifierGroups:
      (json['modifierGroups'] as List<dynamic>?)
          ?.map(
            (e) => ProductModifierGroupDto.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <ProductModifierGroupDto>[],
  outletPrices:
      (json['outletPrices'] as List<dynamic>?)
          ?.map((e) => OutletPriceDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OutletPriceDto>[],
);

Map<String, dynamic> _$ProductDtoToJson(_ProductDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'categoryId': instance.categoryId,
      'name': instance.name,
      'description': instance.description,
      'sku': instance.sku,
      'barcode': instance.barcode,
      'price': instance.price,
      'imageUrl': instance.imageUrl,
      'isActive': instance.isActive,
      'version': instance.version,
      'deletedAt': instance.deletedAt?.toIso8601String(),
      'variants': instance.variants,
      'modifierGroups': instance.modifierGroups,
      'outletPrices': instance.outletPrices,
    };
