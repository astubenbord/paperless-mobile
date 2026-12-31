import 'package:animations/animations.dart';
import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form.dart';
import 'package:paperless_mobile/features/labels/view/widgets/query_label_option_chip.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

class MultiLabelFormField<T> extends StatelessWidget {
  final Widget prefixIcon;
  final Query<List<T>> query;
  final int Function(T item) idOf;
  final String Function(T item) nameOf;
  final IdQueryParameter? initialValue;
  final String name;
  final String labelText;
  final FormFieldValidator? validator;
  final void Function(IdQueryParameter?)? onChanged;
  final bool allowExclude;

  const MultiLabelFormField({
    super.key,
    required this.name,
    required this.query,
    required this.idOf,
    required this.nameOf,
    required this.labelText,
    required this.prefixIcon,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.allowExclude = true,
  });

  @override
  Widget build(BuildContext context) {
    // FormBuilderField must be OUTSIDE QueryBuilder to keep a stable field reference
    // when the query cache updates.
    return FormBuilderField<IdQueryParameter>(
      name: name,
      initialValue: initialValue,
      onChanged: onChanged == null ? null : (value) => onChanged!(value),
      builder: (field) => MultiLabelInput<T>(
        query: query,
        idOf: idOf,
        nameOf: nameOf,
        labelText: labelText,
        prefixIcon: prefixIcon,
        allowExclude: allowExclude,
        value: field.value ?? const IdQueryParameter.unset(),
        onChanged: field.didChange,
      ),
    );
  }
}

/// The selection input of [MultiLabelFormField] without the form binding, for
/// composing it into other form fields.
class MultiLabelInput<T> extends StatelessWidget {
  final Widget prefixIcon;
  final Query<List<T>> query;
  final int Function(T item) idOf;
  final String Function(T item) nameOf;
  final String labelText;
  final bool allowExclude;
  final IdQueryParameter value;
  final void Function(IdQueryParameter value) onChanged;

  const MultiLabelInput({
    super.key,
    required this.query,
    required this.idOf,
    required this.nameOf,
    required this.labelText,
    required this.prefixIcon,
    required this.value,
    required this.onChanged,
    this.allowExclude = true,
  });

  @override
  Widget build(BuildContext context) {
    // A single id is displayed as a selection of one.
    final value = switch (this.value) {
      SingleIdQueryParameter(:final id) => IdQueryParameter.include(ids: [id]),
      final other => other,
    };
    return QueryBuilder(
      query: query,
      builder: (context, state) {
        final options = {
          for (final item in state.data ?? <T>[]) idOf(item): item,
        };
        final enabled = options.isNotEmpty;
        final children = _generateOptions(context, value, options);

        return Column(
          children: [
            OpenContainer<IdQueryParameter>(
              middleColor: Theme.of(context).colorScheme.surface,
              closedColor: Theme.of(context).colorScheme.surface,
              openColor: Theme.of(context).colorScheme.surface,
              closedShape: InputBorder.none,
              openElevation: 0,
              closedElevation: 0,
              tappable: enabled,
              closedBuilder: (context, openForm) {
                if (value is! AnyAssignedIdQueryParameter &&
                    value is! NotAssignedIdQueryParameter) {
                  return _buildMultiSelectionInput(
                    context,
                    enabled: enabled,
                    currentValue: value,
                    children: children.toList(),
                    openForm: openForm,
                  );
                }
                return _buildAssignmentOptionInput(
                  context,
                  openForm,
                  enabled,
                  value,
                );
              },
              openBuilder: (context, closeForm) => MultiLabelForm<T>(
                leadingIcon: prefixIcon,
                query: query,
                idOf: idOf,
                nameOf: nameOf,
                onSubmit: closeForm,
                initialValue: value,
                allowExclude: allowExclude,
              ),
              onClosed: (data) {
                if (data != null) {
                  onChanged(data);
                }
              },
            ),
          ],
        );
      },
    );
  }

  Iterable<Widget> _generateOptions(
    BuildContext context,
    IdQueryParameter query,
    Map<int, T> options,
  ) sync* {
    final widgets = switch (query) {
      IncludeIdsQueryParameter(ids: final ids) => [
        for (var i in ids)
          _buildIncludedLabelWidget(context, i, query, options),
      ],
      ExcludeIdsQueryParameter(ids: final ids) => [
        for (var id in ids)
          _buildExcludedLabelWidget(context, id, query, options),
      ],
      _ => <Widget>[],
    };
    for (var child in widgets) {
      yield child;
    }
  }

  Widget _buildIncludedLabelWidget(
    BuildContext context,
    int id,
    IdQueryParameter query,
    Map<int, T> options,
  ) {
    final label = options[id];

    return LabelQueryOptionChip(
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
      onDeleted: () {
        final newValue = switch (query) {
          IncludeIdsQueryParameter(ids: final ids) => IdQueryParameter.include(
            ids: ids.where((element) => element != id).toList(),
          ),
          _ => query,
        };
        onChanged(newValue);
      },
      exclude: false,
      labelText: label == null ? '?' : nameOf(label),
    );
  }

  Widget _buildExcludedLabelWidget(
    BuildContext context,
    int id,
    IdQueryParameter query,
    Map<int, T> options,
  ) {
    final label = options[id];

    return LabelQueryOptionChip(
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
      onDeleted: () {
        final newValue = switch (query) {
          ExcludeIdsQueryParameter(ids: final ids) => IdQueryParameter.exclude(
            ids: ids.where((element) => element != id).toList(),
          ),
          _ => query,
        };
        onChanged(newValue);
      },
      exclude: true,
      labelText: label == null ? '?' : nameOf(label),
    );
  }

  Widget _buildAssignmentOptionInput(
    BuildContext context,
    VoidCallback openForm,
    bool enabled,
    IdQueryParameter value,
  ) {
    final text = switch (value) {
      NotAssignedIdQueryParameter() => S.of(context)!.notAssigned,
      AnyAssignedIdQueryParameter() => S.of(context)!.anyAssigned,
      _ => '',
    };
    final controller = TextEditingController(text: text);

    return Container(
      margin: const EdgeInsets.only(top: 6),
      child: TextField(
        controller: controller,
        onTap: openForm,
        readOnly: true,
        enabled: enabled,
        decoration: InputDecoration(
          prefixIcon: prefixIcon,
          labelText: labelText,
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => onChanged(const IdQueryParameter.unset()),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildMultiSelectionInput(
    BuildContext context, {
    required List<Widget> children,
    required bool enabled,
    required VoidCallback openForm,
    required IdQueryParameter currentValue,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      child: GestureDetector(
        onTap: enabled ? openForm : null,
        child: InputDecorator(
          isEmpty: children.isEmpty,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.all(12),
            prefixIcon: prefixIcon,
            enabled: enabled,
            labelText: labelText,
          ),
          child: SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              separatorBuilder: (context, index) => const SizedBox(width: 4),
              itemBuilder: (context, index) => children[index],
              itemCount: children.length,
            ),
          ),
        ),
      ),
    );
  }
}
