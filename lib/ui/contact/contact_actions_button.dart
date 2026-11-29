import 'package:flutter/material.dart';
import 'package:statera/ui/authentication/user_builder.dart';
import 'package:statera/ui/contact/actions/delete_contact_action.dart';
import 'package:statera/ui/widgets/buttons/actions_button.dart';

class ContactActionsButton extends StatelessWidget {
  const ContactActionsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return UserBuilder(
      loadingWidget: const SizedBox.shrink(),
      errorBuilder: (context, error) => const SizedBox.shrink(),
      builder: (context, contact) {
        return ActionsButton(
          tooltip: 'Contact actions',
          actions: [DeleteContactAction(contact)],
        );
      },
    );
  }
}
