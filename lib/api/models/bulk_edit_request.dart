// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:paperless_mobile/api/models/method_enum.dart';

part 'bulk_edit_request.freezed.dart';
part 'bulk_edit_request.g.dart';

@Freezed(toJson: true, fromJson: false)
abstract class BulkEditRequest with _$BulkEditRequest {
  factory BulkEditRequest({
    @Default([]) List<int> documents,
    @JsonKey(includeIfNull: false) bool? all,
    @JsonKey(includeIfNull: false) Map<String, Object>? filters,
    @JsonKey(includeIfNull: false) List<int>? excludedDocuments,
    required MethodEnum method,
    @Default({}) Map<String, Object>? parameters,
    @JsonKey(includeIfNull: false) bool? fromWebui,
  }) = _BulkEditRequest;
}
