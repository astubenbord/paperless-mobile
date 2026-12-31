import 'package:animations/animations.dart';
import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/api/utils/custom_field_query_helper.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/features/labels/view/widgets/query_label_option_chip.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:paperless_mobile/helpers/custom_field_icon_mappings.dart';

/// Custom fields a document must have ([include]) or must not have
/// ([exclude]) at the same time. [hasAny] additionally requires that a
/// document has (true) or has no (false) custom fields at all.
/// [customFieldsQuery] stores an optional Paperless-ngx v3 `custom_field_query`
/// JSON expression (rule type 42).
typedef CustomFieldsSelection = ({
  List<int> include,
  List<int> exclude,
  bool? hasAny,
  String? customFieldsQuery,
});

class CustomFieldsFilterFormField extends StatelessWidget {
  final String name;
  final CustomFieldsSelection initialValue;

  const CustomFieldsFilterFormField({
    super.key,
    required this.name,
    required this.initialValue,
  });

  @override
  Widget build(BuildContext context) {
    return FormBuilderField<CustomFieldsSelection>(
      name: name,
      initialValue: initialValue,
      builder: (field) {
        final value = field.value!;
        return QueryBuilder(
          query: context.customFieldRepository.getAllQuery(),
          builder: (context, state) {
            final customFields = state.data ?? <CustomField>[];
            final names = {for (final f in customFields) f.id: f.name};
            final enabled = customFields.isNotEmpty;
            final l10n = S.of(context)!;
            final colors = Theme.of(context).colorScheme;
            final parsedQuery = CustomFieldQueryHelper.tryParseSimple(
              value.customFieldsQuery,
            );
            final chips = <Widget>[
              if (value.hasAny != null)
                LabelQueryOptionChip(
                  exclude: false,
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSecondaryContainer,
                  labelText: value.hasAny!
                      ? l10n.anyAssigned
                      : l10n.notAssigned,
                  onDeleted: () => field.didChange((
                    include: value.include,
                    exclude: value.exclude,
                    hasAny: null,
                    customFieldsQuery: value.customFieldsQuery,
                  )),
                ),
              for (final id in value.include)
                LabelQueryOptionChip(
                  exclude: false,
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSecondaryContainer,
                  labelText: names[id] ?? '?',
                  onDeleted: () => field.didChange((
                    include: [...value.include]..remove(id),
                    exclude: value.exclude,
                    hasAny: value.hasAny,
                    customFieldsQuery: value.customFieldsQuery,
                  )),
                ),
              for (final id in value.exclude)
                LabelQueryOptionChip(
                  exclude: true,
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.onSecondaryContainer,
                  labelText: names[id] ?? '?',
                  onDeleted: () => field.didChange((
                    include: value.include,
                    exclude: [...value.exclude]..remove(id),
                    hasAny: value.hasAny,
                    customFieldsQuery: value.customFieldsQuery,
                  )),
                ),
              if (parsedQuery != null)
                for (var i = 0; i < parsedQuery.conditions.length; i++)
                  LabelQueryOptionChip(
                    exclude: false,
                    backgroundColor: colors.tertiaryContainer,
                    foregroundColor: colors.onTertiaryContainer,
                    labelText: CustomFieldQueryHelper.formatCondition(
                      parsedQuery.conditions[i],
                      customFields,
                    ),
                    onDeleted: () {
                      final remaining = [...parsedQuery.conditions]
                        ..removeAt(i);
                      field.didChange((
                        include: value.include,
                        exclude: value.exclude,
                        hasAny: value.hasAny,
                        customFieldsQuery: CustomFieldQueryHelper.encode(
                          remaining,
                          logicalOperator: parsedQuery.logicalOperator,
                        ),
                      ));
                    },
                  )
              else if (value.customFieldsQuery != null &&
                  value.customFieldsQuery!.trim().isNotEmpty)
                LabelQueryOptionChip(
                  exclude: false,
                  backgroundColor: colors.tertiaryContainer,
                  foregroundColor: colors.onTertiaryContainer,
                  labelText: l10n.filterCustomFieldComplexQuery,
                  onDeleted: () => field.didChange((
                    include: value.include,
                    exclude: value.exclude,
                    hasAny: value.hasAny,
                    customFieldsQuery: null,
                  )),
                ),
            ];

            return OpenContainer<CustomFieldsSelection>(
              middleColor: colors.surface,
              closedColor: colors.surface,
              openColor: colors.surface,
              closedShape: InputBorder.none,
              openElevation: 0,
              closedElevation: 0,
              tappable: enabled,
              closedBuilder: (context, openForm) => Container(
                margin: const EdgeInsets.only(top: 8),
                child: GestureDetector(
                  onTap: enabled ? openForm : null,
                  child: InputDecorator(
                    isEmpty: chips.isEmpty,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.all(12),
                      prefixIcon: const Icon(
                        Icons.dashboard_customize_outlined,
                      ),
                      enabled: enabled,
                      labelText: l10n.customFields,
                    ),
                    child: SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 4),
                        itemBuilder: (context, index) => chips[index],
                        itemCount: chips.length,
                      ),
                    ),
                  ),
                ),
              ),
              openBuilder: (context, closeForm) => _CustomFieldsSelectionForm(
                customFields: customFields,
                initialValue: value,
                onSubmit: closeForm,
              ),
              onClosed: (data) {
                if (data != null) field.didChange(data);
              },
            );
          },
        );
      },
    );
  }
}

enum _Selection { none, include, exclude }

class _CustomFieldsSelectionForm extends StatefulWidget {
  final List<CustomField> customFields;
  final CustomFieldsSelection initialValue;
  final void Function({CustomFieldsSelection? returnValue}) onSubmit;

  const _CustomFieldsSelectionForm({
    required this.customFields,
    required this.initialValue,
    required this.onSubmit,
  });

  @override
  State<_CustomFieldsSelectionForm> createState() =>
      _CustomFieldsSelectionFormState();
}

class _CustomFieldsSelectionFormState
    extends State<_CustomFieldsSelectionForm> {
  final _controller = TextEditingController();
  late final List<int> _include = [...widget.initialValue.include];
  late final List<int> _exclude = [...widget.initialValue.exclude];
  late bool? _hasAny = widget.initialValue.hasAny;
  late String? _rawComplexQuery;
  late List<CustomFieldQueryCondition> _conditions;
  late String _logicalOperator;

  @override
  void initState() {
    super.initState();
    final parsed = CustomFieldQueryHelper.tryParseSimple(
      widget.initialValue.customFieldsQuery,
    );
    if (parsed != null) {
      _conditions = [...parsed.conditions];
      _logicalOperator = parsed.logicalOperator;
      _rawComplexQuery = null;
    } else {
      _conditions = [];
      _logicalOperator = 'AND';
      _rawComplexQuery =
          (widget.initialValue.customFieldsQuery?.trim().isNotEmpty ?? false)
          ? widget.initialValue.customFieldsQuery
          : null;
    }
    _controller.addListener(() => setState(() {}));
  }

  String? _assembleCustomFieldsQuery() {
    if (_rawComplexQuery != null) return _rawComplexQuery;
    return CustomFieldQueryHelper.encode(
      _conditions,
      logicalOperator: _logicalOperator,
    );
  }

  Future<void> _addCondition() async {
    if (widget.customFields.isEmpty) return;
    final condition = await showDialog<CustomFieldQueryCondition>(
      context: context,
      builder: (context) =>
          _AddCustomFieldConditionDialog(customFields: widget.customFields),
    );
    if (condition != null) {
      setState(() {
        _rawComplexQuery = null;
        _conditions.add(condition);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _Selection _selectionOf(int id) => _include.contains(id)
      ? _Selection.include
      : _exclude.contains(id)
      ? _Selection.exclude
      : _Selection.none;

  // none -> include -> exclude -> none
  void _cycle(int id) {
    setState(() {
      switch (_selectionOf(id)) {
        case _Selection.none:
          _include.add(id);
        case _Selection.include:
          _include.remove(id);
          _exclude.add(id);
        case _Selection.exclude:
          _exclude.remove(id);
      }
    });
  }

  // none -> any assigned -> not assigned -> none
  void _cycleHasAny() {
    setState(() {
      _hasAny = switch (_hasAny) {
        null => true,
        true => false,
        false => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context)!;
    final theme = Theme.of(context);
    final query = _controller.text.trim().toLowerCase();
    final customFields = widget.customFields
        .where((field) => field.name.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        toolbarHeight: 72,
        leading: BackButton(color: theme.colorScheme.onSurface),
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            icon: const Icon(Icons.dashboard_customize_outlined),
            contentPadding: EdgeInsets.zero,
            hintText: l10n.searchCustomFields,
            border: InputBorder.none,
          ),
          textInputAction: TextInputAction.done,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.done),
            onPressed: () => widget.onSubmit(
              returnValue: (
                include: _include,
                exclude: _exclude,
                hasAny: _hasAny,
                customFieldsQuery: _assembleCustomFieldsQuery(),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: theme.colorScheme.outline),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              l10n.filterCustomFieldsHint,
              style: theme.textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (query.isEmpty)
                  _buildTile(
                    leading: const Icon(Icons.all_inclusive),
                    title: Text(
                      _hasAny == false ? l10n.notAssigned : l10n.anyAssigned,
                    ),
                    selection: switch (_hasAny) {
                      null => _Selection.none,
                      true => _Selection.include,
                      false => _Selection.exclude,
                    },
                    onTap: _cycleHasAny,
                  ),
                for (final field in customFields)
                  _buildTile(
                    leading: Icon(getCustomFieldIcon(field.dataType)),
                    title: Text(field.name),
                    selection: _selectionOf(field.id),
                    onTap: () => _cycle(field.id),
                  ),
                if (customFields.isEmpty)
                  Center(child: Text(l10n.noMatchesFound)),
                if (query.isEmpty && widget.customFields.isNotEmpty) ...[
                  const Divider(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.filterCustomFieldConditions,
                          style: theme.textTheme.titleSmall,
                        ),
                        TextButton.icon(
                          onPressed: _addCondition,
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(l10n.filterAddCustomFieldCondition),
                        ),
                      ],
                    ),
                  ),
                  if (_rawComplexQuery != null)
                    ListTile(
                      leading: const Icon(Icons.code),
                      title: Text(l10n.filterCustomFieldComplexQuery),
                      subtitle: Text(
                        _rawComplexQuery!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () =>
                            setState(() => _rawComplexQuery = null),
                      ),
                    ),
                  for (var i = 0; i < _conditions.length; i++)
                    ListTile(
                      leading: const Icon(Icons.filter_list),
                      title: Text(
                        CustomFieldQueryHelper.formatCondition(
                          _conditions[i],
                          widget.customFields,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () =>
                            setState(() => _conditions.removeAt(i)),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile({
    required Widget leading,
    required Widget title,
    required _Selection selection,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    final excluded = selection == _Selection.exclude;
    return ListTile(
      leading: leading,
      title: DefaultTextStyle.merge(
        style: TextStyle(
          decoration: excluded ? TextDecoration.lineThrough : null,
        ),
        child: title,
      ),
      selected: selection != _Selection.none,
      selectedColor: excluded ? colors.error : colors.primary,
      trailing: Icon(switch (selection) {
        _Selection.none => Icons.circle_outlined,
        _Selection.include => Icons.check_circle,
        _Selection.exclude => Icons.remove_circle,
      }),
      onTap: onTap,
    );
  }
}

class _AddCustomFieldConditionDialog extends StatefulWidget {
  final List<CustomField> customFields;

  const _AddCustomFieldConditionDialog({required this.customFields});

  @override
  State<_AddCustomFieldConditionDialog> createState() =>
      _AddCustomFieldConditionDialogState();
}

class _AddCustomFieldConditionDialogState
    extends State<_AddCustomFieldConditionDialog> {
  late CustomField _selectedField = widget.customFields.first;
  late CustomFieldQueryOperator _selectedOperator =
      CustomFieldQueryOperator.exists;
  bool _boolValue = false;
  final _valueController = TextEditingController();

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  bool get _isBooleanOperator =>
      _selectedOperator == CustomFieldQueryOperator.exists ||
      _selectedOperator == CustomFieldQueryOperator.isNull ||
      _selectedField.dataType == DataTypeEnum.boolean;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context)!;
    final operators = CustomFieldQueryOperator.supportedFor(
      _selectedField.dataType,
    );
    if (!operators.contains(_selectedOperator)) {
      _selectedOperator = operators.first;
    }

    return AlertDialog(
      title: Text(l10n.filterAddCustomFieldCondition),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<CustomField>(
              initialValue: _selectedField,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.customFields),
              items: [
                for (final field in widget.customFields)
                  DropdownMenuItem(
                    value: field,
                    child: Text(field.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (field) {
                if (field == null) return;
                setState(() {
                  _selectedField = field;
                  final nextOps = CustomFieldQueryOperator.supportedFor(
                    field.dataType,
                  );
                  if (!nextOps.contains(_selectedOperator)) {
                    _selectedOperator = nextOps.first;
                  }
                  _valueController.clear();
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CustomFieldQueryOperator>(
              initialValue: _selectedOperator,
              isExpanded: true,
              items: [
                for (final op in operators)
                  DropdownMenuItem(
                    value: op,
                    child: Text(_operatorLabel(l10n, op)),
                  ),
              ],
              onChanged: (op) {
                if (op == null) return;
                setState(() => _selectedOperator = op);
              },
            ),
            const SizedBox(height: 12),
            if (_isBooleanOperator)
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(
                      _selectedOperator == CustomFieldQueryOperator.exists
                          ? l10n.filterConditionExists
                          : _selectedOperator == CustomFieldQueryOperator.isNull
                          ? l10n.filterConditionIsNull
                          : l10n.filterYes,
                    ),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(
                      _selectedOperator == CustomFieldQueryOperator.exists
                          ? l10n.filterConditionNotExists
                          : _selectedOperator == CustomFieldQueryOperator.isNull
                          ? l10n.filterConditionIsNotNull
                          : l10n.filterNo,
                    ),
                  ),
                ],
                selected: {_boolValue},
                onSelectionChanged: (selected) {
                  setState(() => _boolValue = selected.first);
                },
              )
            else if (_selectedField.dataType == DataTypeEnum.date)
              TextField(
                controller: _valueController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: l10n.filterValue,
                  hintText: 'YYYY-MM-DD',
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() {
                      _valueController.text = apiDateFormat.format(picked);
                    });
                  }
                },
              )
            else
              TextField(
                controller: _valueController,
                keyboardType:
                    _selectedField.dataType == DataTypeEnum.integer ||
                        _selectedField.dataType == DataTypeEnum.float ||
                        _selectedField.dataType == DataTypeEnum.monetary
                    ? const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      )
                    : TextInputType.text,
                decoration: InputDecoration(labelText: l10n.filterValue),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            final Object? parsedValue = _buildConditionValue();
            if (!_isBooleanOperator &&
                (parsedValue == null ||
                    (parsedValue is String && parsedValue.isEmpty))) {
              return;
            }
            Navigator.of(context).pop(
              CustomFieldQueryCondition(
                fieldIdentifier: _selectedField.id,
                operator: _selectedOperator,
                value: parsedValue,
              ),
            );
          },
          child: Text(l10n.apply),
        ),
      ],
    );
  }

  Object? _buildConditionValue() {
    if (_isBooleanOperator) return _boolValue;
    final raw = _valueController.text.trim();
    if (raw.isEmpty) return null;
    return switch (_selectedField.dataType) {
      DataTypeEnum.integer => int.tryParse(raw),
      DataTypeEnum.float => double.tryParse(raw.replaceAll(',', '.')),
      _ => raw,
    };
  }

  String _operatorLabel(S l10n, CustomFieldQueryOperator op) {
    return switch (op) {
      CustomFieldQueryOperator.exists => l10n.filterConditionExists,
      CustomFieldQueryOperator.isNull => l10n.filterConditionIsNull,
      CustomFieldQueryOperator.exact => l10n.filterEquals,
      CustomFieldQueryOperator.iContains => l10n.filterConditionContains,
      CustomFieldQueryOperator.gt => l10n.filterGreaterThan,
      CustomFieldQueryOperator.gte => l10n.filterConditionGreaterOrEqual,
      CustomFieldQueryOperator.lt => l10n.filterLessThan,
      CustomFieldQueryOperator.lte => l10n.filterConditionLessOrEqual,
      CustomFieldQueryOperator.contains => l10n.filterConditionContains,
      CustomFieldQueryOperator.inList => 'In',
    };
  }
}
