// This is a generated file - do not edit.
//
// Generated from contracts.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class VehicleType extends $pb.ProtobufEnum {
  static const VehicleType VEHICLE_TYPE_UNSPECIFIED =
      VehicleType._(0, _omitEnumNames ? '' : 'VEHICLE_TYPE_UNSPECIFIED');
  static const VehicleType VEHICLE_TYPE_CAR =
      VehicleType._(1, _omitEnumNames ? '' : 'VEHICLE_TYPE_CAR');
  static const VehicleType VEHICLE_TYPE_TRUCK =
      VehicleType._(2, _omitEnumNames ? '' : 'VEHICLE_TYPE_TRUCK');
  static const VehicleType VEHICLE_TYPE_MOTORCYCLE =
      VehicleType._(3, _omitEnumNames ? '' : 'VEHICLE_TYPE_MOTORCYCLE');
  static const VehicleType VEHICLE_TYPE_BUS =
      VehicleType._(4, _omitEnumNames ? '' : 'VEHICLE_TYPE_BUS');

  static const $core.List<VehicleType> values = <VehicleType>[
    VEHICLE_TYPE_UNSPECIFIED,
    VEHICLE_TYPE_CAR,
    VEHICLE_TYPE_TRUCK,
    VEHICLE_TYPE_MOTORCYCLE,
    VEHICLE_TYPE_BUS,
  ];

  static final $core.List<VehicleType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static VehicleType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleType._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
