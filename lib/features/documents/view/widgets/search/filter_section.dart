import 'package:material_ui/material_ui.dart';

/// Groups related filter fields below a common header.
class FilterSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;
  final bool showDivider;

  const FilterSection({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDivider)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Divider(height: 1),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 20, color: colorScheme.primary),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: colorScheme.primary),
              ),
            ],
          ),
        ),
        ...children,
      ],
    );
  }
}
