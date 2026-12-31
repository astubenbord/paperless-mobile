import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/core/extensions/flutter_extensions.dart';
import 'package:paperless_mobile/features/documents/view/widgets/date_and_document_type_widget.dart';
import 'package:paperless_mobile/features/documents/view/widgets/document_preview.dart';
import 'package:paperless_mobile/features/documents/view/widgets/items/document_item.dart';
import 'package:paperless_mobile/features/labels/correspondent/view/widgets/correspondent_widget.dart';
import 'package:paperless_mobile/features/labels/tags/view/widgets/tags_widget.dart';

class DocumentDetailedItem extends DocumentItem {
  final String? highlights;
  const DocumentDetailedItem({
    super.key,
    this.highlights,
    required super.document,
    required super.isSelected,
    required super.isSelectionActive,
    required super.isLabelClickable,
    super.heroTagPrefix,
    super.onCorrespondentSelected,
    super.onDocumentTypeSelected,
    super.onSelected,
    super.onStoragePathSelected,
    super.onTagSelected,
    super.onTap,
    super.isEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final insets = MediaQuery.of(context).viewInsets;
    final padding = MediaQuery.of(context).viewPadding;
    final availableHeight =
        size.height -
        insets.top -
        insets.bottom -
        padding.top -
        padding.bottom -
        kBottomNavigationBarHeight -
        kToolbarHeight;
    final maxHeight = highlights != null
        ? min(600.0, availableHeight)
        : min(500.0, availableHeight);
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.38,
      child: IgnorePointer(
        ignoring: !isEnabled,
        child: Card(
          color: isSelected
              ? Theme.of(context).colorScheme.inversePrimary
              : null,
          child: InkWell(
            enableFeedback: true,
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              if (isSelectionActive) {
                onSelected?.call(document);
              } else {
                onTap?.call(document);
              }
            },
            onLongPress: () {
              onSelected?.call(document);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints.tightFor(
                    width: double.infinity,
                    height: maxHeight / 2,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DocumentPreview(
                        documentId: document.id,
                        title: document.title,
                      ),
                      if (context.uiSettings$.canViewTags)
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: TagsWidget(
                            onTagSelected: onTagSelected,
                            tagIds: document.tags,
                          ).padded(),
                        ),
                    ],
                  ),
                ),
                if (context.uiSettings$.canViewCorrespondents)
                  CorrespondentWidget(
                    id: document.correspondent,
                    onSelected: onCorrespondentSelected,
                    textStyle: Theme.of(context).textTheme.titleSmall?.apply(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ).paddedLTRB(8, 8, 8, 0),
                Text(
                  document.title ?? '-',
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ).paddedLTRB(8, 8, 8, 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DateAndDocumentTypeLabelWidget(
                        document: document,
                        onDocumentTypeSelected: onDocumentTypeSelected,
                      ),
                    ),
                    if (document.archiveSerialNumber != null)
                      Text(
                        '#${document.archiveSerialNumber}',
                        style: Theme.of(context).textTheme.bodySmall?.apply(
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                  ],
                ).paddedLTRB(8, 4, 8, 8),
                if (highlights != null)
                  Html(
                    data: '<p>${highlights!}</p>',
                    style: {
                      "span": Style(
                        backgroundColor: Colors.yellow,
                        color: Colors.black,
                      ),
                      "p": Style(
                        maxLines: 3,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    },
                  ).padded(),
              ],
            ),
          ),
        ),
      ),
    ).padded();
  }
}
