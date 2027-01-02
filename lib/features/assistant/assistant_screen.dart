import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/domain/models/transaction_draft.dart';
import 'package:wallet_app/features/assistant/api_key_dialog.dart';
import 'package:wallet_app/features/assistant/api_key_store.dart';
import 'package:wallet_app/features/assistant/assistant_service.dart';
import 'package:wallet_app/features/assistant/draft_card.dart';
import 'package:wallet_app/features/assistant/gemini_client.dart';

enum _Kind { user, assistant, error, draft }

class _Entry {
  final _Kind kind;
  final String text;
  final TransactionDraft? draft;
  const _Entry(this.kind, this.text) : draft = null;
  const _Entry.draft(TransactionDraft this.draft)
      : kind = _Kind.draft,
        text = '';
}

class AssistantScreen extends StatefulWidget {
  final AppDatabase database;
  final ApiKeyStore keyStore;
  final http.Client? httpClient; // replaced in tests
  const AssistantScreen({super.key, required this.database, required this.keyStore, this.httpClient});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  static const _suggestions = [
    'How much did I spend this month?',
    'Am I within my budgets?',
    'What is my total balance?',
  ];

  late final _service = AssistantService(widget.database);
  late final _http = widget.httpClient ?? http.Client();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Entry> _entries = [];
  String? _apiKey;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.keyStore.addListener(_loadKey);
    _loadKey();
  }

  Future<void> _loadKey() async {
    String? key;
    try {
      key = await widget.keyStore.read();
    } catch (_) {
      key = null; // the key dialog explains storage problems
    }
    if (!mounted) return;
    setState(() {
      _apiKey = key;
      _loading = false;
    });
  }

  @override
  void dispose() {
    widget.keyStore.removeListener(_loadKey);
    _http.close();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final message = text.trim();
    final key = _apiKey;
    if (message.isEmpty || key == null || _busy) return;
    _input.clear();
    setState(() {
      _busy = true;
      _entries.add(_Entry(_Kind.user, message));
    });
    _scrollToEnd();

    final added = <_Entry>[];
    try {
      final reply = await _service.send(message, GeminiClient(apiKey: key, httpClient: _http));
      if (reply.text.isNotEmpty) added.add(_Entry(_Kind.assistant, reply.text));
      added.addAll(reply.drafts.map(_Entry.draft));
    } catch (e) {
      added.add(_Entry(_Kind.error, e is GeminiException ? e.message : 'Something went wrong. Try again.'));
      if (mounted && _input.text.isEmpty) _input.text = message; // ready to retry
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _entries.addAll(added);
    });
    _scrollToEnd();
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _apiKey == null
              ? _setup(context)
              : Column(
                  children: [
                    Expanded(child: _entries.isEmpty ? _welcome(context) : _conversation()),
                    if (_busy) const LinearProgressIndicator(),
                    _composer(),
                  ],
                ),
    );
  }

  Widget _setup(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Icon(Icons.auto_awesome, size: 48, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 16),
                Text('Talk to your wallet', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Log spending in plain words and ask about your money. '
                  'It uses Google Gemini with your own free key.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => showApiKeyDialog(context, widget.keyStore),
                  child: const Text('Add Gemini key'),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _welcome(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Tell me what you spent, like "lunch 12 ringgit, cash". '
              'You check every entry before it is saved. Or ask:'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _suggestions) ActionChip(label: Text(s), onPressed: () => _send(s)),
            ],
          ),
          const SizedBox(height: 24),
          Text(kAssistantPrivacyNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      );

  // A Column, not a lazy list, so cards keep their state when scrolled away.
  Widget _conversation() => SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in _entries)
              entry.draft == null
                  ? _Bubble(entry: entry)
                  : DraftCard(
                      key: ObjectKey(entry),
                      database: widget.database,
                      draft: entry.draft!,
                      onEvent: _service.noteEvent,
                    ),
          ],
        ),
      );

  Widget _composer() => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  decoration: const InputDecoration(hintText: 'Message'),
                  textInputAction: TextInputAction.send,
                  onSubmitted: _send,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Send',
                onPressed: _busy ? null : () => _send(_input.text),
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      );
}

class _Bubble extends StatelessWidget {
  final _Entry entry;
  const _Bubble({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isUser = entry.kind == _Kind.user;
    final textColor = switch (entry.kind) {
      _Kind.user => colors.onPrimary,
      _Kind.error => colors.error,
      _ => colors.onSurface,
    };
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? colors.primary : colors.onSurface.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: SelectableText(entry.text, style: TextStyle(color: textColor)),
      ),
    );
  }
}
