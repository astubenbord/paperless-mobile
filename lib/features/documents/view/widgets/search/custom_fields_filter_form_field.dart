import 'package:animations/animations.dart';
import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/features/labels/view/widgets/query_label_option_chip.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:paperless_mobile/helpers/custom_field_icon_mappings.dart';

/// Custom fields a document must have ([include]) or must not have
/// ([exclude]) at the same time. [hasAny] additionally requires that a
/// document has (true) or has no (false) custom fields at all.
typedef CustomFieldsSelection = ({
  List<int> include,
  List<int> exclude,
  bool? hasAny,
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
                  )),
                ),
            ];

            return Container(
              margin: const EdgeInsets.only(top: 6),
              child: OpenContainer<CustomFieldsSelection>(
                middleColor: colors.surface,
                closedColor: colors.surface,
                openColor: colors.surface,
                closedShape: InputBorder.none,
                openElevation: 0,
                closedElevation: 0,
                tappable: enabled,
                closedBuilder: (context, openForm) => GestureDetector(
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
                openBuilder: (context, closeForm) => _CustomFieldsSelectionForm(
                  customFields: customFields,
                  initialValue: value,
                  onSubmit: closeForm,
                ),
                onClosed: (data) {
                  if (data != null) field.didChange(data);
                },
              ),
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

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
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
