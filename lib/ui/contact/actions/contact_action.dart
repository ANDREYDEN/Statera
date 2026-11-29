import 'package:statera/data/models/models.dart';
import 'package:statera/ui/widgets/entity_action.dart';

abstract class ContactAction extends EntityAction {
  final CustomUser contact;

  ContactAction(this.contact);
}
