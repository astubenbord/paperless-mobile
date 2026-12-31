import 'package:material_ui/material_ui.dart';
import 'package:paperless_mobile/api/paperless_api.dart';

class LabelText<T extends Label> extends StatelessWidget {
  final T? label;
  final String placeholder;
  final TextStyle? style;
  const LabelText({
    super.key,
    this.style,
    this.placeholder = "-",
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      label?.name ?? placeholder,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
