import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/api/utils/custom_field_query_helper.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';

class _StubHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() => logger = Logger(level: Level.off));

  group('SavedView API v10 & v9 compatibility', () {
    test('parses SavedView response without permissions (POST/PUT v10)', () {
      final view = SavedView.fromJson({
        'id': 4,
        'name': 'Invoices',
        'icon': 'receipt',
        'sort_field': 'created',
        'sort_reverse': true,
        'filter_rules': [
          {'rule_type': 6, 'value': '1'},
          {'rule_type': 42, 'value': '["Submitted at","exists",false]'},
        ],
        'page_size': 50,
        'owner': 2,
        'user_can_change': true,
      });

      expect(view.id, 4);
      expect(view.permissions, isNull);
      expect(view.userCanChange, isTrue);
      expect(view.icon, IconEnum.receipt);
      expect(view.pageSize, 50);

      final req = view.toRequest();
      expect(req.icon, IconEnum.receipt);
      expect(req.pageSize, 50);
      expect(req.setPermissions.view?.users, isEmpty);
      expect(req.setPermissions.change?.users, isEmpty);
    });

    test(
      'resolves visibility from ui_settings on v10 and legacy flags on v9',
      () {
        final v10View = SavedView.fromJson({
          'id': 7,
          'name': 'V10 View',
          'filter_rules': [],
        });
        final v9View = SavedView.fromJson({
          'id': 8,
          'name': 'V9 View',
          'show_on_dashboard': true,
          'show_in_sidebar': true,
          'filter_rules': [],
        });

        final v10Settings = UiSettingsViewSettingsSavedViews(
          dashboardViewsVisibleIds: [7],
          sidebarViewsVisibleIds: [],
          sidebarViewsSortOrder: [7],
        );

        expect(v10View.isVisibleOnDashboard(v10Settings), isTrue);
        expect(v10View.isVisibleInSidebar(v10Settings), isFalse);
        expect(v9View.isVisibleOnDashboard(null), isTrue);
        expect(v9View.isVisibleInSidebar(null), isTrue);
        expect(v9View.isVisibleOnDashboard(v10Settings), isFalse);
      },
    );

    test(
      'PaperlessSavedViewsApiImpl updates ui_settings even when user key exists',
      () async {
        Map<String, dynamic>? postedUiSettings;
        final dio = Dio(BaseOptions(baseUrl: 'http://paperless.local'));
        dio.httpClientAdapter = _StubHttpAdapter((options) async {
          if (options.method == 'POST' && options.path == '/api/saved_views/') {
            return ResponseBody.fromString(
              jsonEncode({
                'id': 42,
                'name': 'Open Invoices',
                'icon': 'funnel',
                'filter_rules': [],
                'owner': 1,
                'user_can_change': true,
              }),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'GET' && options.path == '/api/ui_settings/') {
            return ResponseBody.fromString(
              jsonEncode({
                'user': {'id': 1, 'username': 'admin'},
                'permissions': ['documents.view_savedview'],
                'settings': {
                  'saved_views': {
                    'dashboard_views_visible_ids': [1],
                    'sidebar_views_visible_ids': [1],
                  },
                },
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'POST' && options.path == '/api/ui_settings/') {
            postedUiSettings = Map<String, dynamic>.from(
              options.data as Map<String, dynamic>,
            );
            return ResponseBody.fromString(
              jsonEncode({'success': true}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString('{}', 404);
        });

        final api = PaperlessSavedViewsApiImpl(dio);
        final created = await api.create(
          SavedViewRequest(
            name: 'Open Invoices',
            showOnDashboard: true,
            showInSidebar: true,
            filterRules: const [],
            setPermissions: SetPermissions(view: null, change: null),
          ),
        );

        expect(created.id, 42);
        expect(postedUiSettings, isNotNull);
        final savedViews =
            (postedUiSettings!['settings'] as Map)['saved_views'] as Map;
        expect(savedViews['dashboard_views_visible_ids'], [1, 42]);
        expect(savedViews['sidebar_views_visible_ids'], [1, 42]);
      },
    );

    test(
      'omits null optional fields on API v10 bulk and saved view requests',
      () {
        final bulkEditJson = BulkEditRequest(
          documents: const [1, 2],
          method: MethodEnum.modifyTags,
          parameters: const {
            'add_tags': [3],
          },
        ).toJson();
        expect(bulkEditJson.containsKey('filters'), isFalse);
        expect(bulkEditJson.containsKey('excluded_documents'), isFalse);

        final bulkDownloadJson = BulkDownloadRequest(
          documents: const [1, 2],
        ).toJson();
        expect(bulkDownloadJson.containsKey('filters'), isFalse);
        expect(bulkDownloadJson.containsKey('excluded_documents'), isFalse);

        final bulkObjectsJson = BulkEditObjectsRequest(
          objects: const [1],
          objectType: ObjectTypeEnum.tags,
          operation: OperationEnum.delete,
        ).toJson();
        expect(bulkObjectsJson.containsKey('owner'), isFalse);
        expect(bulkObjectsJson.containsKey('permissions'), isFalse);

        final savedViewReqJson = SavedViewRequest(
          name: 'Test View',
          filterRules: const [],
          setPermissions: SetPermissions(view: null, change: null),
        ).toJson();
        expect(savedViewReqJson.containsKey('sort_reverse'), isFalse);

        final parsedBulkResult = BulkEditDocumentsResult.fromJson({
          'result': 'OK',
          'task_id': 'task-123',
        });
        expect(parsedBulkResult.taskId, 'task-123');
      },
    );
  });

  group('Multi-value SavedView filter rules (Paperless-ngx v3 format)', () {
    test('merges repeated multi:true rules instead of overwriting', () {
      final rules = [
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasCorrespondentIn,
          value: '1',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasCorrespondentIn,
          value: '2',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.doesNotHaveDocumentTypeIn,
          value: '5',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.doesNotHaveDocumentTypeIn,
          value: '6',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasStoragePathIn,
          value: '7',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasStoragePathIn,
          value: '8',
        ),
        SavedViewFilterRule(ruleType: RuleTypeEnum.hasOwnerIn, value: '9'),
        SavedViewFilterRule(ruleType: RuleTypeEnum.hasOwnerIn, value: '10'),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasCustomFields,
          value: '11',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasCustomFields,
          value: '12',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasCustomFieldIn,
          value: '13',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.hasCustomFieldIn,
          value: '14',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.doesNotHaveCustomFieldIn,
          value: '15',
        ),
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.doesNotHaveCustomFieldIn,
          value: '16',
        ),
      ];

      final filter = rules.fold(
        const DocumentFilter(),
        (acc, rule) => rule.applyToFilter(acc),
      );

      expect(filter.correspondent, const IdQueryParameter.include(ids: [1, 2]));
      expect(filter.documentType, const IdQueryParameter.exclude(ids: [5, 6]));
      expect(filter.storagePath, const IdQueryParameter.include(ids: [7, 8]));
      expect(filter.owner, const IdQueryParameter.include(ids: [9, 10]));
      expect(filter.customFieldsAll, [11, 12]);
      expect(filter.customFieldsAny, [13, 14]);
      expect(filter.customFieldsNone, [15, 16]);
    });

    test(
      'maps hasTagsIn to AnyAssignedTagsQuery (tags__id__in) and round-trips',
      () {
        final rules = [
          SavedViewFilterRule(ruleType: RuleTypeEnum.hasTagsIn, value: '3'),
          SavedViewFilterRule(ruleType: RuleTypeEnum.hasTagsIn, value: '4'),
        ];

        final filter = rules.fold(
          const DocumentFilter(),
          (acc, rule) => rule.applyToFilter(acc),
        );

        expect(filter.tags, const TagsQuery.anyAssigned(tagIds: [3, 4]));
        expect(filter.toQueryParameters(), containsPair('tags__id__in', '3,4'));
        expect(filter.toQueryParameters(), isNot(contains('tags__id__all')));
        expect(
          filter.toFilterRules().map((r) => (r.ruleType, r.value)).toList(),
          [(RuleTypeEnum.hasTagsIn, '3'), (RuleTypeEnum.hasTagsIn, '4')],
        );
      },
    );

    test('handles NEGATIVE_NULL_FILTER_VALUE (-1) as AnyAssigned', () {
      final rules = [
        SavedViewFilterRule(
          ruleType: RuleTypeEnum.correspondentIs,
          value: '-1',
        ),
        SavedViewFilterRule(ruleType: RuleTypeEnum.documentTypeIs, value: '-1'),
        SavedViewFilterRule(ruleType: RuleTypeEnum.storagePathIs, value: '-1'),
      ];
      final filter = rules.fold(
        const DocumentFilter(),
        (acc, rule) => rule.applyToFilter(acc),
      );

      expect(filter.correspondent, const IdQueryParameter.anyAssigned());
      expect(filter.documentType, const IdQueryParameter.anyAssigned());
      expect(filter.storagePath, const IdQueryParameter.anyAssigned());
    });

    test(
      'counts empty AnyAssignedTagsQuery (has any tag) as 1 active filter',
      () {
        const filter = DocumentFilter(tags: TagsQuery.anyAssigned());
        expect(filter.appliedFiltersCount, 1);
      },
    );
  });

  group('CustomFieldQueryHelper', () {
    test('parses, formats, and re-encodes simple and compound queries', () {
      final fields = [
        CustomField(id: 1, name: 'Submitted at', dataType: DataTypeEnum.date),
        CustomField(id: 2, name: 'Amount', dataType: DataTypeEnum.monetary),
      ];

      final single = CustomFieldQueryHelper.tryParseSimple(
        '["Submitted at","exists",false]',
      );
      expect(single, isNotNull);
      expect(single!.conditions, hasLength(1));
      expect(
        CustomFieldQueryHelper.formatCondition(single.conditions.first, fields),
        'Submitted at: !exists',
      );
      expect(
        CustomFieldQueryHelper.encode(single.conditions),
        '["Submitted at","exists",false]',
      );

      final compound = CustomFieldQueryHelper.tryParseSimple(
        '["AND",[[1,"exists",false],[2,"gte",100]]]',
      );
      expect(compound, isNotNull);
      expect(compound!.logicalOperator, 'AND');
      expect(compound.conditions, hasLength(2));
      expect(
        CustomFieldQueryHelper.formatCondition(compound.conditions[1], fields),
        'Amount >= 100',
      );
      expect(
        CustomFieldQueryHelper.encode(
          compound.conditions,
          logicalOperator: compound.logicalOperator,
        ),
        '["AND",[[1,"exists",false],[2,"gte",100]]]',
      );

      // Complex nested NOT queries return null so callers preserve them verbatim.
      expect(
        CustomFieldQueryHelper.tryParseSimple('["NOT",[1,"exists",true]]'),
        isNull,
      );
    });
  });

  group('getCollection pagination compatibility', () {
    test('handles both API v10 paginated map and API v9 raw list', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://paperless.local'));
      var returnList = true;
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        final payload = returnList
            ? [
                {'id': 1, 'task_id': 'abc', 'status': 'SUCCESS'},
              ]
            : {
                'count': 1,
                'results': [
                  {'id': 2, 'task_id': 'def', 'status': 'SUCCESS'},
                ],
              };
        return ResponseBody.fromString(
          jsonEncode(payload),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final v9Tasks = await getCollection<TasksView>(
        '/api/tasks/',
        TasksView.fromJson,
        ErrorCode.loadTasksError,
        client: dio,
      );
      expect(v9Tasks, hasLength(1));
      expect(v9Tasks.first.taskId, 'abc');

      returnList = false;
      final v10Tasks = await getCollection<TasksView>(
        '/api/tasks/',
        TasksView.fromJson,
        ErrorCode.loadTasksError,
        client: dio,
      );
      expect(v10Tasks, hasLength(1));
      expect(v10Tasks.first.taskId, 'def');
    });
  });
}
