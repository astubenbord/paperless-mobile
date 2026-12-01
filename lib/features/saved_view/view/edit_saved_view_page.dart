import 'package:cached_query_flutter/cached_query_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:go_router/go_router.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/core/repository/user_profile_repository.dart';
import 'package:paperless_mobile/core/widgets/form_builder_fields/set_permissions_form_field.dart';
import 'package:paperless_mobile/core/widgets/icon_loading_widget.dart';
import 'package:paperless_mobile/features/saved_view/view/saved_view_icon_mapper.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:paperless_mobile/helpers/message_helpers.dart';
import 'package:provider/provider.dart';

const _fkName = 'name';
const _fkIcon = 'icon';
const _fkShowOnDashboard = 'show_on_dashboard';
const _fkShowInSidebar = 'show_in_sidebar';
const _fkSetPermissions = 'set_permissions';

class EditSavedViewPage extends StatefulWidget {
  final SavedView savedView;
  const EditSavedViewPage({super.key, required this.savedView});

  @override
  State<EditSavedViewPage> createState() => _EditSavedViewPageState();
}

class _EditSavedViewPageState extends State<EditSavedViewPage> {
  final _savedViewFormKey = GlobalKey<FormBuilderState>();
  late final Mutation<SavedView, SavedViewRequest> _updateMutation;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _updateMutation = context.savedViewRepository.putMutation(
      widget.savedView.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context)!.editView)),
      floatingActionButton: MutationBuilder(
        mutation: _updateMutation,
        builder: (context, state, _) {
          return FloatingActionButton.extended(
            heroTag: "fab_edit_saved_view_page",
            icon: state.isLoading
                ? IconLoadingWidget()
                : const Icon(Icons.save),
            onPressed: state.isLoading ? null : _onCreate,
            label: Text(S.of(context)!.saveChanges),
          );
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            FormBuilder(
              key: _savedViewFormKey,
              child: Column(
                spacing: 16,
                children: [
                  FormBuilderTextField(
                    initialValue: widget.savedView.name,
                    name: _fkName,
                    validator: (value) {
                      if (value?.trim().isEmpty ?? true) {
                        return S.of(context)!.thisFieldIsRequired;
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      label: Text(S.of(context)!.name),
                      errorText: _errors[_fkName],
                    ),
                    onChanged: (_) => _clearErrors(),
                  ),
                  FormBuilderDropdown<IconEnum>(
                    name: _fkIcon,
                    initialValue: widget.savedView.icon ?? IconEnum.funnel,
                    decoration: InputDecoration(
                      labelText: S.of(context)!.savedViewIcon,
                      errorText: _errors[_fkIcon],
                    ),
                    onChanged: (_) => _clearErrors(),
                    items: IconEnum.values
                        .map(
                          (icon) => DropdownMenuItem<IconEnum>(
                            value: icon,
                            child: Row(
                              spacing: 4,
                              children: [
                                Icon(savedViewMaterialIcon(icon)),
                                Text(icon.value),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  FormBuilderField<bool>(
                    name: _fkShowOnDashboard,
                    initialValue:
                        context
                            .uiSettings$
                            .settings
                            ?.savedViews
                            ?.dashboardViewsVisibleIds
                            ?.contains(widget.savedView.id) ??
                        false,
                    builder: (field) {
                      return CheckboxListTile(
                        value: field.value,
                        title: Text(S.of(context)!.showOnDashboard),
                        onChanged: (value) => field.didChange(value),
                      );
                    },
                  ),
                  FormBuilderField<bool>(
                    name: _fkShowInSidebar,
                    initialValue:
                        context
                            .uiSettings$
                            .settings
                            ?.savedViews
                            ?.sidebarViewsVisibleIds
                            ?.contains(widget.savedView.id) ??
                        false,
                    builder: (field) {
                      return CheckboxListTile(
                        value: field.value,
                        title: Text(S.of(context)!.showInSidebar),
                        onChanged: (value) => field.didChange(value),
                      );
                    },
                  ),
                  SetPermissionsFormField(
                    name: _fkSetPermissions,
                    initialValue: widget.savedView.toRequest().setPermissions,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onCreate() async {
    if (!(_savedViewFormKey.currentState?.saveAndValidate() ?? false)) return;

    try {
      final formState = _savedViewFormKey.currentState!;
      final savedView = widget.savedView.toDocumentFilter().toSavedViewRequest(
        name: formState.value[_fkName] as String,
        icon: formState.value[_fkIcon] as IconEnum,
        showInSidebar: formState.value[_fkShowInSidebar] as bool,
        showOnDashboard: formState.value[_fkShowOnDashboard] as bool,
        setPermissions: formState.value[_fkSetPermissions] as SetPermissions,
      );
      final mutationResult = await _updateMutation.mutate(savedView);
      if (mutationResult is MutationError) {
        throw mutationResult.error;
      }
      if (!mounted) return;
      await context
          .read<SessionDataRepository>()
          .userProfileQuery(context.loggedInAppUserId!)
          .refetch();
      if (mounted) context.pop();
    } on PaperlessApiException catch (error, stackTrace) {
      if (mounted) showErrorMessage(context, error, stackTrace);
    } on PaperlessFormValidationException catch (error) {
      _handleValidationError(error);
    } catch (error, stackTrace) {
      if (mounted) showGenericError(context, error, stackTrace);
    }
  }

  void _clearErrors() {
    if (_errors.isNotEmpty) setState(() => _errors = {});
  }

  void _handleValidationError(PaperlessFormValidationException error) {
    if (!mounted) return;
    final fieldErrors = Map<String, String>.from(error.validationMessages)
      ..removeWhere((key, _) => key != _fkName && key != _fkIcon);
    final unhandledErrors = error.validationMessages.entries
        .where((entry) => entry.key != _fkName && entry.key != _fkIcon)
        .map((entry) => '${entry.key}: ${entry.value}')
        .join('\n');

    setState(() => _errors = fieldErrors);
    if (unhandledErrors.isNotEmpty) {
      showGenericError(context, unhandledErrors);
    }
  }
}
