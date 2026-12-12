import 'package:material_ui/material_ui.dart';
import 'package:wallet_app/data/database/app_database.dart';
import 'package:wallet_app/data/repositories/category_repository.dart';
import 'package:wallet_app/domain/models/category.dart';

class CategoriesScreen extends StatefulWidget {
  final AppDatabase database;
  const CategoriesScreen({super.key, required this.database});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late final CategoryRepository _repo;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _repo = CategoryRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final cats = await _repo.getAll();
    if (!mounted) return;
    setState(() => _categories = cats);
  }

  Future<void> _add() async {
    final result = await showDialog(
      context: context,
      builder: (ctx) => _CategoryDialog(
        repository: _repo,
        type: null,
      ),
    );
    if (result == null || !mounted) return;
    _load();
  }

  Future<void> _delete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category'),
        content: const Text('This will remove the category. Existing transactions keep their records.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await _repo.delete(id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Transaction Categories', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Categories label your income and expenses (e.g. Salary, Groceries, Rent). Wallets hold your actual money balances.',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ..._categories.map((c) => _CategoryTile(
            category: c,
            onDelete: () => _delete(c.id),
          )),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Add Category'),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  final VoidCallback onDelete;
  const _CategoryTile({required this.category, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(Icons.category, color: Color(int.parse(category.colorHex, radix: 16))),
      title: Text(category.name),
      subtitle: Text(category.type),
      trailing: IconButton(
        icon: const Icon(Icons.delete),
        onPressed: onDelete,
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  final CategoryRepository repository;
  final String? type;
  const _CategoryDialog({required this.repository, required this.type});

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _name = TextEditingController();
  final _iconName = TextEditingController(text: 'receipt_long');
  final _colorHex = TextEditingController(text: 'FF2E7D32');
  final bool _type = true; // assume expense default
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _iconName.dispose();
    _colorHex.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    final category = Category(
      id: 0,
      name: name,
      type: _type ? 'expense' : 'income',
      iconName: _iconName.text.trim(),
      colorHex: _colorHex.text.trim().toUpperCase(),
      sortOrder: 0,
      createdAt: DateTime.now(),
    );
    await widget.repository.create(
      name: category.name,
      type: category.type,
      iconName: category.iconName,
      colorHex: category.colorHex,
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New category'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
          TextField(controller: _iconName, decoration: const InputDecoration(labelText: 'Icon name')),
          TextField(controller: _colorHex, decoration: const InputDecoration(labelText: 'Color hex')),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
