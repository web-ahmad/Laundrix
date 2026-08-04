// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_plan_entity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

SubscriptionPlanEntity _$SubscriptionPlanEntityFromJson(
    Map<String, dynamic> json) {
  return _SubscriptionPlanEntity.fromJson(json);
}

/// @nodoc
mixin _$SubscriptionPlanEntity {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  double get price => throw _privateConstructorUsedError;
  String get billingCycle => throw _privateConstructorUsedError;
  List<String> get features => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// Serializes this SubscriptionPlanEntity to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SubscriptionPlanEntity
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SubscriptionPlanEntityCopyWith<SubscriptionPlanEntity> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SubscriptionPlanEntityCopyWith<$Res> {
  factory $SubscriptionPlanEntityCopyWith(SubscriptionPlanEntity value,
          $Res Function(SubscriptionPlanEntity) then) =
      _$SubscriptionPlanEntityCopyWithImpl<$Res, SubscriptionPlanEntity>;
  @useResult
  $Res call(
      {String id,
      String name,
      double price,
      String billingCycle,
      List<String> features,
      bool isActive,
      DateTime? createdAt});
}

/// @nodoc
class _$SubscriptionPlanEntityCopyWithImpl<$Res,
        $Val extends SubscriptionPlanEntity>
    implements $SubscriptionPlanEntityCopyWith<$Res> {
  _$SubscriptionPlanEntityCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SubscriptionPlanEntity
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? price = null,
    Object? billingCycle = null,
    Object? features = null,
    Object? isActive = null,
    Object? createdAt = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      price: null == price
          ? _value.price
          : price // ignore: cast_nullable_to_non_nullable
              as double,
      billingCycle: null == billingCycle
          ? _value.billingCycle
          : billingCycle // ignore: cast_nullable_to_non_nullable
              as String,
      features: null == features
          ? _value.features
          : features // ignore: cast_nullable_to_non_nullable
              as List<String>,
      isActive: null == isActive
          ? _value.isActive
          : isActive // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$SubscriptionPlanEntityImplCopyWith<$Res>
    implements $SubscriptionPlanEntityCopyWith<$Res> {
  factory _$$SubscriptionPlanEntityImplCopyWith(
          _$SubscriptionPlanEntityImpl value,
          $Res Function(_$SubscriptionPlanEntityImpl) then) =
      __$$SubscriptionPlanEntityImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      double price,
      String billingCycle,
      List<String> features,
      bool isActive,
      DateTime? createdAt});
}

/// @nodoc
class __$$SubscriptionPlanEntityImplCopyWithImpl<$Res>
    extends _$SubscriptionPlanEntityCopyWithImpl<$Res,
        _$SubscriptionPlanEntityImpl>
    implements _$$SubscriptionPlanEntityImplCopyWith<$Res> {
  __$$SubscriptionPlanEntityImplCopyWithImpl(
      _$SubscriptionPlanEntityImpl _value,
      $Res Function(_$SubscriptionPlanEntityImpl) _then)
      : super(_value, _then);

  /// Create a copy of SubscriptionPlanEntity
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? price = null,
    Object? billingCycle = null,
    Object? features = null,
    Object? isActive = null,
    Object? createdAt = freezed,
  }) {
    return _then(_$SubscriptionPlanEntityImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      price: null == price
          ? _value.price
          : price // ignore: cast_nullable_to_non_nullable
              as double,
      billingCycle: null == billingCycle
          ? _value.billingCycle
          : billingCycle // ignore: cast_nullable_to_non_nullable
              as String,
      features: null == features
          ? _value._features
          : features // ignore: cast_nullable_to_non_nullable
              as List<String>,
      isActive: null == isActive
          ? _value.isActive
          : isActive // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$SubscriptionPlanEntityImpl implements _SubscriptionPlanEntity {
  const _$SubscriptionPlanEntityImpl(
      {required this.id,
      required this.name,
      required this.price,
      this.billingCycle = 'monthly',
      final List<String> features = const [],
      this.isActive = true,
      this.createdAt})
      : _features = features;

  factory _$SubscriptionPlanEntityImpl.fromJson(Map<String, dynamic> json) =>
      _$$SubscriptionPlanEntityImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final double price;
  @override
  @JsonKey()
  final String billingCycle;
  final List<String> _features;
  @override
  @JsonKey()
  List<String> get features {
    if (_features is EqualUnmodifiableListView) return _features;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_features);
  }

  @override
  @JsonKey()
  final bool isActive;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'SubscriptionPlanEntity(id: $id, name: $name, price: $price, billingCycle: $billingCycle, features: $features, isActive: $isActive, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SubscriptionPlanEntityImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.billingCycle, billingCycle) ||
                other.billingCycle == billingCycle) &&
            const DeepCollectionEquality().equals(other._features, _features) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, name, price, billingCycle,
      const DeepCollectionEquality().hash(_features), isActive, createdAt);

  /// Create a copy of SubscriptionPlanEntity
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SubscriptionPlanEntityImplCopyWith<_$SubscriptionPlanEntityImpl>
      get copyWith => __$$SubscriptionPlanEntityImplCopyWithImpl<
          _$SubscriptionPlanEntityImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SubscriptionPlanEntityImplToJson(
      this,
    );
  }
}

abstract class _SubscriptionPlanEntity implements SubscriptionPlanEntity {
  const factory _SubscriptionPlanEntity(
      {required final String id,
      required final String name,
      required final double price,
      final String billingCycle,
      final List<String> features,
      final bool isActive,
      final DateTime? createdAt}) = _$SubscriptionPlanEntityImpl;

  factory _SubscriptionPlanEntity.fromJson(Map<String, dynamic> json) =
      _$SubscriptionPlanEntityImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  double get price;
  @override
  String get billingCycle;
  @override
  List<String> get features;
  @override
  bool get isActive;
  @override
  DateTime? get createdAt;

  /// Create a copy of SubscriptionPlanEntity
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SubscriptionPlanEntityImplCopyWith<_$SubscriptionPlanEntityImpl>
      get copyWith => throw _privateConstructorUsedError;
}
