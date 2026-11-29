import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:statera/business_logic/auth/auth_bloc.dart';
import 'package:statera/data/services/services.dart';
import 'package:statera/ui/contact/actions/contact_action.dart';
import 'package:statera/ui/widgets/dialogs/ok_cancel_dialog.dart';

class DeleteContactAction extends ContactAction {
  DeleteContactAction(super.contact);

  @override
  IconData get icon => Icons.delete_outline;

  @override
  String get name => 'Remove contact';

  @override
  Color? getIconColor(BuildContext context) {
    return Theme.of(context).colorScheme.error;
  }

  @override
  @protected
  FutureOr<void> handle(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => OKCancelDialog(
        title: 'Remove contact',
        text:
            'Are you sure you want to remove ${contact.name} from your contacts?',
        okText: 'Remove',
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;

    final contactRepository = context.read<ContactRepository>();
    final uid = context.read<AuthBloc>().uid;
    await contactRepository.removeContact(uid, contact.uid);

    if (!context.mounted) return;
    Navigator.pop(context);
  }
}
