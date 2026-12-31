import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/core/extensions/flutter_extensions.dart';
import 'package:paperless_mobile/features/login/model/client_certificate.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:paperless_mobile/helpers/message_helpers.dart';
import 'package:path/path.dart' as p;

import 'obscured_input_text_form_field.dart';

class ClientCertificateFormField extends StatefulWidget {
  static const fkClientCertificate = 'clientCertificate';

  final String? initialPassphrase;
  final String? initialFilename;
  final Uint8List? initialBytes;

  final ValueChanged<ClientCertificate?>? onChanged;
  const ClientCertificateFormField({
    super.key,
    this.onChanged,
    this.initialPassphrase,
    this.initialBytes,
    this.initialFilename,
  });

  @override
  State<ClientCertificateFormField> createState() =>
      _ClientCertificateFormFieldState();
}

class _ClientCertificateFormFieldState extends State<ClientCertificateFormField>
    with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FormBuilderField<ClientCertificate?>(
      key: const ValueKey('login-client-cert'),
      name: ClientCertificateFormField.fkClientCertificate,
      onChanged: widget.onChanged,
      initialValue: widget.initialBytes != null
          ? ClientCertificate(
              bytes: widget.initialBytes!,
              filename: widget.initialFilename!,
              passphrase: widget.initialPassphrase,
            )
          : null,
      builder: (field) {
        final theme = Theme.of(context)
            .copyWith(dividerColor: Colors.transparent);
        return Theme(
          data: theme,
          child: ExpansionTile(
            title: Text(S.of(context)!.clientcertificate),
            subtitle: Text(S.of(context)!.configureMutualTLSAuthentication),
            children: [
              InputDecorator(
                decoration: InputDecoration(
                  errorText: field.errorText,
                  border: InputBorder.none,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            ElevatedButton(
                              onPressed: () => _onSelectFile(field),
                              child: Text(S.of(context)!.select),
                            ),
                            _buildSelectedFileText(field).paddedOnly(left: 8),
                          ],
                        ),
                        if (field.value?.filename != null)
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              field.didChange(null);
                            }),
                          ),
                      ],
                    ).padded(8),
                    // ListTile(
                    //   leading: ElevatedButton(
                    //     onPressed: () => _onSelectFile(field),
                    //     child: Text(S.of(context)!.select),
                    //   ),
                    //   title: _buildSelectedFileText(field),
                    //   trailing: AbsorbPointer(
                    //     absorbing: field.value == null,
                    //     child: _selectedFile != null
                    //         ? IconButton(
                    //             icon: const Icon(Icons.close),
                    //             onPressed: () => setState(() {
                    //               _selectedFile = null;
                    //               field.didChange(null);
                    //             }),
                    //           )
                    //         : null,
                    //   ),
                    // ),
                    if (field.value?.filename != null) ...[
                      ObscuredInputTextFormField(
                        key: const ValueKey('login-client-cert-passphrase'),
                        initialValue: field.value?.passphrase,
                        onChanged: (value) => field.didChange(
                          field.value?.copyWith(passphrase: value),
                        ),
                        label: S.of(context)!.passphrase,
                      ).padded(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _onSelectFile(FormFieldState<ClientCertificate?> field) async {
    final file = await FilePicker.pickFile();
    if (file == null) {
      return;
    }
    if (p.extension(file.name) != '.pfx') {
      if (!mounted) return;
      showSnackBar(context, S.of(context)!.invalidCertificateFormat);
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final changedValue = ClientCertificate(bytes: bytes, filename: file.name);
    field.didChange(changedValue);
  }

  Widget _buildSelectedFileText(FormFieldState<ClientCertificate?> field) {
    if (field.value == null) {
      return Text(
        S.of(context)!.selectFile,
        style: Theme.of(context).textTheme.labelMedium
            ?.apply(color: Theme.of(context).hintColor),
      );
    } else {
      return Text(
        p.basename(field.value!.filename),
        style: const TextStyle(overflow: TextOverflow.ellipsis),
      );
    }
  }

  @override
  bool get wantKeepAlive => true;
}
