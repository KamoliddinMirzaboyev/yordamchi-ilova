import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nlu/nlu.dart' as nlu;

import '../../l10n/app_localizations.dart';
import 'aliases_controller.dart';
import 'aliases_page.dart' show ContactsPermissionCard;

/// Type a nickname, pick the contact it points to, save.
class AddAliasPage extends ConsumerStatefulWidget {
  const AddAliasPage({super.key});

  @override
  ConsumerState<AddAliasPage> createState() => _AddAliasPageState();
}

class _AddAliasPageState extends ConsumerState<AddAliasPage> {
  final _alias = TextEditingController();
  final _search = TextEditingController();
  String? _contactId;

  @override
  void initState() {
    super.initState();
    _alias.addListener(_rebuild);
    _search.addListener(_rebuild);
    // The user chose to add a nickname, so asking for contacts now is expected.
    Future<void>(
      () => ref.read(contactsProvider.notifier).load(askPermission: true),
    );
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _alias.dispose();
    _search.dispose();
    super.dispose();
  }

  bool get _canSave =>
      nlu.normalize(_alias.text).isNotEmpty && _contactId != null;

  Future<void> _save() async {
    final saved = await ref
        .read(aliasesProvider.notifier)
        .add(_alias.text, _contactId!);
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contacts = ref.watch(contactsProvider);
    final controller = ref.read(contactsProvider.notifier);
    final query = nlu.fold(nlu.normalize(_search.text));
    final shown = [
      for (final c in contacts.contacts)
        if (query.isEmpty ||
            nlu.fold(nlu.normalize(c.displayName)).contains(query))
          c,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aliasAdd)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _alias,
                autofocus: true,
                textCapitalization: TextCapitalization.none,
                decoration: InputDecoration(
                  labelText: l10n.aliasFieldLabel,
                  hintText: l10n.aliasFieldHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (contacts.permission != null && !contacts.granted)
                ContactsPermissionCard(
                  state: contacts.permission!,
                  onGrant: () => controller.load(askPermission: true),
                  onOpenSettings: controller.openSettings,
                )
              else ...[
                TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    labelText: l10n.aliasSearchLabel,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.aliasPickContact,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Expanded(
                  child: _ContactList(
                    loading: contacts.loading,
                    error: contacts.error,
                    contacts: shown,
                    selectedId: _contactId,
                    onSelect: (id) => setState(() => _contactId = id),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _canSave ? _save : null,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(l10n.aliasSave),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactList extends StatelessWidget {
  const _ContactList({
    required this.loading,
    required this.error,
    required this.contacts,
    required this.selectedId,
    required this.onSelect,
  });

  final bool loading;
  final String? error;
  final List<nlu.Contact> contacts;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(child: Text(l10n.contactsLoadError(error!)));
    }
    if (contacts.isEmpty) {
      return Center(child: Text(l10n.aliasNoContacts));
    }
    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, i) {
        final c = contacts[i];
        final selected = c.id == selectedId;
        return ListTile(
          selected: selected,
          leading: Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(c.displayName),
          subtitle: c.phoneNumber == null ? null : Text(c.phoneNumber!),
          onTap: () => onSelect(c.id),
        );
      },
    );
  }
}
