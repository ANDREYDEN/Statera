import 'package:flutter/material.dart';
import 'package:statera/ui/contacts/add_contact_button.dart';
import 'package:statera/ui/styling/spacing.dart';

class EmptyContactsList extends StatelessWidget {
  const EmptyContactsList({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AddContactButton(),
        SizedBox(width: Spacing.m_10),
        SizedBox(
          width: 250,
          child: Text(
            'Add contacts to resolve balances across shared groups',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge!.copyWith(color: Colors.grey[400]),
          ),
        ),
      ],
    );
  }
}
