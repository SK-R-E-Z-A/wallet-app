import { useState, useMemo } from 'react';
import {
  FlatList,
  StyleSheet,
  View,
  Pressable,
  TextInput,
  Modal,
  Alert,
} from 'react-native';
import { router } from 'expo-router';

import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { TransactionCard } from '@/components/transaction/TransactionCard';
import { useTransactions } from '@/hooks/useTransactions';
import { useToast } from '@/components/toast';
import {
  Transaction,
  formatMoney,
  CATEGORIES,
  buildCsv,
} from '@/lib/store';
import { Spacing, MaxContentWidth } from '@/constants/theme';

const MONTHS = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

type FilterType = 'all' | 'income' | 'expense';

export default function TransactionsScreen() {
  const {
    transactions,
    deleteTransaction,
    refresh,
    loading,
    categories,
    exportCsv,
  } = useTransactions();
  const toast = useToast();

  const [refreshing, setRefreshing] = useState(false);
  const [searchText, setSearchText] = useState('');
  const [filterType, setFilterType] = useState<FilterType>('all');
  const [filterCategory, setFilterCategory] = useState<string>('all');
  const [filterMonth, setFilterMonth] = useState<number | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<Transaction | null>(null);
  const [exporting, setExporting] = useState(false);

  const activeCategories = categories.length > 0 ? categories : CATEGORIES;

  const filtered = useMemo(() => {
    let result = transactions;

    if (filterType !== 'all') {
      result = result.filter((t) => t.type === filterType);
    }
    if (filterCategory !== 'all') {
      result = result.filter((t) => t.category === filterCategory);
    }
    if (filterMonth !== null) {
      result = result.filter((t) => new Date(t.date).getMonth() === filterMonth);
    }
    if (searchText.trim()) {
      const q = searchText.trim().toLowerCase();
      result = result.filter(
        (t) =>
          (t.note?.toLowerCase().includes(q) ?? false) ||
          t.category.toLowerCase().includes(q) ||
          t.amount.toString().includes(q)
      );
    }

    return [...result].sort((a, b) => b.date.localeCompare(a.date));
  }, [transactions, filterType, filterCategory, filterMonth, searchText]);

  const onRefresh = async () => {
    setRefreshing(true);
    await refresh();
    setRefreshing(false);
  };

  const confirmDelete = async () => {
    if (!deleteTarget) return;
    try {
      await deleteTransaction(deleteTarget.id);
      toast.show('Transaction deleted', 'success');
      setDeleteTarget(null);
    } catch {
      toast.show('Failed to delete transaction');
    }
  };

  const handleExport = async () => {
    setExporting(true);
    try {
      const csv = await exportCsv({
        category: filterCategory !== 'all' ? filterCategory : undefined,
        startDate: filterMonth !== null
          ? `${new Date().getFullYear()}-${String(filterMonth + 1).padStart(2, '0')}-01`
          : undefined,
        endDate: filterMonth !== null
          ? (() => {
              const d = new Date(new Date().getFullYear(), filterMonth + 1, 0);
              return d.toISOString().split('T')[0];
            })()
          : undefined,
      });
      // For now, show confirmation that CSV is ready
      Alert.alert(
        'CSV Export',
        filtered.length > 0
          ? `Exported ${filtered.length} transactions. CSV content:\n\n${csv.slice(0, 500)}${csv.length > 500 ? '...' : ''}`
          : 'No transactions to export.',
      );
    } catch {
      toast.show('Failed to export CSV');
    } finally {
      setExporting(false);
    }
  };

  const renderFilterChips = () => (
    <View style={styles.filterRow}>
      <View style={styles.chipRow}>
        {(['all', 'income', 'expense'] as FilterType[]).map((t) => (
          <Pressable
            key={t}
            style={[styles.chip, filterType === t && styles.chipActive]}
            onPress={() => setFilterType(t)}
          >
            <ThemedText style={[styles.chipText, filterType === t && styles.chipTextActive]}>
              {t === 'all' ? 'All' : t === 'income' ? 'Income' : 'Expenses'}
            </ThemedText>
          </Pressable>
        ))}
      </View>

      <View style={styles.chipRow}>
        <Pressable
          style={[styles.chip, filterCategory === 'all' && styles.chipActive]}
          onPress={() => setFilterCategory('all')}
        >
          <ThemedText style={[styles.chipText, filterCategory === 'all' && styles.chipTextActive]}>
            All categories
          </ThemedText>
        </Pressable>
        {activeCategories.slice(0, 5).map((cat) => (
          <Pressable
            key={cat.id}
            style={[styles.chip, filterCategory === cat.id && styles.chipActive]}
            onPress={() => setFilterCategory(cat.id)}
          >
            <ThemedText style={[styles.chipText, filterCategory === cat.id && styles.chipTextActive]}>
              {cat.icon} {cat.label}
            </ThemedText>
          </Pressable>
        ))}
      </View>

      <View style={styles.chipRow}>
        <Pressable
          style={[styles.chip, filterMonth === null && styles.chipActive]}
          onPress={() => setFilterMonth(null)}
        >
          <ThemedText style={[styles.chipText, filterMonth === null && styles.chipTextActive]}>
            All months
          </ThemedText>
        </Pressable>
        {MONTHS.map((m, i) => (
          <Pressable
            key={m}
            style={[styles.chipSmall, filterMonth === i && styles.chipActive]}
            onPress={() => setFilterMonth(filterMonth === i ? null : i)}
          >
            <ThemedText style={[styles.chipText, filterMonth === i && styles.chipTextActive]}>
              {m}
            </ThemedText>
          </Pressable>
        ))}
      </View>
    </View>
  );

  return (
    <ThemedView style={styles.container}>
      <ThemedView style={styles.header}>
        <ThemedText type="title">Transactions</ThemedText>
        <View style={styles.headerActions}>
          <Pressable
            style={styles.exportButton}
            onPress={handleExport}
            disabled={exporting}
            accessibilityLabel="Export CSV"
          >
            <ThemedText style={styles.exportText}>
              {exporting ? '...' : 'Export CSV'}
            </ThemedText>
          </Pressable>
        </View>
      </ThemedView>

      {/* Search bar */}
      <View style={styles.searchRow}>
        <TextInput
          style={styles.searchInput}
          placeholder="Search notes, categories, amounts..."
          placeholderTextColor="#9E9E9E"
          value={searchText}
          onChangeText={setSearchText}
          autoCapitalize="none"
        />
        {searchText ? (
          <Pressable onPress={() => setSearchText('')} hitSlop={8}>
            <ThemedText style={styles.clearBtn}>✕</ThemedText>
          </Pressable>
        ) : null}
      </View>

      {/* Filters */}
      {renderFilterChips()}

      <ThemedText type="small" style={styles.count}>
        {filtered.length} of {transactions.length} transactions
      </ThemedText>

      {filtered.length === 0 ? (
        <ThemedView style={styles.emptyState}>
          <ThemedText style={styles.emptyEmoji}>💰</ThemedText>
          <ThemedText type="subtitle" style={styles.emptyTitle}>
            {transactions.length === 0 ? 'No transactions yet' : 'No matching transactions'}
          </ThemedText>
          <ThemedText type="small" style={styles.emptySubtitle}>
            {transactions.length === 0
              ? 'Add your first income or expense to get started.'
              : 'Try adjusting your filters or search.'}
          </ThemedText>
          {transactions.length === 0 && (
            <Pressable
              style={styles.addButton}
              onPress={() => router.push('/transactions/add')}
            >
              <ThemedText style={styles.addButtonText}>+ Add transaction</ThemedText>
            </Pressable>
          )}
        </ThemedView>
      ) : (
        <FlatList
          data={filtered}
          renderItem={({ item }) => (
            <TransactionCard
              transaction={item}
              onPress={() => router.push(`/transactions/add?id=${item.id}`)}
              onDelete={() => setDeleteTarget(item)}
            />
          )}
          keyExtractor={(item) => item.id}
          refreshing={refreshing}
          onRefresh={onRefresh}
          contentContainerStyle={styles.list}
          showsVerticalScrollIndicator={false}
        />
      )}

      {/* Delete confirmation modal */}
      <Modal
        visible={deleteTarget !== null}
        transparent
        animationType="fade"
        onRequestClose={() => setDeleteTarget(null)}
      >
        <View style={styles.modalOverlay}>
          <View style={styles.modalContent}>
            <ThemedText type="subtitle" style={styles.modalTitle}>
              Delete transaction?
            </ThemedText>
            {deleteTarget && (
              <ThemedText type="small" style={styles.modalMessage}>
                {formatMoney(deleteTarget.amount)} — {activeCategories.find((c) => c.id === deleteTarget.category)?.label ?? deleteTarget.category}
                {deleteTarget.note ? ` (${deleteTarget.note})` : ''}
              </ThemedText>
            )}
            <View style={styles.modalActions}>
              <Pressable
                style={[styles.modalButton, { backgroundColor: '#F3F4F6' }]}
                onPress={() => setDeleteTarget(null)}
              >
                <ThemedText style={styles.modalButtonText}>Cancel</ThemedText>
              </Pressable>
              <Pressable
                style={[styles.modalButton, { backgroundColor: '#C62828' }]}
                onPress={confirmDelete}
              >
                <ThemedText style={[styles.modalButtonText, { color: '#fff' }]}>
                  Delete
                </ThemedText>
              </Pressable>
            </View>
          </View>
        </View>
      </Modal>
    </ThemedView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    maxWidth: MaxContentWidth,
    alignSelf: 'center',
    width: '100%',
  },
  header: {
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.three,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: '#E0E1E6',
  },
  headerActions: {
    flexDirection: 'row',
    gap: Spacing.two,
  },
  exportButton: {
    paddingHorizontal: Spacing.three,
    paddingVertical: Spacing.two,
    borderRadius: Spacing.two,
    backgroundColor: '#1976D2',
  },
  exportText: {
    color: '#fff',
    fontSize: 12,
    fontWeight: '600',
  },
  searchRow: {
    flexDirection: 'row',
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.two,
    gap: Spacing.two,
    alignItems: 'center',
  },
  searchInput: {
    flex: 1,
    height: 40,
    borderRadius: Spacing.two,
    borderWidth: 1,
    borderColor: '#D1D5DB',
    paddingHorizontal: Spacing.three,
    fontSize: 14,
    backgroundColor: '#F9FAFB',
  },
  clearBtn: {
    fontSize: 16,
    color: '#60646C',
  },
  filterRow: {
    paddingHorizontal: Spacing.four,
    gap: Spacing.two,
  },
  chipRow: {
    flexDirection: 'row',
    gap: Spacing.one,
    flexWrap: 'wrap',
  },
  chip: {
    paddingHorizontal: Spacing.three,
    paddingVertical: Spacing.one,
    borderRadius: Spacing.two,
    backgroundColor: '#F3F4F6',
    borderWidth: 1,
    borderColor: '#E0E1E6',
  },
  chipSmall: {
    paddingHorizontal: Spacing.two,
    paddingVertical: Spacing.one,
    borderRadius: Spacing.two,
    backgroundColor: '#F3F4F6',
    borderWidth: 1,
    borderColor: '#E0E1E6',
  },
  chipActive: {
    backgroundColor: '#1976D2',
    borderColor: '#1976D2',
  },
  chipText: {
    fontSize: 12,
    color: '#333',
    fontWeight: '500',
  },
  chipTextActive: {
    color: '#fff',
  },
  count: {
    color: '#60646C',
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.one,
  },
  list: {
    paddingVertical: Spacing.three,
    paddingHorizontal: Spacing.four,
  },
  emptyState: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.five,
    gap: Spacing.three,
  },
  emptyEmoji: {
    fontSize: 64,
    marginBottom: Spacing.three,
  },
  emptyTitle: {
    textAlign: 'center',
  },
  emptySubtitle: {
    textAlign: 'center',
    color: '#60646C',
  },
  addButton: {
    marginTop: Spacing.three,
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.three,
    borderRadius: Spacing.three,
    backgroundColor: '#1976D2',
    alignItems: 'center',
  },
  addButtonText: {
    color: '#ffffff',
    fontWeight: '600',
    fontSize: 15,
  },
  // Modal
  modalOverlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    alignItems: 'center',
    justifyContent: 'center',
    padding: Spacing.five,
  },
  modalContent: {
    backgroundColor: '#fff',
    borderRadius: Spacing.three,
    padding: Spacing.five,
    maxWidth: 320,
    width: '100%',
    gap: Spacing.three,
  },
  modalTitle: {
    textAlign: 'center',
  },
  modalMessage: {
    textAlign: 'center',
    color: '#60646C',
  },
  modalActions: {
    flexDirection: 'row',
    gap: Spacing.three,
  },
  modalButton: {
    flex: 1,
    paddingVertical: Spacing.three,
    borderRadius: Spacing.three,
    alignItems: 'center',
  },
  modalButtonText: {
    fontSize: 14,
    fontWeight: '600',
  },
});
