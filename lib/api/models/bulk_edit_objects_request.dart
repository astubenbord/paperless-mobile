// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:paperless_mobile/api/models/object_type_enum.dart';
import 'package:paperless_mobile/api/models/operation_enum.dart';

part 'bulk_edit_objects_request.freezed.dart';
part 'bulk_edit_objects_request.g.dart';

@Freezed(toJson: true, fromJson: false)
abstract class BulkEditObjectsRequest with _$BulkEditObjectsRequest {
  factory BulkEditObjectsRequest({
    @JsonKey(includeIfNull: false) List<int>? objects,
    @JsonKey(includeIfNull: false) bool? all,
    @JsonKey(includeIfNull: false) Map<String, Object>? filters,
    required ObjectTypeEnum objectType,
    required OperationEnum operation,
    @JsonKey(includeIfNull: false) int? owner,
    @JsonKey(includeIfNull: false) Map<String, Object>? permissions,
    @JsonKey(includeIfNull: false) bool? merge,
  }) = _BulkEditObjectsRequest;
}
