// This is a generated file - do not edit.
//
// Generated from contracts.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use vehicleTypeDescriptor instead')
const VehicleType$json = {
  '1': 'VehicleType',
  '2': [
    {'1': 'VEHICLE_TYPE_UNSPECIFIED', '2': 0},
    {'1': 'VEHICLE_TYPE_CAR', '2': 1},
    {'1': 'VEHICLE_TYPE_TRUCK', '2': 2},
    {'1': 'VEHICLE_TYPE_MOTORCYCLE', '2': 3},
    {'1': 'VEHICLE_TYPE_BUS', '2': 4},
  ],
};

/// Descriptor for `VehicleType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List vehicleTypeDescriptor = $convert.base64Decode(
    'CgtWZWhpY2xlVHlwZRIcChhWRUhJQ0xFX1RZUEVfVU5TUEVDSUZJRUQQABIUChBWRUhJQ0xFX1'
    'RZUEVfQ0FSEAESFgoSVkVISUNMRV9UWVBFX1RSVUNLEAISGwoXVkVISUNMRV9UWVBFX01PVE9S'
    'Q1lDTEUQAxIUChBWRUhJQ0xFX1RZUEVfQlVTEAQ=');

@$core.Deprecated('Use boundingBoxDescriptor instead')
const BoundingBox$json = {
  '1': 'BoundingBox',
  '2': [
    {'1': 'x', '3': 1, '4': 1, '5': 5, '10': 'x'},
    {'1': 'y', '3': 2, '4': 1, '5': 5, '10': 'y'},
    {'1': 'width', '3': 3, '4': 1, '5': 5, '10': 'width'},
    {'1': 'height', '3': 4, '4': 1, '5': 5, '10': 'height'},
  ],
};

/// Descriptor for `BoundingBox`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List boundingBoxDescriptor = $convert.base64Decode(
    'CgtCb3VuZGluZ0JveBIMCgF4GAEgASgFUgF4EgwKAXkYAiABKAVSAXkSFAoFd2lkdGgYAyABKA'
    'VSBXdpZHRoEhYKBmhlaWdodBgEIAEoBVIGaGVpZ2h0');

@$core.Deprecated('Use vehicleDetectionDescriptor instead')
const VehicleDetection$json = {
  '1': 'VehicleDetection',
  '2': [
    {'1': 'event_id', '3': 1, '4': 1, '5': 9, '10': 'eventId'},
    {'1': 'camera_id', '3': 2, '4': 1, '5': 9, '10': 'cameraId'},
    {
      '1': 'timestamp',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'timestamp'
    },
    {
      '1': 'vehicle_type',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.traffic.core.v1.VehicleType',
      '10': 'vehicleType'
    },
    {'1': 'confidence', '3': 5, '4': 1, '5': 1, '10': 'confidence'},
    {
      '1': 'bounding_box',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.traffic.core.v1.BoundingBox',
      '10': 'boundingBox'
    },
    {'1': 'tripwire_id', '3': 7, '4': 1, '5': 9, '10': 'tripwireId'},
  ],
  '9': [
    {'1': 8, '2': 16},
  ],
};

/// Descriptor for `VehicleDetection`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List vehicleDetectionDescriptor = $convert.base64Decode(
    'ChBWZWhpY2xlRGV0ZWN0aW9uEhkKCGV2ZW50X2lkGAEgASgJUgdldmVudElkEhsKCWNhbWVyYV'
    '9pZBgCIAEoCVIIY2FtZXJhSWQSOAoJdGltZXN0YW1wGAMgASgLMhouZ29vZ2xlLnByb3RvYnVm'
    'LlRpbWVzdGFtcFIJdGltZXN0YW1wEj8KDHZlaGljbGVfdHlwZRgEIAEoDjIcLnRyYWZmaWMuY2'
    '9yZS52MS5WZWhpY2xlVHlwZVILdmVoaWNsZVR5cGUSHgoKY29uZmlkZW5jZRgFIAEoAVIKY29u'
    'ZmlkZW5jZRI/Cgxib3VuZGluZ19ib3gYBiABKAsyHC50cmFmZmljLmNvcmUudjEuQm91bmRpbm'
    'dCb3hSC2JvdW5kaW5nQm94Eh8KC3RyaXB3aXJlX2lkGAcgASgJUgp0cmlwd2lyZUlkSgQICBAQ');
