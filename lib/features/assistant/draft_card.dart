import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/core/formatting/money_formatter.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/transaction_draft.dart';
import 'package:wallet_app/features/transactions/add_transaction_dialog.dart';

enum _State { open, saving, saved, discarded }

/// A transaction suggested by the assistant. Nothing is saved until the user
/// taps Confirm, or saves it from the edit form.
class DraftCard extends StatefulWidget {
  final AppDatabase database;
  final TransactionDraft draft;
  final void Function(String event) onEvent;
  const DraftCard({super.key, required this.database, required this.draft, required this.onEvent});

  @override
  State<DraftCard> createState() => _DraftCardState();
}

class _DraftCardState extends State<DraftCard> {
  _State _state = _State.open;
  bool _edited = false;
  String? _error;

  Future<void> _confirm() async {
    if (_state != _State.open) return;
    setState(() {
      _state = _State.saving;
      _error = null;
    });
    try {
      await widget.draft.save(widget.database);
      widget.onEvent('the user confirmed a card, so that transaction is saved');
      if (mounted) setState(() => _state = _State.saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _State.open;
        _error = e is DraftException
            ? e.message
            : 'Could not save. The wallet or category may have been deleted; tap Edit to pick another.';
      });
    }
  }

  Future<void> _edit() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AddTransactionDialog(database: widget.database, draft: widget.draft),
    );
    if (saved != true) return;
    widget.onEvent('the user changed a card and saved it');
    if (mounted) {
      setState(() {
        _edited = true;
        _state = _State.saved;
      });
    }
  }

  void _discard() {
    widget.onEvent('the user discarded a card, so that transaction was not saved');
    setState(() => _state = _State.discarded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final draft = widget.draft;
    final wallet = draft.toWallet == null
        ? draft.wallet.name
        : '${draft.wallet.name} → ${draft.toWallet!.name}';
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(toBeginningOfSentenceCase(draft.type) ?? draft.type, style: theme.textTheme.bodySmall),
                Text(
                  MoneyFormatter.format(draft.amountMinor, draft.wallet.currencyCode),
                  style: theme.textTheme.displayLarge?.copyWith(fontSize: 24),
                ),
                if (draft.convertedFrom != null)
                  Text('Converted from ${draft.convertedFrom} at your saved rate',
                      style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Text([
                  if (draft.category != null) draft.category!.name,
                  wallet,
                  DateFormat.yMMMd().format(draft.date),
                ].join(' · ')),
                if (draft.note != null) Text(draft.note!),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                  ),
                const SizedBox(height: 8),
                switch (_state) {
                  _State.saved => Text(_edited ? 'Saved with your changes' : 'Saved'),
                  _State.discarded => const Text('Discarded'),
                  _ => Wrap(
                      spacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _state == _State.saving ? null : _confirm,
                          child: const Text('Confirm'),
                        ),
                        TextButton(
                          onPressed: _state == _State.saving ? null : _edit,
                          child: const Text('Edit'),
                        ),
                        TextButton(
                          onPressed: _state == _State.saving ? null : _discard,
                          child: const Text('Discard'),
                        ),
                      ],
                    ),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}
