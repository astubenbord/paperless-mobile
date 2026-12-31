import 'package:material_ui/material_ui.dart';
import 'package:paperless_mobile/features/documents/view/widgets/date_and_document_type_widget.dart';
import 'package:paperless_mobile/features/documents/view/widgets/document_preview.dart';
import 'package:paperless_mobile/features/documents/view/widgets/items/document_item.dart';
import 'package:paperless_mobile/features/labels/correspondent/view/widgets/correspondent_widget.dart';
import 'package:paperless_mobile/features/labels/tags/view/widgets/tags_widget.dart';

class DocumentListItem extends DocumentItem {
  static const _a4AspectRatio = 1 / 1.4142;

  final Color? backgroundColor;
  const DocumentListItem({
    super.key,
    this.backgroundColor,
    required super.document,
    required super.isSelected,
    required super.isSelectionActive,
    required super.isLabelClickable,
    super.onCorrespondentSelected,
    super.onDocumentTypeSelected,
    super.onSelected,
    super.onStoragePathSelected,
    super.onTagSelected,
    super.onTap,
    super.isEnabled,
    super.heroTagPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.38,
      child: IgnorePointer(
        ignoring: !isEnabled,
        child: ListTile(
          tileColor: backgroundColor,
          dense: true,
          selected: isSelected,
          onTap: () => _onTap(),
          selectedTileColor: Theme.of(context).colorScheme.inversePrimary,
          onLongPress: onSelected != null ? () => onSelected!(document) : null,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Row(
                children: [
                  Flexible(
                    child: AbsorbPointer(
                      absorbing: isSelectionActive,
                      child: CorrespondentWidget(
                        id: document.correspondent,
                        isClickable: isLabelClickable,
                        onSelected: onCorrespondentSelected,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                document.title?.isNotEmpty ?? false ? document.title! : '-',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              AbsorbPointer(
                absorbing: isSelectionActive,
                child: TagsWidget(
                  tagIds: document.tags,
                  isClickable: isLabelClickable,
                  onTagSelected: (id) => onTagSelected?.call(id),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: DateAndDocumentTypeLabelWidget(
              document: document,
              onDocumentTypeSelected: onDocumentTypeSelected,
            ),
          ),
          isThreeLine: document.tags?.isNotEmpty ?? false,
          leading: AspectRatio(
            aspectRatio: _a4AspectRatio,
            child: GestureDetector(
              child: DocumentPreview(
                documentId: document.id,
                title: document.title,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                heroTagPrefix: heroTagPrefix,
              ),
            ),
          ),
          contentPadding: const EdgeInsets.all(8.0),
        ),
      ),
    );
  }

  void _onTap() {
    if (isSelectionActive || isSelected) {
      onSelected?.call(document);
    } else {
      onTap?.call(document);
    }
  }
}
