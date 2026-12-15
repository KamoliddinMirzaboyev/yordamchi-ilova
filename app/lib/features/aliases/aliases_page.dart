import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nlu/nlu.dart' as nlu;

import '../../core/permissions.dart';
import '../../l10n/app_localizations.dart';
import 'add_alias_page.dart';
import 'aliases_controller.dart';

/// Lists the user's nicknames ("akam" -> contact) and lets them add or delete one.
class AliasesPage extends ConsumerStatefulWidget {
  const AliasesPage({super.key});

  @override
  ConsumerState<AliasesPage> createState() => _AliasesPageState();
}

class _AliasesPageState extends ConsumerState<AliasesPage> {
  @override
  void initState() {
    super.initState();
    // Only to show contact names; never shows the permission dialog here.
    Future<void>(
      () => ref.read(contactsProvider.notifier).load(askPermission: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aliases = ref.watch(aliasesProvider);
    final contacts = ref.watch(contactsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aliasesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AddAliasPage())),
        icon: const Icon(Icons.add),
        label: Text(l10n.aliasAdd),
      ),
      body: aliases.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          if (list.isEmpty) {
            return _Empty(
              title: l10n.aliasesEmptyTitle,
              body: l10n.aliasesEmptyBody,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final alias = list[i];
              final contact = contacts.byId(alias.contactId);
              final subtitle =
                  contact?.displayName ??
                  (contacts.granted
                      ? l10n.aliasContactMissing
                      : l10n.aliasContactsHidden);
              return Dismissible(
                key: ValueKey('${alias.alias}|${alias.contactId}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.errorContainer,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: const Icon(Icons.delete_outline),
                ),
                onDismissed: (_) {
                  ref.read(aliasesProvider.notifier).remove(alias);
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(l10n.aliasDeleted)));
                },
                child: _AliasTile(
                  alias: alias,
                  subtitle: subtitle,
                  contact: contact,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _AliasTile extends ConsumerWidget {
  const _AliasTile({
    required this.alias,
    required this.subtitle,
    required this.contact,
  });

  final nlu.Alias alias;
  final String subtitle;
  final nlu.Contact? contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      minVerticalPadding: 16,
      leading: const Icon(Icons.record_voice_over_outlined),
      title: Text(alias.alias, style: Theme.of(context).textTheme.titleLarge),
      subtitle: Text(subtitle),
      trailing: IconButton(
        tooltip: l10n.aliasDelete,
        icon: const Icon(Icons.delete_outline),
        onPressed: () => ref.read(aliasesProvider.notifier).remove(alias),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.record_voice_over_outlined,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// Shared by the pages that need the contacts permission.
class ContactsPermissionCard extends StatelessWidget {
  const ContactsPermissionCard({
    super.key,
    required this.state,
    required this.onGrant,
    required this.onOpenSettings,
  });

  final PermissionState state;
  final VoidCallback onGrant;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final forever = state == PermissionState.permanentlyDenied;
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.contactsPermissionTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              forever
                  ? l10n.micPermissionDeniedForever
                  : l10n.contactsPermissionBody,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: forever ? onOpenSettings : onGrant,
              child: Text(
                forever ? l10n.openSettings : l10n.micPermissionGrant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
