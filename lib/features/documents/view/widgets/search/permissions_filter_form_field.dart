import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/core/repository/user_repository.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form_field.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// The part of a [DocumentFilter] controlled by the permissions filter.
typedef PermissionsFilter = ({IdQueryParameter owner, int? sharedByUser});

enum _Preset { all, mine, sharedWithMe, sharedByMe, unowned, custom }

class PermissionsFilterFormField extends StatelessWidget {
  final String name;
  final PermissionsFilter initialValue;
  final int currentUserId;

  const PermissionsFilterFormField({
    super.key,
    required this.name,
    required this.initialValue,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final canViewUsers = context.uiSettings.hasPermission(
      PermissionAction.view,
      PermissionTarget.user,
    );
    return FormBuilderField<PermissionsFilter>(
      name: name,
      initialValue: initialValue,
      builder: (field) {
        final value = field.value!;
        final preset = _presetOf(value);
        return Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in _Preset.values)
                    if (option != _Preset.custom || preset == _Preset.custom)
                      ChoiceChip(
                        label: Text(_label(context, option)),
                        selected: preset == option,
                        onSelected: (_) => field.didChange(_valueOf(option)),
                      ),
                ],
              ),
            ),
            if (preset == _Preset.all)
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text(S.of(context)!.filterHideUnowned),
                value: value.owner is AnyAssignedIdQueryParameter,
                onChanged: (hide) => field.didChange((
                  owner: hide
                      ? const IdQueryParameter.anyAssigned()
                      : const IdQueryParameter.unset(),
                  sharedByUser: null,
                )),
              ),
            if (canViewUsers)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MultiLabelInput<User>(
                  query: context.read<UserRepository>().getAllQuery(),
                  idOf: (user) => user.id,
                  nameOf: (user) => user.username,
                  labelText: S.of(context)!.filterUsers,
                  prefixIcon: const Icon(Icons.group_outlined),
                  value: value.sharedByUser == null
                      ? value.owner
                      : const IdQueryParameter.unset(),
                  onChanged: (owner) =>
                      field.didChange((owner: owner, sharedByUser: null)),
                ),
              ),
          ],
        );
      },
    );
  }

  _Preset _presetOf(PermissionsFilter value) {
    if (value.sharedByUser != null) {
      return value.sharedByUser == currentUserId &&
              value.owner is UnsetIdQueryParameter
          ? _Preset.sharedByMe
          : _Preset.custom;
    }
    return switch (value.owner) {
      UnsetIdQueryParameter() || AnyAssignedIdQueryParameter() => _Preset.all,
      SingleIdQueryParameter(:final id) when id == currentUserId =>
        _Preset.mine,
      IncludeIdsQueryParameter(:final ids)
          when ids.length == 1 && ids.first == currentUserId =>
        _Preset.mine,
      ExcludeIdsQueryParameter(:final ids)
          when ids.length == 1 && ids.first == currentUserId =>
        _Preset.sharedWithMe,
      NotAssignedIdQueryParameter() => _Preset.unowned,
      _ => _Preset.custom,
    };
  }

  PermissionsFilter _valueOf(_Preset preset) {
    return switch (preset) {
      _Preset.mine => (
        owner: IdQueryParameter.include(ids: [currentUserId]),
        sharedByUser: null,
      ),
      _Preset.sharedWithMe => (
        owner: IdQueryParameter.exclude(ids: [currentUserId]),
        sharedByUser: null,
      ),
      _Preset.sharedByMe => (
        owner: const IdQueryParameter.unset(),
        sharedByUser: currentUserId,
      ),
      _Preset.unowned => (
        owner: const IdQueryParameter.notAssigned(),
        sharedByUser: null,
      ),
      _Preset.all || _Preset.custom => (
        owner: const IdQueryParameter.unset(),
        sharedByUser: null,
      ),
    };
  }

  String _label(BuildContext context, _Preset preset) {
    final l10n = S.of(context)!;
    return switch (preset) {
      _Preset.all => l10n.all,
      _Preset.mine => l10n.filterMyDocuments,
      _Preset.sharedWithMe => l10n.filterSharedWithMe,
      _Preset.sharedByMe => l10n.filterSharedByMe,
      _Preset.unowned => l10n.filterUnowned,
      _Preset.custom => l10n.filterPermissionsCustom,
    };
  }
}
