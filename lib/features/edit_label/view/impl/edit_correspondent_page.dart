import 'package:paperless_mobile/core/widgets/form_builder_fields/set_permissions_form_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/features/edit_label/view/edit_label_page.dart';
import 'package:paperless_mobile/features/edit_label/view/label_form_values.dart';

class EditCorrespondentPage extends StatelessWidget {
  final Correspondent correspondent;
  const EditCorrespondentPage({super.key, required this.correspondent});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        return EditLabelPage(
          initialValue: correspondent,
          initialRequest: CorrespondentRequest(
            name: correspondent.name,
            match: correspondent.match,
            matchingAlgorithm: correspondent.matchingAlgorithm,
            isInsensitive: correspondent.isInsensitive,
            owner: correspondent.owner,
            setPermissions: SetPermissionsFormField.defaultValue(context),
          ),
          buildRequest: _buildRequest,
          editMutation: context.correspondentRepository.putMutation(
            correspondent.id,
          ),
          deleteMutation: context.correspondentRepository.deleteMutation(
            correspondent.id,
          ),
          canDelete: context.uiSettings$.canDeleteCorrespondents,
        );
      },
    );
  }

  static CorrespondentRequest _buildRequest(
    LabelFormValues values,
    FormBuilderState formState,
  ) {
    return CorrespondentRequest(
      name: values.name,
      match: values.match,
      matchingAlgorithm: values.matchingAlgorithm,
      isInsensitive: values.isInsensitive,
      owner: values.owner,
      setPermissions: values.setPermissions,
    );
  }
}
