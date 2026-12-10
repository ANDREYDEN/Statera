import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:statera/business_logic/layout/layout_state.dart';
import 'package:statera/data/models/models.dart';
import 'package:statera/data/value_objects/currency_info.dart';
import 'package:statera/ui/widgets/buttons/cancel_button.dart';
import 'package:statera/ui/widgets/buttons/protected_button.dart';
import 'package:statera/ui/widgets/collapsible_header.dart';
import 'package:statera/ui/widgets/dialogs/crud_dialog/narrow_screen_actions.dart';
import 'package:statera/ui/widgets/dialogs/dialog_width.dart';
import 'package:statera/ui/widgets/info_message.dart';
import 'package:statera/ui/widgets/inputs/assignee_decisions_picker.dart';
import 'package:statera/ui/widgets/inputs/currency_picker.dart';

part 'field_data.dart';

class CRUDDialog extends StatefulWidget {
  final String title;
  final FutureOr Function(Map<String, dynamic>) onSubmit;
  late final List<ButtonSegment<String>> segments;
  late final Map<String, List<FieldData>> fieldsMap;
  final bool closeAfterSubmit;
  final bool allowAddAnother;
  late final bool segmentSelectionEnabled;
  final String? initialSelection;
  final bool hasAutoFocus;
  final String? Function(Map<String, dynamic>)? buildWarning;
  final void Function(FieldData changedField, List<FieldData> fields)?
  onFieldsChanged;

  CRUDDialog({
    Key? key,
    required this.title,
    required List<FieldData> fields,
    required this.onSubmit,
    this.closeAfterSubmit = true,
    this.allowAddAnother = false,
    this.initialSelection,
    this.hasAutoFocus = true,
    this.buildWarning,
    this.onFieldsChanged,
  }) : super(key: key) {
    this.fieldsMap = {'default': fields};
    this.segments = [];
    this.segmentSelectionEnabled = true;
  }

  CRUDDialog.segmented({
    Key? key,
    required this.title,
    required this.segments,
    required this.fieldsMap,
    required this.onSubmit,
    this.closeAfterSubmit = true,
    this.allowAddAnother = false,
    this.segmentSelectionEnabled = true,
    this.initialSelection,
    this.hasAutoFocus = true,
    this.buildWarning,
    this.onFieldsChanged,
  }) : super(key: key);

  @override
  _CRUDDialogState createState() => _CRUDDialogState();
}

class _CRUDDialogState extends State<CRUDDialog> {
  bool _dirty = false;
  bool _addAnother = true;
  bool _showAdvancedFields = false;

  late String _selectedValue;

  List<FieldData> get _fields => widget.fieldsMap[_selectedValue]!;

  @override
  void initState() {
    _selectedValue =
        widget.initialSelection ??
        widget.segments.firstOrNull?.value ??
        'default';

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final warning = widget.buildWarning?.call(
      _fields.fold<Map<String, dynamic>>(
        {},
        (acc, cur) => {...acc, cur.id: cur.data},
      ),
    );

    return AlertDialog(
      title: Text(widget.title),
      content: DialogWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.segments.isNotEmpty)
              SegmentedButton(
                segments: widget.segments,
                selected: {_selectedValue},
                onSelectionChanged: widget.segmentSelectionEnabled
                    ? _handleSegmentSelection
                    : null,
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ..._getFields((f) => !f.isAdvanced),
                  if (_advancedFieldsPresent)
                    CollapsibleHeader(
                      title: 'Advanced',
                      onTap: () {
                        setState(() {
                          _showAdvancedFields = !_showAdvancedFields;
                        });
                      },
                      isCollapsed: !_showAdvancedFields,
                    ),
                  if (_showAdvancedFields) ..._getFields((f) => f.isAdvanced),
                ],
              ),
            ),
            if (warning != null) InfoMessage(message: warning),
          ],
        ),
      ),
      actions: getActions(context),
    );
  }

  List<Widget> getActions(BuildContext context) {
    final isWide = context.read<LayoutState>().isWide;

    if (isWide) {
      return [
        CancelButton(),
        ProtectedButton(
          onPressed: () => submit(closeAfterSubmit: widget.closeAfterSubmit),
          child: Text('Save'),
        ),
        if (widget.allowAddAnother)
          ProtectedButton(onPressed: submit, child: Text('Save & add another')),
      ];
    }

    return [
      NarrowScreenActions(
        allowAddAnother: widget.allowAddAnother,
        onAddAnother: () => setState(() {
          _addAnother = !_addAnother;
        }),
        onSave: () => submit(
          closeAfterSubmit:
              (!widget.allowAddAnother || !_addAnother) &&
              widget.closeAfterSubmit,
        ),
        addAnother: _addAnother,
      ),
    ];
  }

  bool get _advancedFieldsPresent => _fields.any((f) => f.isAdvanced);

  void _handleFieldChange(FieldData field, dynamic newValue) {
    setState(() {
      this._dirty = true;
      field.changeData(newValue);
      widget.onFieldsChanged?.call(field, _fields);
    });
  }

  void _handleSegmentSelection(Set<String> values) {
    setState(() {
      _selectedValue = values.single;
    });
    _focusOnFirstField();
  }

  Iterable<Widget> _getFields(bool Function(FieldData) criteria) sync* {
    final selectedFields = _fields.where(criteria).toList();
    final fieldValueMap = _fields.fold<Map<String, dynamic>>(
      {},
      (acc, cur) => {...acc, cur.id: cur.data},
    );

    for (var i = 0; i < selectedFields.length; i++) {
      var field = selectedFields[i];
      if (field.isVisible != null && !field.isVisible!(fieldValueMap)) continue;

      var isLastField = i == selectedFields.length - 1;
      var isFirstField = i == 0;
      final isDisabled = field.isDisabled?.call(fieldValueMap) ?? false;
      if (field.initialData is String || field.initialData is num) {
        yield Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: TextFormField(
            controller: field.controller,
            autofocus: widget.hasAutoFocus && isFirstField,
            focusNode: field.focusNode,
            enabled: !isDisabled,
            keyboardType: field.initialData is String
                ? TextInputType.text
                : field.initialData is double
                ? TextInputType.numberWithOptions(decimal: true)
                : TextInputType.number,
            inputFormatters: field.formatters,
            decoration: InputDecoration(
              labelText: field.label,
              errorText: this._dirty && field.getError().isNotEmpty
                  ? field.getError()
                  : null,
              suffixIcon: Icon(field.suffixIcon, size: 20),
            ),
            onChanged: (text) => _handleFieldChange(field, text),
            onFieldSubmitted: (_) {
              if (isLastField) {
                submit(closeAfterSubmit: widget.closeAfterSubmit);
              } else {
                selectedFields[i + 1].focusNode.requestFocus();
              }
            },
          ),
        );
      } else if (field.initialData is bool) {
        yield Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: SwitchListTile(
            contentPadding: EdgeInsets.all(0),
            title: Text(field.label),
            value: field.data,
            autofocus: widget.hasAutoFocus && isFirstField,
            focusNode: field.focusNode,
            onChanged: isDisabled
                ? null
                : (newValue) => _handleFieldChange(field, newValue),
          ),
        );
      } else if (field.initialData is CurrencyInfo) {
        yield Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: CurrencyPicker(
            contentPadding: EdgeInsets.zero,
            label: field.label,
            selected: field.data,
            onChanged: isDisabled
                ? (_) {}
                : (newValue) {
                    if (newValue == null) return;
                    _handleFieldChange(field, newValue);
                  },
          ),
        );
      } else if (field.initialData is List<AssigneeDecision>) {
        yield Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(field.label, style: Theme.of(context).textTheme.bodySmall),
              AssigneeDecisionsPicker(
                value: field.data,
                partition: fieldValueMap['item_partition'] as int? ?? 1,
                onChange: (newValue) => _handleFieldChange(field, newValue),
              ),
            ],
          ),
        );
      }
    }
  }

  Future submit({bool closeAfterSubmit = false}) async {
    final hasErrors = _fields.any((field) => field.getError().isNotEmpty);
    if (hasErrors) {
      setState(() {
        this._dirty = true;
      });
      return;
    }

    final resultMap = Map.fromEntries(
      _fields.map((field) => MapEntry(field.id, field.data)),
    );
    final result = await widget.onSubmit(resultMap);

    if (closeAfterSubmit) {
      Navigator.of(context).pop(result);
    } else {
      _focusOnFirstField();
    }

    _fields.forEach((field) {
      field.reset();
    });
  }

  void _focusOnFirstField() {
    _fields.first.focusNode.requestFocus();
  }
}
