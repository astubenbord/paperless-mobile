import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/core/extensions/flutter_extensions.dart';
import 'package:paperless_mobile/core/widgets/form_builder_fields/extended_date_range_form_field/form_builder_extended_date_range_picker.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/custom_fields_filter_form_field.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/filter_section.dart';
import 'package:paperless_mobile/features/documents/view/widgets/search/permissions_filter_form_field.dart';
import 'package:paperless_mobile/features/labels/tags/view/widgets/tags_form_field.dart';
import 'package:paperless_mobile/features/labels/view/widgets/multi_label_form_field.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

import 'text_query_form_field.dart';

class DocumentFilterForm extends StatefulWidget {
  static const fkCorrespondent = "correspondent";
  static const fkDocumentType = "documentType";
  static const fkStoragePath = "storagePath";
  static const fkTags = "tags";
  static const fkCustomFields = "customFields";
  static const fkQuery = "query";
  static const fkCreatedAt = "createdAt";
  static const fkAddedAt = "addedAt";
  static const fkPermissions = "permissions";

  /// Only the filters that can be edited in this form are replaced. All other
  /// filters (e.g. from saved views) are kept from [initialFilter].
  static DocumentFilter assembleFilter(
    GlobalKey<FormBuilderState> formKey,
    DocumentFilter initialFilter,
  ) {
    formKey.currentState?.save();
    final v = formKey.currentState!.value;
    final search = v[fkQuery] as SearchFilters;
    final permissions = v[fkPermissions] as PermissionsFilter?;
    final customFields = v[fkCustomFields] as CustomFieldsSelection?;
    return initialFilter.copyWith(
      correspondent:
          v[DocumentFilterForm.fkCorrespondent] as IdQueryParameter? ??
          initialFilter.correspondent,
      documentType:
          v[DocumentFilterForm.fkDocumentType] as IdQueryParameter? ??
          initialFilter.documentType,
      storagePath:
          v[DocumentFilterForm.fkStoragePath] as IdQueryParameter? ??
          initialFilter.storagePath,
      tags: v['tags'] as TagsQuery? ?? initialFilter.tags,
      query: search.query,
      created: (v[DocumentFilterForm.fkCreatedAt] as DateRangeQuery),
      added: (v[DocumentFilterForm.fkAddedAt] as DateRangeQuery),
      archiveSerialNumber: search.asn,
      mimeType: search.mimeType,
      hasDuplicates: search.hasDuplicates,
      owner: permissions?.owner ?? initialFilter.owner,
      sharedByUser: permissions == null
          ? initialFilter.sharedByUser
          : permissions.sharedByUser,
      // "Any of" (customFieldsAny) has no editor and is kept from the initial filter.
      customFieldsAll: customFields == null
          ? initialFilter.customFieldsAll
          : customFields.include.isEmpty
          ? null
          : customFields.include,
      customFieldsNone: customFields == null
          ? initialFilter.customFieldsNone
          : customFields.exclude.isEmpty
          ? null
          : customFields.exclude,
      hasCustomFields: customFields == null
          ? initialFilter.hasCustomFields
          : customFields.hasAny,
      customFieldsQuery: customFields == null
          ? initialFilter.customFieldsQuery
          : customFields.customFieldsQuery,
      page: 1,
    );
  }

  final Widget? header;
  final GlobalKey<FormBuilderState> formKey;
  final DocumentFilter initialFilter;
  final ScrollController? scrollController;
  final EdgeInsets padding;

  const DocumentFilterForm({
    super.key,
    this.header,
    required this.formKey,
    required this.initialFilter,
    this.scrollController,
    this.padding = const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
  });

  @override
  State<DocumentFilterForm> createState() => _DocumentFilterFormState();
}

class _DocumentFilterFormState extends State<DocumentFilterForm> {
  late bool _allowOnlyExtendedQuery;

  @override
  void initState() {
    super.initState();
    _allowOnlyExtendedQuery = widget.initialFilter.forceExtendedQuery;
  }

  @override
  Widget build(BuildContext context) {
    return FormBuilder(
      key: widget.formKey,
      child: CustomScrollView(
        controller: widget.scrollController,
        slivers: [
          if (widget.header != null) widget.header!,
          SliverToBoxAdapter(child: SizedBox(height: 8)),
          ..._buildFormFieldList(),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  List<Widget> _buildFormFieldList() {
    final l10n = S.of(context)!;
    return [
      TextQueryFormField(
        name: DocumentFilterForm.fkQuery,
        onlyExtendedQueryAllowed: _allowOnlyExtendedQuery,
        initialValue: (
          query: widget.initialFilter.query,
          asn: widget.initialFilter.archiveSerialNumber,
          mimeType: widget.initialFilter.mimeType,
          hasDuplicates: widget.initialFilter.hasDuplicates,
        ),
      ).paddedSymmetrically(horizontal: 16),
      FilterSection(
        icon: Icons.date_range_outlined,
        title: l10n.filterSectionDates,
        children: [
          FormBuilderExtendedDateRangePicker(
            name: DocumentFilterForm.fkCreatedAt,
            initialValue: widget.initialFilter.created,
            labelText: l10n.createdAt,
            onChanged: (_) => _checkQueryConstraints(),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          ),
          FormBuilderExtendedDateRangePicker(
            name: DocumentFilterForm.fkAddedAt,
            initialValue: widget.initialFilter.added,
            labelText: l10n.addedAt,
            onChanged: (_) => _checkQueryConstraints(),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          ),
        ],
      ),
      FilterSection(
        icon: Icons.label_outline,
        title: l10n.labels,
        children: [
          _buildCorrespondentFormField(),
          _buildDocumentTypeFormField(),
          _buildStoragePathFormField(),
          _buildTagsFormField(),
          _buildCustomFieldsFormField(),
        ],
      ),
      FilterSection(
        icon: Icons.lock_outline,
        title: l10n.permissions,
        children: [
          PermissionsFilterFormField(
            name: DocumentFilterForm.fkPermissions,
            currentUserId: context.loggedInUser.profile.id,
            initialValue: (
              owner: widget.initialFilter.owner,
              sharedByUser: widget.initialFilter.sharedByUser,
            ),
          ),
        ],
      ),
    ].map((e) => SliverToBoxAdapter(child: e)).toList();
  }

  void _checkQueryConstraints() {
    final fields = widget.formKey.currentState?.fields;
    final requiresExtended = [
      fields?[DocumentFilterForm.fkCreatedAt]?.value,
      fields?[DocumentFilterForm.fkAddedAt]?.value,
      widget.initialFilter.modified,
    ].any((value) => value is RelativeDateRangeQuery);
    if (requiresExtended) {
      setState(() => _allowOnlyExtendedQuery = true);
      final queryField =
          widget.formKey.currentState?.fields[DocumentFilterForm.fkQuery];
      final search = queryField?.value as SearchFilters?;
      if (search != null && search.query.queryType != QueryType.asn) {
        queryField?.didChange((
          query: search.query.copyWith(queryType: QueryType.extended),
          asn: search.asn,
          mimeType: search.mimeType,
          hasDuplicates: search.hasDuplicates,
        ));
      }
    } else {
      setState(() => _allowOnlyExtendedQuery = false);
    }
  }

  Widget _buildCustomFieldsFormField() {
    if (!context.uiSettings.canViewCustomFields) {
      return const SizedBox.shrink();
    }
    return CustomFieldsFilterFormField(
      name: DocumentFilterForm.fkCustomFields,
      initialValue: (
        include: widget.initialFilter.customFieldsAll ?? const [],
        exclude: widget.initialFilter.customFieldsNone ?? const [],
        hasAny: widget.initialFilter.hasCustomFields,
        customFieldsQuery: widget.initialFilter.customFieldsQuery,
      ),
    ).paddedSymmetrically(horizontal: 16, vertical: 4);
  }

  Widget _buildDocumentTypeFormField() {
    return MultiLabelFormField<DocumentType>(
      name: DocumentFilterForm.fkDocumentType,
      query: context.documentTypeRepository.getAllQuery(),
      idOf: (label) => label.id,
      nameOf: (label) => label.name,
      labelText: S.of(context)!.documentType,
      initialValue: widget.initialFilter.documentType,
      prefixIcon: const Icon(Icons.description_outlined),
      allowExclude: true,
    ).paddedSymmetrically(horizontal: 16, vertical: 4);
  }

  Widget _buildCorrespondentFormField() {
    if (!context.uiSettings.canViewCorrespondents) {
      return SizedBox.shrink();
    }
    return MultiLabelFormField<Correspondent>(
      name: DocumentFilterForm.fkCorrespondent,
      query: context.correspondentRepository.getAllQuery(),
      idOf: (label) => label.id,
      nameOf: (label) => label.name,
      labelText: S.of(context)!.correspondent,
      initialValue: widget.initialFilter.correspondent,
      prefixIcon: const Icon(Icons.person_outline),
      allowExclude: true,
    ).paddedSymmetrically(horizontal: 16, vertical: 4);
  }

  Widget _buildStoragePathFormField() {
    if (!context.uiSettings.canViewStoragePaths) {
      return SizedBox.shrink();
    }
    return MultiLabelFormField<StoragePath>(
      name: DocumentFilterForm.fkStoragePath,
      query: context.storagePathRepository.getAllQuery(),
      idOf: (label) => label.id,
      nameOf: (label) => label.name,
      labelText: S.of(context)!.storagePath,
      initialValue: widget.initialFilter.storagePath,
      prefixIcon: const Icon(Icons.folder_outlined),
      allowExclude: true,
    ).paddedSymmetrically(horizontal: 16, vertical: 4);
  }

  Widget _buildTagsFormField() {
    if (!context.uiSettings.canViewTags) {
      return SizedBox.shrink();
    }
    return TagsFormField(
      name: DocumentFilterForm.fkTags,
      initialValue: widget.initialFilter.tags,
      allowExclude: true,
      allowCreation: false,
    ).paddedSymmetrically(horizontal: 16, vertical: 4);
  }
}
