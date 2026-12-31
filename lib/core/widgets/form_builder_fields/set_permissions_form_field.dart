import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/core/repository/user_repository.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form_field.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Form field editing the view/edit users of [SetPermissions].
///
/// Groups cannot be edited here and are carried over from the initial value.
class SetPermissionsFormField extends StatelessWidget {
  final String name;
  final SetPermissions? initialValue;

  const SetPermissionsFormField({
    super.key,
    required this.name,
    this.initialValue,
  });

  static SetPermissions defaultValue(BuildContext context) =>
      SetPermissions.fromDefaults(context.uiSettings.settings?.permissions);

  @override
  Widget build(BuildContext context) {
    final canViewUsers = context.uiSettings.hasPermission(
      PermissionAction.view,
      PermissionTarget.user,
    );
    return FormBuilderField<SetPermissions>(
      name: name,
      initialValue: initialValue ?? defaultValue(context),
      builder: (field) {
        final value = field.value!;
        if (!canViewUsers) return const SizedBox.shrink();
        return Column(
          spacing: 16,
          children: [
            _usersInput(
              context,
              label: S.of(context)!.permissionsCanView,
              icon: Icons.visibility_outlined,
              users: value.view?.users ?? const [],
              onChanged: (users) => field.didChange(
                SetPermissions(
                  view: SetPermissionsScope(
                    users: users,
                    groups: value.view?.groups ?? const [],
                  ),
                  change: value.change,
                ),
              ),
            ),
            _usersInput(
              context,
              label: S.of(context)!.permissionsCanEdit,
              icon: Icons.edit_outlined,
              users: value.change?.users ?? const [],
              onChanged: (users) => field.didChange(
                SetPermissions(
                  view: value.view,
                  change: SetPermissionsScope(
                    users: users,
                    groups: value.change?.groups ?? const [],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _usersInput(
    BuildContext context, {
    required String label,
    required IconData icon,
    required List<int> users,
    required void Function(List<int> users) onChanged,
  }) {
    return MultiLabelInput<User>(
      query: context.read<UserRepository>().getAllQuery(),
      idOf: (user) => user.id,
      nameOf: (user) => user.username,
      labelText: label,
      prefixIcon: Icon(icon),
      allowExclude: false,
      value: IdQueryParameter.include(ids: users),
      onChanged: (value) => onChanged(switch (value) {
        IncludeIdsQueryParameter(:final ids) => ids,
        SingleIdQueryParameter(:final id) => [id],
        _ => const [],
      }),
    );
  }
}
