import 'package:material_ui/material_ui.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

class DocumentFilterButton extends StatelessWidget {
  const DocumentFilterButton({
    super.key,
    required this.showExtended,
    required this.filterCount,
    required this.canReset,
    required this.onOpen,
    required this.onReset,
  });

  final bool showExtended;
  final int filterCount;
  final bool canReset;
  final VoidCallback onOpen;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filterButton = FloatingActionButton.extended(
      extendedPadding: showExtended
          ? null
          : const EdgeInsets.symmetric(horizontal: 16),
      heroTag: 'fab_documents_page_filter',
      tooltip: S.of(context)!.filterDocuments,
      shape: canReset
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(left: Radius.circular(16)),
            )
          : null,
      elevation: canReset ? 0 : null,
      focusElevation: canReset ? 0 : null,
      hoverElevation: canReset ? 0 : null,
      highlightElevation: canReset ? 0 : null,
      onPressed: onOpen,
      label: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            axis: Axis.horizontal,
            child: child,
          ),
        ),
        child: showExtended
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.filter_alt_outlined),
                  const SizedBox(width: 8),
                  Text(S.of(context)!.filterDocuments),
                ],
              )
            : const Icon(Icons.filter_alt_outlined),
      ),
    );

    if (!canReset) return filterButton;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color:
              theme.floatingActionButtonTheme.backgroundColor ??
              theme.colorScheme.primaryContainer,
          elevation: 6,
          borderRadius: BorderRadius.circular(16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              filterButton,
              Container(
                width: 1,
                height: 24,
                color:
                    (theme.floatingActionButtonTheme.foregroundColor ??
                            theme.colorScheme.onPrimaryContainer)
                        .withValues(alpha: 0.3),
              ),
              FloatingActionButton(
                heroTag: 'fab_documents_page_reset_filter',
                tooltip: S.of(context)!.resetFilter,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular(16),
                  ),
                ),
                elevation: 0,
                focusElevation: 0,
                hoverElevation: 0,
                highlightElevation: 0,
                onPressed: onReset,
                child: const Icon(Icons.replay),
              ),
            ],
          ),
        ),
        if (filterCount > 0)
          Positioned(
            top: -6,
            right: -6,
            child: IgnorePointer(
              child: Badge(
                backgroundColor: Theme.of(context).colorScheme.tertiary,
                label: Semantics(
                  label: S.of(context)!.nFiltersSet(filterCount),
                  child: ExcludeSemantics(
                    child: Text('$filterCount', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
