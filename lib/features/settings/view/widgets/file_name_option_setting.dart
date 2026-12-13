import 'package:flutter/material.dart';
import 'package:paperless_mobile/core/extensions/context_extensions.dart';
import 'package:paperless_mobile/core/store/bloc/global_settings_builder.dart';
import 'package:paperless_mobile/core/store/slices/global_settings.dart';
import 'package:paperless_mobile/features/settings/model/file_name_option.dart';
import 'package:paperless_mobile/features/settings/view/widgets/radio_settings_dialog.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

class FileNameOptionSetting extends StatelessWidget {
  const FileNameOptionSetting({super.key});

  @override
  Widget build(BuildContext context) {
    final localStore = context.localStore;
    return GlobalSettingsBuilder(
      builder: (context, settings) => ListTile(
        title: Text(S.of(context)!.fileNameOption),
        subtitle: Text(_label(context, settings.fileNameOption)),
        onTap: () async {
          final selectedValue = await showDialog<FileNameOption>(
            useRootNavigator: false,
            context: context,
            builder: (context) {
              return RadioSettingsDialog<FileNameOption>(
                titleText: S.of(context)!.fileNameOption,
                options: [
                  for (final option in FileNameOption.values)
                    RadioOption(value: option, label: _label(context, option)),
                ],
                initialValue: settings.fileNameOption,
              );
            },
          );
          if (selectedValue != null) {
            localStore.updateGlobalSettings(
              (state) => state.copyWith(fileNameOption: selectedValue),
            );
          }
        },
      ),
    );
  }

  String _label(BuildContext context, FileNameOption option) {
    return switch (option) {
      FileNameOption.paperlessDefault =>
        S.of(context)!.fileNameOptionPaperlessDefault,
      FileNameOption.originalFileName =>
        S.of(context)!.fileNameOptionOriginalFileName,
      FileNameOption.title => S.of(context)!.fileNameOptionTitle,
    };
  }
}
