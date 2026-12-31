import 'package:freezed_annotation/freezed_annotation.dart';

part 'asn_query_parameter.freezed.dart';
part 'asn_query_parameter.g.dart';

@freezed
sealed class AsnQueryParameter with _$AsnQueryParameter {
  factory AsnQueryParameter.empty() = EmptyAsnQueryParameter;
  factory AsnQueryParameter.notEmpty() = NotEmptyAsnQueryParameter;
  factory AsnQueryParameter.equals({required int value}) =
      EqualsAsnQueryParameter;
  factory AsnQueryParameter.greaterThan({required int value}) =
      GreaterThanAsnQueryParameter;
  factory AsnQueryParameter.lessThan({required int value}) =
      LessThanAsnQueryParameter;

  factory AsnQueryParameter.fromJson(Map<String, dynamic> json) =>
      _$AsnQueryParameterFromJson(json);
}

extension AsnQueryParameterMethods on AsnQueryParameter {
  Map<String, Object> toQueryParameter() {
    return when(
      empty: () => {'archive_serial_number__isnull': true},
      notEmpty: () => {'archive_serial_number__isnull': false},
      equals: (value) => {'archive_serial_number': value},
      greaterThan: (value) => {'archive_serial_number__gt': value},
      lessThan: (value) => {'archive_serial_number__lt': value},
    );
  }
}
