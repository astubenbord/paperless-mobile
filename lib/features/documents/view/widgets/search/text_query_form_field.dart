import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:paperless_mobile/api/models/query_parameters/asn_query_parameter.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

typedef SearchFilters = ({
  TextQuery query,
  AsnQueryParameter? asn,
  String? mimeType,
  bool? hasDuplicates,
});

enum _SearchMode { title, text, asn, fileType, duplicates, extended }

enum _AsnMode { any, equals, greaterThan, lessThan, empty, notEmpty }

enum _DuplicatesMode { any, yes, no }

class TextQueryFormField extends StatefulWidget {
  final String name;
  final SearchFilters initialValue;
  final bool onlyExtendedQueryAllowed;

  const TextQueryFormField({
    super.key,
    required this.name,
    required this.initialValue,
    required this.onlyExtendedQueryAllowed,
  });

  @override
  State<TextQueryFormField> createState() => _TextQueryFormFieldState();
}

class _TextQueryFormFieldState extends State<TextQueryFormField> {
  late _SearchMode _mode = _initialMode();
  late _AsnMode _asnMode = switch (widget.initialValue.asn) {
    GreaterThanAsnQueryParameter() => _AsnMode.greaterThan,
    LessThanAsnQueryParameter() => _AsnMode.lessThan,
    EmptyAsnQueryParameter() => _AsnMode.empty,
    NotEmptyAsnQueryParameter() => _AsnMode.notEmpty,
    _ => _AsnMode.equals,
  };
  late final _controller = TextEditingController(
    text: _textFor(widget.initialValue, _mode),
  );
  final _focusNode = FocusNode();
  final _asnMenuKey = GlobalKey<PopupMenuButtonState<_AsnMode>>();
  final _duplicatesMenuKey = GlobalKey<PopupMenuButtonState<_DuplicatesMode>>();
  bool _asnEdited = false;
  late String _asnText = _textFor(widget.initialValue, _SearchMode.asn);

  _SearchMode _initialMode() {
    final value = widget.initialValue;
    if (value.query.queryText?.isNotEmpty ?? false) {
      return switch (value.query.queryType) {
        QueryType.title || QueryType.titleSearch => _SearchMode.title,
        QueryType.titleAndContent || QueryType.simpleText => _SearchMode.text,
        QueryType.extended => _SearchMode.extended,
        QueryType.asn => _SearchMode.asn,
      };
    }
    if (value.asn != null) return _SearchMode.asn;
    if (value.mimeType != null) return _SearchMode.fileType;
    if (value.hasDuplicates != null) return _SearchMode.duplicates;
    return widget.onlyExtendedQueryAllowed
        ? _SearchMode.extended
        : _SearchMode.text;
  }

  String _textFor(SearchFilters value, _SearchMode mode) => switch (mode) {
    _SearchMode.title || _SearchMode.text || _SearchMode.extended =>
      value.query.queryType == QueryType.asn ? '' : value.query.queryText ?? '',
    _SearchMode.asn => switch (value.asn) {
      EqualsAsnQueryParameter(:final value) ||
      GreaterThanAsnQueryParameter(:final value) ||
      LessThanAsnQueryParameter(:final value) => '$value',
      _ =>
        value.query.queryType == QueryType.asn
            ? value.query.queryText ?? ''
            : '',
    },
    _SearchMode.fileType => value.mimeType ?? '',
    _SearchMode.duplicates => '',
  };

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _asnNeedsValue =>
      _asnMode == _AsnMode.equals ||
      _asnMode == _AsnMode.greaterThan ||
      _asnMode == _AsnMode.lessThan;

  @override
  void didUpdateWidget(covariant TextQueryFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onlyExtendedQueryAllowed &&
        (_mode == _SearchMode.title || _mode == _SearchMode.text)) {
      _mode = _SearchMode.extended;
    }
  }

  SearchFilters _update(SearchFilters value, String text) {
    final trimmed = text.trim();
    return switch (_mode) {
      _SearchMode.title => (
        query: value.query.queryType == QueryType.titleSearch
            ? TextQuery.titleSearch(text)
            : TextQuery.title(text),
        asn: value.asn,
        mimeType: value.mimeType,
        hasDuplicates: value.hasDuplicates,
      ),
      _SearchMode.text => (
        query: value.query.queryType == QueryType.simpleText
            ? TextQuery.simpleText(text)
            : TextQuery.titleAndContent(text),
        asn: value.asn,
        mimeType: value.mimeType,
        hasDuplicates: value.hasDuplicates,
      ),
      _SearchMode.extended => (
        query: TextQuery.extended(text),
        asn: value.asn,
        mimeType: value.mimeType,
        hasDuplicates: value.hasDuplicates,
      ),
      _SearchMode.asn => (
        query: value.query.queryType == QueryType.asn
            ? const TextQuery()
            : value.query,
        asn: switch (_asnMode) {
          _AsnMode.any => null,
          _AsnMode.empty => AsnQueryParameter.empty(),
          _AsnMode.notEmpty => AsnQueryParameter.notEmpty(),
          _AsnMode.equals when int.tryParse(trimmed) != null =>
            AsnQueryParameter.equals(value: int.parse(trimmed)),
          _AsnMode.greaterThan when int.tryParse(trimmed) != null =>
            AsnQueryParameter.greaterThan(value: int.parse(trimmed)),
          _AsnMode.lessThan when int.tryParse(trimmed) != null =>
            AsnQueryParameter.lessThan(value: int.parse(trimmed)),
          _ => null,
        },
        mimeType: value.mimeType,
        hasDuplicates: value.hasDuplicates,
      ),
      _SearchMode.fileType => (
        query: value.query,
        asn: value.asn,
        mimeType: trimmed.isEmpty ? null : trimmed,
        hasDuplicates: value.hasDuplicates,
      ),
      _SearchMode.duplicates => value,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context)!;
    return FormBuilderField<SearchFilters>(
      name: widget.name,
      initialValue: widget.initialValue,
      validator: (_) {
        if (_asnEdited && _asnNeedsValue) {
          if (_asnText.isEmpty) {
            return l10n.thisFieldIsRequired;
          }
          if (int.tryParse(_asnText) == null) {
            return l10n.filterInvalidNumber;
          }
        }
        return null;
      },
      builder: (field) {
        final value = field.value!;
        return Autocomplete<String>(
          textEditingController: _controller,
          focusNode: _focusNode,
          optionsBuilder: (input) async {
            if ((_mode != _SearchMode.title &&
                    _mode != _SearchMode.text &&
                    _mode != _SearchMode.extended) ||
                input.text.length < 3) {
              return const <String>[];
            }
            return context.read<PaperlessSearchApi>().autocomplete(input.text);
          },
          onSelected: (text) => field.didChange(_update(value, text)),
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
              TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: null,
                readOnly:
                    _mode == _SearchMode.duplicates ||
                    (_mode == _SearchMode.asn && !_asnNeedsValue),
                keyboardType: _mode == _SearchMode.asn
                    ? TextInputType.number
                    : TextInputType.multiline,
                inputFormatters: _mode == _SearchMode.asn
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : [],
                onTap: () {
                  if (_mode == _SearchMode.duplicates) {
                    _duplicatesMenuKey.currentState?.showButtonMenu();
                  } else if (_mode == _SearchMode.asn && !_asnNeedsValue) {
                    _asnMenuKey.currentState?.showButtonMenu();
                  }
                },
                decoration: InputDecoration(
                  prefixIcon: switch (_mode) {
                    _SearchMode.asn => PopupMenuButton<_AsnMode>(
                      key: _asnMenuKey,
                      tooltip: _asnLabel(l10n, _asnMode),
                      itemBuilder: (context) => [
                        for (final mode in _AsnMode.values)
                          PopupMenuItem(
                            value: mode,
                            child: Row(
                              children: [
                                _asnIcon(mode),
                                const SizedBox(width: 12),
                                Text(_asnLabel(l10n, mode)),
                              ],
                            ),
                          ),
                      ],
                      onSelected: (mode) {
                        setState(() {
                          _asnMode = mode;
                          _controller.text = _asnNeedsValue ? _asnText : '';
                        });
                        _asnEdited = true;
                        field.didChange(_update(value, _controller.text));
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 12),
                          _asnIcon(_asnMode),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_drop_down, size: 28),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    _SearchMode.duplicates => PopupMenuButton<_DuplicatesMode>(
                      key: _duplicatesMenuKey,
                      tooltip: l10n.filterHasDuplicates,
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: _DuplicatesMode.any,
                          child: Text(l10n.any),
                        ),
                        PopupMenuItem(
                          value: _DuplicatesMode.yes,
                          child: Text(l10n.filterYes),
                        ),
                        PopupMenuItem(
                          value: _DuplicatesMode.no,
                          child: Text(l10n.filterNo),
                        ),
                      ],
                      onSelected: (selected) => field.didChange((
                        query: value.query,
                        asn: value.asn,
                        mimeType: value.mimeType,
                        hasDuplicates: switch (selected) {
                          _DuplicatesMode.any => null,
                          _DuplicatesMode.yes => true,
                          _DuplicatesMode.no => false,
                        },
                      )),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 12),
                          Text(switch (value.hasDuplicates) {
                            null => l10n.any,
                            true => l10n.filterYes,
                            false => l10n.filterNo,
                          }),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_drop_down, size: 28),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    _ => const Icon(Icons.search_outlined),
                  },
                  labelText: _label(context, _mode),
                  floatingLabelBehavior:
                      _mode == _SearchMode.asn ||
                          _mode == _SearchMode.duplicates
                      ? FloatingLabelBehavior.always
                      : null,
                  errorText: field.errorText,
                  suffixIcon: PopupMenuButton<_SearchMode>(
                    tooltip: l10n.search,
                    itemBuilder: (context) => [
                      for (final mode in _SearchMode.values)
                        PopupMenuItem(
                          value: mode,
                          enabled:
                              !widget.onlyExtendedQueryAllowed ||
                              (mode != _SearchMode.title &&
                                  mode != _SearchMode.text),
                          child: Row(
                            children: [
                              Expanded(child: Text(_label(context, mode))),
                              if (_isActive(value, mode))
                                const Icon(Icons.check, size: 18),
                            ],
                          ),
                        ),
                    ],
                    onSelected: (mode) {
                      final wasText =
                          _mode == _SearchMode.title ||
                          _mode == _SearchMode.text ||
                          _mode == _SearchMode.extended;
                      setState(() {
                        _mode = mode;
                        _controller.text = _textFor(value, mode);
                        if (mode == _SearchMode.asn) {
                          _asnText = _controller.text;
                        }
                      });
                      if (wasText &&
                          (mode == _SearchMode.title ||
                              mode == _SearchMode.text ||
                              mode == _SearchMode.extended)) {
                        field.didChange(_update(value, _controller.text));
                      }
                    },
                  ),
                ),
                onChanged: (text) {
                  if (_mode == _SearchMode.asn) {
                    _asnEdited = true;
                    _asnText = text;
                  }
                  field.didChange(_update(value, text));
                },
              ),
        );
      },
    );
  }

  String _label(BuildContext context, _SearchMode mode) {
    final l10n = S.of(context)!;
    return switch (mode) {
      _SearchMode.title => l10n.title,
      _SearchMode.text => l10n.titleAndContent,
      _SearchMode.asn => l10n.asn,
      _SearchMode.fileType => l10n.filterFileType,
      _SearchMode.duplicates => l10n.filterHasDuplicates,
      _SearchMode.extended => l10n.extended,
    };
  }

  bool _isActive(SearchFilters value, _SearchMode mode) => switch (mode) {
    _SearchMode.title =>
      (value.query.queryText?.isNotEmpty ?? false) &&
          (value.query.queryType == QueryType.title ||
              value.query.queryType == QueryType.titleSearch),
    _SearchMode.text =>
      (value.query.queryText?.isNotEmpty ?? false) &&
          (value.query.queryType == QueryType.titleAndContent ||
              value.query.queryType == QueryType.simpleText),
    _SearchMode.extended =>
      (value.query.queryText?.isNotEmpty ?? false) &&
          value.query.queryType == QueryType.extended,
    _SearchMode.asn =>
      value.asn != null ||
          ((value.query.queryText?.isNotEmpty ?? false) &&
              value.query.queryType == QueryType.asn),
    _SearchMode.fileType => value.mimeType != null,
    _SearchMode.duplicates => value.hasDuplicates != null,
  };

  String _asnLabel(S l10n, _AsnMode mode) => switch (mode) {
    _AsnMode.any => l10n.any,
    _AsnMode.equals => l10n.filterEquals,
    _AsnMode.greaterThan => l10n.filterGreaterThan,
    _AsnMode.lessThan => l10n.filterLessThan,
    _AsnMode.empty => l10n.filterIsEmpty,
    _AsnMode.notEmpty => l10n.filterIsNotEmpty,
  };

  Widget _asnIcon(_AsnMode mode) => SizedBox(
    width: 24,
    child: Center(
      child: switch (mode) {
        _AsnMode.equals => const Icon(Icons.drag_handle),
        _AsnMode.greaterThan => const Text('>', style: TextStyle(fontSize: 24)),
        _AsnMode.lessThan => const Text('<', style: TextStyle(fontSize: 24)),
        _AsnMode.any => const Icon(Icons.all_inclusive),
        _AsnMode.empty => const Icon(Icons.block),
        _AsnMode.notEmpty => const Icon(Icons.check_circle_outline),
      },
    ),
  );
}
