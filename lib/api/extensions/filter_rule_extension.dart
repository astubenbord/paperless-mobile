import 'package:paperless_mobile/api/constants/filter_rules.dart';
import 'package:paperless_mobile/api/converters/local_date_time_json_converter.dart';
import 'package:paperless_mobile/api/models/query_parameters/asn_query_parameter.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';

extension FilterRuleToDocumentFilterExtension on SavedViewFilterRule {
  static const _dateTimeConverter = LocalDateTimeJsonConverter();

  DocumentFilter applyToFilter(final DocumentFilter filter) {
    try {
      switch (ruleType) {
        case RuleTypeEnum.titleContains:
          return filter.copyWith(query: TextQuery.title(value));
        case RuleTypeEnum.contentContains:
          return filter.copyWith(contentContains: value!);
        case RuleTypeEnum.isInInbox:
          return filter.copyWith(isInInbox: _parseBool(value));
        case RuleTypeEnum.createdYearIs:
          return filter.copyWith(createdYear: int.parse(value!));
        case RuleTypeEnum.createdMonthIs:
          return filter.copyWith(createdMonth: int.parse(value!));
        case RuleTypeEnum.createdDayIs:
          return filter.copyWith(createdDay: int.parse(value!));
        case RuleTypeEnum.hasCustomFieldValue:
          return filter.copyWith(customFieldValue: value!);
        case RuleTypeEnum.hasCustomFields:
          return filter.copyWith(
            customFieldsAll: _mergeUniqueIds(
              filter.customFieldsAll,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.hasCustomFieldIn:
          return filter.copyWith(
            customFieldsAny: _mergeUniqueIds(
              filter.customFieldsAny,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.doesNotHaveCustomFieldIn:
          return filter.copyWith(
            customFieldsNone: _mergeUniqueIds(
              filter.customFieldsNone,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.doesNotHaveCustomField:
          return filter.copyWith(hasCustomFields: _parseBool(value));
        case RuleTypeEnum.customFieldsQuery:
          return filter.copyWith(customFieldsQuery: value!);
        case RuleTypeEnum.isSharedByMe:
          return filter.copyWith(sharedByUser: int.parse(value!));
        case RuleTypeEnum.mimeTypeIs:
          return filter.copyWith(mimeType: value!);
        case RuleTypeEnum.simpleTitleSearch:
          return filter.copyWith(query: TextQuery.titleSearch(value));
        case RuleTypeEnum.simpleTextSearch:
          return filter.copyWith(query: TextQuery.simpleText(value));
        case RuleTypeEnum.hasDuplicates:
          return filter.copyWith(hasDuplicates: _parseBool(value));
        case RuleTypeEnum.documentTypeIs:
          return filter.copyWith(
            documentType: value == null
                ? const NotAssignedIdQueryParameter()
                : value == '-1'
                ? const AnyAssignedIdQueryParameter()
                : IncludeIdsQueryParameter(ids: _parseIds(value)),
          );
        case RuleTypeEnum.hasDocumentTypeIn:
          return filter.copyWith(
            documentType: _mergeIncludeIdParameter(
              filter.documentType,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.correspondentIs:
          return filter.copyWith(
            correspondent: value == null
                ? const NotAssignedIdQueryParameter()
                : value == '-1'
                ? const AnyAssignedIdQueryParameter()
                : IncludeIdsQueryParameter(ids: [int.parse(value!)]),
          );
        case RuleTypeEnum.storagePathIs:
          return filter.copyWith(
            storagePath: value == null
                ? const NotAssignedIdQueryParameter()
                : value == '-1'
                ? const AnyAssignedIdQueryParameter()
                : IncludeIdsQueryParameter(ids: [int.parse(value!)]),
          );
        case RuleTypeEnum.hasAnyTag:
          return filter.copyWith(
            tags: value == "true"
                ? const AnyAssignedTagsQuery()
                : const NotAssignedTagsQuery(),
          );
        case RuleTypeEnum.hasTag:
          assert(filter.tags is IdsTagsQuery);
          return filter.copyWith(
            tags: switch (filter.tags) {
              IdsTagsQuery(include: var i, exclude: var e) => IdsTagsQuery(
                include: [...i, int.parse(value!)],
                exclude: e,
              ),
              _ => filter.tags,
            },
          );
        case RuleTypeEnum.doesNotHaveTag:
          assert(filter.tags is IdsTagsQuery);
          return filter.copyWith(
            tags: switch (filter.tags) {
              IdsTagsQuery(include: var i, exclude: var e) => IdsTagsQuery(
                include: i,
                exclude: [...e, int.parse(value!)],
              ),
              _ => filter.tags,
            },
          );
        case RuleTypeEnum.createdBefore:
          if (filter.created is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              created: (filter.created as AbsoluteDateRangeQuery).copyWith(
                before: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  -1,
                ),
              ),
            );
          } else {
            return filter.copyWith(
              created: AbsoluteDateRangeQuery(
                before: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  -1,
                ),
              ),
            );
          }
        case RuleTypeEnum.createdAfter:
          if (filter.created is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              created: (filter.created as AbsoluteDateRangeQuery).copyWith(
                after: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  1,
                ),
              ),
            );
          } else {
            return filter.copyWith(
              created: AbsoluteDateRangeQuery(
                after: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  1,
                ),
              ),
            );
          }
        case RuleTypeEnum.addedBefore:
          if (filter.added is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              added: (filter.added as AbsoluteDateRangeQuery).copyWith(
                before: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  -1,
                ),
              ),
            );
          } else {
            return filter.copyWith(
              added: AbsoluteDateRangeQuery(
                before: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  -1,
                ),
              ),
            );
          }
        case RuleTypeEnum.addedAfter:
          if (filter.added is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              added: (filter.added as AbsoluteDateRangeQuery).copyWith(
                after: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  1,
                ),
              ),
            );
          } else {
            return filter.copyWith(
              added: AbsoluteDateRangeQuery(
                after: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  1,
                ),
              ),
            );
          }
        case RuleTypeEnum.modifiedBefore:
          if (filter.modified is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              modified: (filter.modified as AbsoluteDateRangeQuery).copyWith(
                before: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  -1,
                ),
              ),
            );
          } else {
            return filter.copyWith(
              modified: AbsoluteDateRangeQuery(
                before: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  -1,
                ),
              ),
            );
          }
        case RuleTypeEnum.modifiedAfter:
          if (filter.modified is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              modified: (filter.modified as AbsoluteDateRangeQuery).copyWith(
                after: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  1,
                ),
              ),
            );
          } else {
            return filter.copyWith(
              modified: AbsoluteDateRangeQuery(
                after: offsetCalendarDate(
                  _dateTimeConverter.fromJson(value!),
                  1,
                ),
              ),
            );
          }
        case RuleTypeEnum.titleOrContentContains:
          return filter.copyWith(query: TextQuery.titleAndContent(value));
        case RuleTypeEnum.fulltextQuery:
          return _parseFulltextQuery(filter);
        case RuleTypeEnum.asnIs:
          return filter.copyWith(
            archiveSerialNumber: AsnQueryParameter.equals(
              value: int.parse(value!),
            ),
          );
        case RuleTypeEnum.doesNotHaveAsn:
          return filter.copyWith(
            archiveSerialNumber: _parseBool(value)
                ? AsnQueryParameter.empty()
                : AsnQueryParameter.notEmpty(),
          );
        case RuleTypeEnum.moreLikeThis:
          return filter.copyWith(moreLike: int.parse(value!));
        case RuleTypeEnum.hasTagsIn:
          final newIds = _parseIds(value);
          return filter.copyWith(
            tags: switch (filter.tags) {
              AnyAssignedTagsQuery(tagIds: var existing) =>
                AnyAssignedTagsQuery(tagIds: _mergeUniqueIds(existing, newIds)),
              _ => AnyAssignedTagsQuery(tagIds: newIds),
            },
          );
        case RuleTypeEnum.asnGreaterThan:
          return filter.copyWith(
            archiveSerialNumber: AsnQueryParameter.greaterThan(
              value: int.parse(value!),
            ),
          );
        case RuleTypeEnum.asnLessThan:
          return filter.copyWith(
            archiveSerialNumber: AsnQueryParameter.lessThan(
              value: int.parse(value!),
            ),
          );
        case RuleTypeEnum.hasCorrespondentIn:
          return filter.copyWith(
            correspondent: _mergeIncludeIdParameter(
              filter.correspondent,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.doesNotHaveCorrespondentIn:
          return filter.copyWith(
            correspondent: _mergeExcludeIdParameter(
              filter.correspondent,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.doesNotHaveDocumentTypeIn:
          return filter.copyWith(
            documentType: _mergeExcludeIdParameter(
              filter.documentType,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.hasStoragePathIn:
          return filter.copyWith(
            storagePath: _mergeIncludeIdParameter(
              filter.storagePath,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.doesNotHaveStoragePathIn:
          return filter.copyWith(
            storagePath: _mergeExcludeIdParameter(
              filter.storagePath,
              _parseIds(value),
            ),
          );
        case RuleTypeEnum.ownerIs:
          return filter.copyWith(
            owner: value == null
                ? const NotAssignedIdQueryParameter()
                : IdQueryParameter.single(id: int.parse(value!)),
          );
        case RuleTypeEnum.hasOwnerIn:
          return filter.copyWith(
            owner: _mergeIncludeIdParameter(filter.owner, _parseIds(value)),
          );
        case RuleTypeEnum.doesNotHaveOwner:
          return filter.copyWith(
            owner: _parseBool(value)
                ? const NotAssignedIdQueryParameter()
                : const AnyAssignedIdQueryParameter(),
          );
        case RuleTypeEnum.doesNotHaveOwnerIn:
          return filter.copyWith(
            owner: _mergeExcludeIdParameter(filter.owner, _parseIds(value)),
          );
        case RuleTypeEnum.createdTo:
          if (filter.created is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              created: (filter.created as AbsoluteDateRangeQuery).copyWith(
                before: _dateTimeConverter.fromJson(value!),
              ),
            );
          } else {
            return filter.copyWith(
              created: AbsoluteDateRangeQuery(
                before: _dateTimeConverter.fromJson(value!),
              ),
            );
          }
        case RuleTypeEnum.createdFrom:
          if (filter.created is AbsoluteDateRangeQuery) {
            return filter.copyWith(
              created: (filter.created as AbsoluteDateRangeQuery).copyWith(
                after: _dateTimeConverter.fromJson(value!),
              ),
            );
          } else {
            return filter.copyWith(
              created: AbsoluteDateRangeQuery(
                after: _dateTimeConverter.fromJson(value!),
              ),
            );
          }
        case RuleTypeEnum.addedTo:
          final range = filter.added;
          return filter.copyWith(
            added: range is AbsoluteDateRangeQuery
                ? range.copyWith(before: _dateTimeConverter.fromJson(value!))
                : AbsoluteDateRangeQuery(
                    before: _dateTimeConverter.fromJson(value!),
                  ),
          );
        case RuleTypeEnum.addedFrom:
          final range = filter.added;
          return filter.copyWith(
            added: range is AbsoluteDateRangeQuery
                ? range.copyWith(after: _dateTimeConverter.fromJson(value!))
                : AbsoluteDateRangeQuery(
                    after: _dateTimeConverter.fromJson(value!),
                  ),
          );
      }
    } catch (e) {
      logger.fe(
        'Error applying filter rule $ruleType with value $value: $e',
        className: runtimeType.toString(),
        methodName: 'applyToFilter',
      );
      return filter;
    }
  }

  static bool _parseBool(String? value) {
    if (value == 'true') return true;
    if (value == 'false') return false;
    throw FormatException('Invalid filter rule boolean: $value');
  }

  static List<int> _parseIds(String? value) =>
      value!.split(',').map((s) => int.parse(s.trim())).toList();

  static List<int> _mergeUniqueIds(List<int>? existing, List<int> additions) {
    final merged = <int>[...?existing];
    for (final id in additions) {
      if (!merged.contains(id)) merged.add(id);
    }
    return merged;
  }

  static IdQueryParameter _mergeIncludeIdParameter(
    IdQueryParameter current,
    List<int> additions,
  ) {
    final existing = switch (current) {
      IncludeIdsQueryParameter(:final ids) => ids,
      SingleIdQueryParameter(:final id) => [id],
      _ => const <int>[],
    };
    return IncludeIdsQueryParameter(ids: _mergeUniqueIds(existing, additions));
  }

  static IdQueryParameter _mergeExcludeIdParameter(
    IdQueryParameter current,
    List<int> additions,
  ) {
    final existing = switch (current) {
      ExcludeIdsQueryParameter(:final ids) => ids,
      _ => const <int>[],
    };
    return IdQueryParameter.exclude(ids: _mergeUniqueIds(existing, additions));
  }

  DocumentFilter _parseFulltextQuery(DocumentFilter filter) {
    assert(value != null);
    final extendedQueryValues = value!.split(",").reversed;

    for (final query in extendedQueryValues) {
      if (RegExp(lastNDateRangeQueryRegex).hasMatch(query)) {
        filter = _parseRelativeDateRangeQuery(query, filter);
      } else {
        filter = filter.copyWith(query: TextQuery.extended(query));
      }
    }
    return filter;
  }

  DocumentFilter _parseRelativeDateRangeQuery(
    String query,
    final DocumentFilter filter,
  ) {
    DocumentFilter newFilter = filter;
    final matches = RegExp(lastNDateRangeQueryRegex).allMatches(query);
    for (final match in matches) {
      final field = match.namedGroup('field')!;
      final n = int.parse(match.namedGroup('n')!);
      final unit = match.namedGroup('unit')!;
      switch (field) {
        case 'created':
          newFilter = newFilter.copyWith(
            created: RelativeDateRangeQuery(
              n,
              DateRangeUnit.values.byName(unit),
            ),
            query: newFilter.query.copyWith(queryType: QueryType.extended),
          );
          break;
        case 'added':
          newFilter = newFilter.copyWith(
            added: RelativeDateRangeQuery(n, DateRangeUnit.values.byName(unit)),
            query: newFilter.query.copyWith(queryType: QueryType.extended),
          );
          break;
        case 'modified':
          newFilter = newFilter.copyWith(
            modified: RelativeDateRangeQuery(
              n,
              DateRangeUnit.values.byName(unit),
            ),
            query: newFilter.query.copyWith(queryType: QueryType.extended),
          );
          break;
      }
    }
    return newFilter;
  }
}

extension ToFilterRuleExtension on DocumentFilter {
  ///
  /// Converts a [DocumentFilter] to a list of [FilterRule]s.
  ///
  List<SavedViewFilterRule> toFilterRules() {
    List<SavedViewFilterRule> filterRules = [];
    void addRule(RuleTypeEnum type, Object? value) {
      if (value != null) {
        filterRules.add(
          SavedViewFilterRule(ruleType: type, value: value.toString()),
        );
      }
    }

    addRule(RuleTypeEnum.contentContains, contentContains);
    addRule(RuleTypeEnum.isInInbox, isInInbox);
    addRule(RuleTypeEnum.createdYearIs, createdYear);
    addRule(RuleTypeEnum.createdMonthIs, createdMonth);
    addRule(RuleTypeEnum.createdDayIs, createdDay);
    addRule(RuleTypeEnum.hasCustomFieldValue, customFieldValue);
    if (customFieldsAll?.isNotEmpty ?? false) {
      addRule(RuleTypeEnum.hasCustomFields, customFieldsAll!.join(','));
    }
    if (customFieldsAny?.isNotEmpty ?? false) {
      addRule(RuleTypeEnum.hasCustomFieldIn, customFieldsAny!.join(','));
    }
    if (customFieldsNone?.isNotEmpty ?? false) {
      addRule(
        RuleTypeEnum.doesNotHaveCustomFieldIn,
        customFieldsNone!.join(','),
      );
    }
    addRule(RuleTypeEnum.doesNotHaveCustomField, hasCustomFields);
    addRule(RuleTypeEnum.customFieldsQuery, customFieldsQuery);
    addRule(RuleTypeEnum.isSharedByMe, sharedByUser);
    addRule(RuleTypeEnum.mimeTypeIs, mimeType);
    addRule(RuleTypeEnum.hasDuplicates, hasDuplicates);
    addRule(RuleTypeEnum.moreLikeThis, moreLike);
    switch (owner) {
      case SingleIdQueryParameter(id: final id):
        addRule(RuleTypeEnum.ownerIs, id);
      case IncludeIdsQueryParameter(ids: final ids):
        addRule(RuleTypeEnum.hasOwnerIn, ids.join(','));
      case ExcludeIdsQueryParameter(ids: final ids):
        addRule(RuleTypeEnum.doesNotHaveOwnerIn, ids.join(','));
      case NotAssignedIdQueryParameter():
        addRule(RuleTypeEnum.doesNotHaveOwner, true);
      case AnyAssignedIdQueryParameter():
        addRule(RuleTypeEnum.doesNotHaveOwner, false);
      case UnsetIdQueryParameter():
        break;
    }
    final corrRule = switch (correspondent) {
      NotAssignedIdQueryParameter() => SavedViewFilterRule(
        ruleType: RuleTypeEnum.correspondentIs,
        value: null,
      ),
      IncludeIdsQueryParameter(ids: var ids) => SavedViewFilterRule(
        ruleType: RuleTypeEnum.hasCorrespondentIn,
        value: ids.join(','),
      ),
      AnyAssignedIdQueryParameter() => SavedViewFilterRule(
        ruleType: RuleTypeEnum.correspondentIs,
        value: '-1',
      ),
      ExcludeIdsQueryParameter(ids: var ids) => SavedViewFilterRule(
        ruleType: RuleTypeEnum.doesNotHaveCorrespondentIn,
        value: ids.join(','),
      ),
      _ => null,
    };
    if (corrRule != null) {
      filterRules.add(corrRule);
    }

    final docTypeRule = switch (documentType) {
      NotAssignedIdQueryParameter() => SavedViewFilterRule(
        ruleType: RuleTypeEnum.documentTypeIs,
        value: null,
      ),
      IncludeIdsQueryParameter(ids: var ids) => SavedViewFilterRule(
        ruleType: RuleTypeEnum.hasDocumentTypeIn,
        value: ids.join(','),
      ),
      AnyAssignedIdQueryParameter() => SavedViewFilterRule(
        ruleType: RuleTypeEnum.documentTypeIs,
        value: '-1',
      ),
      ExcludeIdsQueryParameter(ids: var ids) => SavedViewFilterRule(
        ruleType: RuleTypeEnum.doesNotHaveDocumentTypeIn,
        value: ids.join(','),
      ),
      _ => null,
    };

    if (docTypeRule != null) {
      filterRules.add(docTypeRule);
    }

    final sPathRule = switch (storagePath) {
      NotAssignedIdQueryParameter() => SavedViewFilterRule(
        ruleType: RuleTypeEnum.storagePathIs,
        value: null,
      ),
      IncludeIdsQueryParameter(ids: var ids) => SavedViewFilterRule(
        ruleType: RuleTypeEnum.hasStoragePathIn,
        value: ids.join(','),
      ),
      AnyAssignedIdQueryParameter() => SavedViewFilterRule(
        ruleType: RuleTypeEnum.storagePathIs,
        value: '-1',
      ),
      ExcludeIdsQueryParameter(ids: var ids) => SavedViewFilterRule(
        ruleType: RuleTypeEnum.doesNotHaveStoragePathIn,
        value: ids.join(','),
      ),
      _ => null,
    };

    if (sPathRule != null) {
      filterRules.add(sPathRule);
    }
    final tagRules = switch (tags) {
      NotAssignedTagsQuery() => [
        SavedViewFilterRule(ruleType: RuleTypeEnum.hasAnyTag, value: 'false'),
      ],
      AnyAssignedTagsQuery(tagIds: var tagIds) when tagIds.isNotEmpty => [
        for (final id in tagIds)
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.hasTagsIn,
            value: id.toString(),
          ),
      ],
      AnyAssignedTagsQuery() => [
        SavedViewFilterRule(ruleType: RuleTypeEnum.hasAnyTag, value: 'true'),
      ],
      IdsTagsQuery(include: var include, exclude: var exclude) => [
        ...include.map(
          (id) => SavedViewFilterRule(
            ruleType: RuleTypeEnum.hasTag,
            value: id.toString(),
          ),
        ),
        ...exclude.map(
          (id) => SavedViewFilterRule(
            ruleType: RuleTypeEnum.doesNotHaveTag,
            value: id.toString(),
          ),
        ),
      ],
    };

    filterRules.addAll(tagRules);

    if (query.queryText != null) {
      switch (query.queryType) {
        case QueryType.title:
        case QueryType.titleSearch:
          filterRules.add(
            SavedViewFilterRule(
              ruleType: query.queryType == QueryType.titleSearch
                  ? RuleTypeEnum.simpleTitleSearch
                  : RuleTypeEnum.titleContains,
              value: query.queryText!,
            ),
          );
          break;
        case QueryType.titleAndContent:
        case QueryType.simpleText:
          filterRules.add(
            SavedViewFilterRule(
              ruleType: query.queryType == QueryType.simpleText
                  ? RuleTypeEnum.simpleTextSearch
                  : RuleTypeEnum.titleOrContentContains,
              value: query.queryText!,
            ),
          );
          break;
        case QueryType.extended:
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.fulltextQuery,
              value: query.queryText!,
            ),
          );
          break;
        case QueryType.asn:
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.asnIs,
              value: query.queryText!,
            ),
          );
          break;
      }
    }
    if (archiveSerialNumber != null) {
      switch (archiveSerialNumber!) {
        case EqualsAsnQueryParameter(value: var value):
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.asnIs,
              value: value.toString(),
            ),
          );
          break;
        case EmptyAsnQueryParameter():
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.doesNotHaveAsn,
              value: 'true',
            ),
          );
          break;
        case NotEmptyAsnQueryParameter():
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.doesNotHaveAsn,
              value: 'false',
            ),
          );
          break;
        case GreaterThanAsnQueryParameter(value: var value):
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.asnGreaterThan,
              value: value.toString(),
            ),
          );
          break;
        case LessThanAsnQueryParameter(value: var value):
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.asnLessThan,
              value: value.toString(),
            ),
          );
          break;
      }
    }

    // Parse created at
    switch (created) {
      case AbsoluteDateRangeQuery(after: var after, before: var before):
        if (after != null) {
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.createdFrom,
              value: apiDateFormat.format(after),
            ),
          );
        }
        if (before != null) {
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.createdTo,
              value: apiDateFormat.format(before),
            ),
          );
        }
        break;
      case RelativeDateRangeQuery():
        filterRules.add(
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.fulltextQuery,
            value: created
                .toQueryParameter(DateRangeQueryField.created)
                .values
                .first,
          ),
        );
        break;
      default:
        break;
    }

    // Parse added at
    switch (added) {
      case AbsoluteDateRangeQuery(after: var after, before: var before):
        if (after != null) {
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.addedFrom,
              value: apiDateFormat.format(after),
            ),
          );
        }
        if (before != null) {
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.addedTo,
              value: apiDateFormat.format(before),
            ),
          );
        }
        break;
      case RelativeDateRangeQuery():
        filterRules.add(
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.fulltextQuery,
            value: added
                .toQueryParameter(DateRangeQueryField.added)
                .values
                .first,
          ),
        );
        break;
      default:
        break;
    }

    // Parse modified at
    switch (modified) {
      case AbsoluteDateRangeQuery(after: var after, before: var before):
        if (after != null) {
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.modifiedAfter,
              value: apiDateFormat.format(offsetCalendarDate(after, -1)),
            ),
          );
        }
        if (before != null) {
          filterRules.add(
            SavedViewFilterRule(
              ruleType: RuleTypeEnum.modifiedBefore,
              value: apiDateFormat.format(offsetCalendarDate(before, 1)),
            ),
          );
        }
        break;
      case RelativeDateRangeQuery():
        filterRules.add(
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.fulltextQuery,
            value: modified
                .toQueryParameter(DateRangeQueryField.modified)
                .values
                .first,
          ),
        );
        break;
      default:
        break;
    }

    //Join values of all extended filter rules if exist
    if (filterRules
        .where((e) => e.ruleType == RuleTypeEnum.fulltextQuery)
        .isNotEmpty) {
      final mergedFulltextQueryRule = filterRules
          .where((r) => r.ruleType == RuleTypeEnum.fulltextQuery)
          .map((e) => e.value)
          .join(",");
      filterRules
        ..removeWhere(
          (element) => element.ruleType == RuleTypeEnum.fulltextQuery,
        )
        ..add(
          SavedViewFilterRule(
            ruleType: RuleTypeEnum.fulltextQuery,
            value: mergedFulltextQueryRule,
          ),
        );
    }
    return filterRules;
  }
}

extension FilterRuleToRequest on List<SavedViewFilterRule> {
  List<SavedViewFilterRuleRequest> toRequest() {
    return map(
      (rule) => SavedViewFilterRuleRequest(
        ruleType: rule.ruleType,
        value: rule.value,
      ),
    ).toList();
  }
}
