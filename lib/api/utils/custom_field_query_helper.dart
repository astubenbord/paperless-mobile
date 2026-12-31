import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:paperless_mobile/api/models/custom_field.dart';
import 'package:paperless_mobile/api/models/data_type_enum.dart';

enum CustomFieldQueryOperator {
  exists('exists'),
  isNull('isnull'),
  exact('exact'),
  iContains('icontains'),
  gt('gt'),
  gte('gte'),
  lt('lt'),
  lte('lte'),
  contains('contains'),
  inList('in');

  final String apiValue;
  const CustomFieldQueryOperator(this.apiValue);

  static CustomFieldQueryOperator? tryFromApi(String? value) {
    for (final op in values) {
      if (op.apiValue == value) return op;
    }
    return null;
  }

  static List<CustomFieldQueryOperator> supportedFor(DataTypeEnum dataType) {
    return switch (dataType) {
      DataTypeEnum.date => const [
        CustomFieldQueryOperator.exists,
        CustomFieldQueryOperator.isNull,
        CustomFieldQueryOperator.exact,
        CustomFieldQueryOperator.gte,
        CustomFieldQueryOperator.lte,
        CustomFieldQueryOperator.gt,
        CustomFieldQueryOperator.lt,
      ],
      DataTypeEnum.integer ||
      DataTypeEnum.float ||
      DataTypeEnum.monetary => const [
        CustomFieldQueryOperator.exists,
        CustomFieldQueryOperator.isNull,
        CustomFieldQueryOperator.exact,
        CustomFieldQueryOperator.gt,
        CustomFieldQueryOperator.gte,
        CustomFieldQueryOperator.lt,
        CustomFieldQueryOperator.lte,
      ],
      DataTypeEnum.boolean => const [
        CustomFieldQueryOperator.exists,
        CustomFieldQueryOperator.isNull,
        CustomFieldQueryOperator.exact,
      ],
      DataTypeEnum.string || DataTypeEnum.url => const [
        CustomFieldQueryOperator.exists,
        CustomFieldQueryOperator.isNull,
        CustomFieldQueryOperator.exact,
        CustomFieldQueryOperator.iContains,
      ],
      DataTypeEnum.select => const [
        CustomFieldQueryOperator.exists,
        CustomFieldQueryOperator.isNull,
        CustomFieldQueryOperator.exact,
      ],
      DataTypeEnum.documentlink => const [
        CustomFieldQueryOperator.exists,
        CustomFieldQueryOperator.isNull,
        CustomFieldQueryOperator.contains,
      ],
    };
  }
}

class CustomFieldQueryCondition extends Equatable {
  /// Either the custom field ID (`int`) or custom field name (`String`).
  final Object fieldIdentifier;
  final CustomFieldQueryOperator operator;
  final Object? value;

  const CustomFieldQueryCondition({
    required this.fieldIdentifier,
    required this.operator,
    required this.value,
  });

  List<Object?> toJsonAtom() => [fieldIdentifier, operator.apiValue, value];

  static CustomFieldQueryCondition? tryFromJsonAtom(Object? raw) {
    if (raw is! List || raw.length != 3) return null;
    final field = raw[0];
    final opRaw = raw[1];
    if ((field is! int && field is! String) || opRaw is! String) return null;
    final op = CustomFieldQueryOperator.tryFromApi(opRaw);
    if (op == null) return null;
    return CustomFieldQueryCondition(
      fieldIdentifier: field,
      operator: op,
      value: raw[2],
    );
  }

  @override
  List<Object?> get props => [fieldIdentifier, operator, value];
}

class ParsedCustomFieldQuery extends Equatable {
  final String logicalOperator; // 'AND' or 'OR'
  final List<CustomFieldQueryCondition> conditions;

  const ParsedCustomFieldQuery({
    this.logicalOperator = 'AND',
    required this.conditions,
  });

  @override
  List<Object?> get props => [logicalOperator, conditions];
}

class CustomFieldQueryHelper {
  const CustomFieldQueryHelper._();

  /// Parses simple Paperless-ngx `custom_field_query` JSON into structured
  /// conditions when possible (`[field, op, val]` or `["AND"|"OR", [...]]`).
  /// Returns `null` for complex/nested expressions (which should be kept verbatim).
  static ParsedCustomFieldQuery? tryParseSimple(String? rawQuery) {
    if (rawQuery == null || rawQuery.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawQuery);
      final single = CustomFieldQueryCondition.tryFromJsonAtom(decoded);
      if (single != null) {
        return ParsedCustomFieldQuery(conditions: [single]);
      }
      if (decoded is List &&
          decoded.length == 2 &&
          (decoded[0] == 'AND' || decoded[0] == 'OR') &&
          decoded[1] is List) {
        final atoms = <CustomFieldQueryCondition>[];
        for (final entry in decoded[1] as List) {
          final atom = CustomFieldQueryCondition.tryFromJsonAtom(entry);
          if (atom == null) return null;
          atoms.add(atom);
        }
        if (atoms.isEmpty) return null;
        return ParsedCustomFieldQuery(
          logicalOperator: decoded[0] as String,
          conditions: atoms,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Encodes structured conditions back into Paperless-ngx `custom_field_query` JSON.
  static String? encode(
    List<CustomFieldQueryCondition> conditions, {
    String logicalOperator = 'AND',
  }) {
    if (conditions.isEmpty) return null;
    if (conditions.length == 1) {
      return jsonEncode(conditions.first.toJsonAtom());
    }
    return jsonEncode([
      logicalOperator,
      conditions.map((c) => c.toJsonAtom()).toList(),
    ]);
  }

  /// Resolves a [CustomField] from either its numeric ID or its name.
  static CustomField? resolveField(
    Object fieldIdentifier,
    Iterable<CustomField> fields,
  ) {
    if (fieldIdentifier is int) {
      for (final field in fields) {
        if (field.id == fieldIdentifier) return field;
      }
    } else if (fieldIdentifier is String) {
      for (final field in fields) {
        if (field.name == fieldIdentifier) return field;
      }
    }
    return null;
  }

  /// Formats a condition concisely for display in filter chips.
  static String formatCondition(
    CustomFieldQueryCondition condition,
    Iterable<CustomField> fields,
  ) {
    final field = resolveField(condition.fieldIdentifier, fields);
    final fieldName = field?.name ?? condition.fieldIdentifier.toString();
    final op = condition.operator;
    final value = condition.value;

    if (op == CustomFieldQueryOperator.exists) {
      return value == true ? '$fieldName: exists' : '$fieldName: !exists';
    }
    if (op == CustomFieldQueryOperator.isNull) {
      return value == true ? '$fieldName: empty' : '$fieldName: !empty';
    }
    final symbol = switch (op) {
      CustomFieldQueryOperator.exact => '=',
      CustomFieldQueryOperator.iContains => '~',
      CustomFieldQueryOperator.gt => '>',
      CustomFieldQueryOperator.gte => '>=',
      CustomFieldQueryOperator.lt => '<',
      CustomFieldQueryOperator.lte => '<=',
      CustomFieldQueryOperator.contains => 'contains',
      CustomFieldQueryOperator.inList => 'in',
      _ => op.apiValue,
    };
    return '$fieldName $symbol $value';
  }
}
