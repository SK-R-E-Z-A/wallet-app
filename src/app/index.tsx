import { useEffect } from 'react';
import { StyleSheet, ScrollView, View, Pressable } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { router } from 'expo-router';

import { AnimatedIcon } from '@/components/animated-icon';
import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { TransactionCard } from '@/components/transaction/TransactionCard';
import { useTransactions } from '@/hooks/useTransactions';
import { Transaction, CATEGORIES, formatMoney } from '@/lib/store';
import { BottomTabInset, Spacing } from '@/constants/theme';

function getMonthlySummary(transactions: Transaction[], year: number, month: number) {
  const monthly = transactions.filter(
    (t) =>
      new Date(t.date).getFullYear() === year &&
      new Date(t.date).getMonth() === month
  );
  const income = monthly
    .filter((t) => t.type === 'income')
    .reduce((sum, t) => sum + t.amount, 0);
  const expense = monthly
    .filter((t) => t.type === 'expense')
    .reduce((sum, t) => sum + t.amount, 0);
  return { monthly, income, expense };
}

/** Per-category totals for expenses, sorted descending */
function getCategoryBreakdown(transactions: Transaction[]) {
  const totals: Record<string, number> = {};
  for (const t of transactions) {
    if (t.type === 'expense') {
      totals[t.category] = (totals[t.category] ?? 0) + t.amount;
    }
  }
  const grand = Object.values(totals).reduce((s, v) => s + v, 0);
  return Object.entries(totals)
    .sort(([, a], [, b]) => b - a)
    .map(([id, amount]) => ({
      id,
      amount,
      pct: grand > 0 ? amount / grand : 0,
      cat: CATEGORIES.find((c) => c.id === id),
    }));
}

export default function HomeScreen() {
  const { transactions, refresh } = useTransactions();

  useEffect(() => {
    refresh();
  }, []);

  const now = new Date();
  const { monthly, income, expense } = getMonthlySummary(
    transactions,
    now.getFullYear(),
    now.getMonth()
  );
  const total = income - expense;
  const breakdown = getCategoryBreakdown(monthly);

  const monthLabel = now.toLocaleString('default', { month: 'long', year: 'numeric' });

  if (transactions.length === 0) {
    return (
      <ThemedView style={styles.root}>
        <SafeAreaView />
        <View style={styles.emptyState}>
          <AnimatedIcon />
          <ThemedText type="subtitle" style={styles.emptyTitle}>
            Let's track your money
          </ThemedText>
          <ThemedText type="small" style={styles.emptySubtitle}>
            Add your first income or expense to see your dashboard here.
          </ThemedText>
        </View>
        <Pressable
          style={styles.fab}
          onPress={() => router.push('/transactions/add')}
          accessibilityLabel="Add transaction"
          accessibilityRole="button"
        >
          <ThemedText style={styles.fabText}>+</ThemedText>
        </Pressable>
      </ThemedView>
    );
  }

  return (
    <ThemedView style={styles.root}>
      <SafeAreaView />
      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {/* Month label */}
        <ThemedText style={styles.monthLabel}>{monthLabel}</ThemedText>

        {/* Summary row: Expense / Income / Total */}
        <View style={styles.summaryRow}>
          <View style={styles.summaryItem}>
            <ThemedText style={styles.summaryLabel}>Expense</ThemedText>
            <ThemedText style={[styles.summaryValue, styles.expenseColor]}>
              {formatMoney(expense)}
            </ThemedText>
          </View>
          <View style={styles.summaryDivider} />
          <View style={styles.summaryItem}>
            <ThemedText style={styles.summaryLabel}>Income</ThemedText>
            <ThemedText style={[styles.summaryValue, styles.incomeColor]}>
              {formatMoney(income)}
            </ThemedText>
          </View>
          <View style={styles.summaryDivider} />
          <View style={styles.summaryItem}>
            <ThemedText style={styles.summaryLabel}>Total</ThemedText>
            <ThemedText
              style={[
                styles.summaryValue,
                total >= 0 ? styles.incomeColor : styles.expenseColor,
              ]}
            >
              {formatMoney(total)}
            </ThemedText>
          </View>
        </View>

        {/* Expense overview / category breakdown */}
        {breakdown.length > 0 && (
          <View style={styles.card}>
            <ThemedText style={styles.cardTitle}>Expense Overview</ThemedText>
            {breakdown.map(({ id, amount, pct, cat }) => (
              <View key={id} style={styles.categoryRow}>
                <ThemedText style={styles.categoryIcon}>{cat?.icon ?? '📦'}</ThemedText>
                <View style={styles.categoryMeta}>
                  <View style={styles.categoryHeader}>
                    <ThemedText style={styles.categoryLabel}>
                      {cat?.label ?? id}
                    </ThemedText>
                    <ThemedText style={styles.categoryAmount}>
                      {formatMoney(amount)}
                    </ThemedText>
                  </View>
                  <View style={styles.barTrack}>
                    <View style={[styles.barFill, { width: `${(pct * 100).toFixed(1)}%` as any }]} />
                  </View>
                  <ThemedText style={styles.categoryPct}>
                    {(pct * 100).toFixed(0)}%
                  </ThemedText>
                </View>
              </View>
            ))}
          </View>
        )}

        {/* Recent transactions */}
        <View style={styles.card}>
          <View style={styles.recentHeader}>
            <ThemedText style={styles.cardTitle}>Recent Transactions</ThemedText>
            <Pressable onPress={() => router.push('/transactions')}>
              <ThemedText style={styles.seeAll}>See all</ThemedText>
            </Pressable>
          </View>
          {monthly.length === 0 ? (
            <ThemedText type="small" style={styles.emptyMessage}>
              No transactions this month.
            </ThemedText>
          ) : (
            monthly.slice(0, 5).map((tx) => (
              <TransactionCard
                key={tx.id}
                transaction={tx}
                onPress={() => router.push(`/transactions/add?id=${tx.id}`)}
              />
            ))
          )}
        </View>

        {/* Spacer so last card isn't hidden behind FAB */}
        <View style={{ height: BottomTabInset + 80 }} />
      </ScrollView>

      {/* Single floating action button — absolute bottom-right */}
      <Pressable
        style={styles.fab}
        onPress={() => router.push('/transactions/add')}
        accessibilityLabel="Add transaction"
        accessibilityRole="button"
      >
        <ThemedText style={styles.fabText}>+</ThemedText>
      </Pressable>
    </ThemedView>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
  },
  scrollContent: {
    paddingHorizontal: Spacing.four,
    paddingTop: Spacing.three,
    gap: Spacing.three,
  },
  emptyState: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: Spacing.four,
    gap: Spacing.three,
    paddingBottom: BottomTabInset + Spacing.three,
  },
  emptyTitle: {
    textAlign: 'center',
  },
  emptySubtitle: {
    textAlign: 'center',
    color: '#60646C',
  },
  emptyMessage: {
    color: '#60646C',
  },

  monthLabel: {
    fontSize: 13,
    color: '#60646C',
    marginBottom: -Spacing.one,
  },

  /* Summary row */
  summaryRow: {
    flexDirection: 'row',
    backgroundColor: '#fff',
    borderRadius: Spacing.two,
    paddingVertical: Spacing.three,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.06,
    shadowRadius: 4,
    elevation: 2,
  },
  summaryItem: {
    flex: 1,
    alignItems: 'center',
    gap: 4,
  },
  summaryDivider: {
    width: StyleSheet.hairlineWidth,
    backgroundColor: '#E0E1E6',
    marginVertical: Spacing.one,
  },
  summaryLabel: {
    fontSize: 12,
    color: '#60646C',
  },
  summaryValue: {
    fontSize: 15,
    fontWeight: '700',
  },
  expenseColor: { color: '#FF4444' },
  incomeColor: { color: '#00C853' },

  /* Cards */
  card: {
    backgroundColor: '#fff',
    borderRadius: Spacing.two,
    padding: Spacing.three,
    gap: Spacing.two,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.06,
    shadowRadius: 4,
    elevation: 2,
  },
  cardTitle: {
    fontSize: 15,
    fontWeight: '600',
  },

  /* Category breakdown */
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: Spacing.two,
  },
  categoryIcon: {
    fontSize: 22,
    width: 32,
    textAlign: 'center',
  },
  categoryMeta: {
    flex: 1,
    gap: 4,
  },
  categoryHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  categoryLabel: {
    fontSize: 14,
    fontWeight: '500',
  },
  categoryAmount: {
    fontSize: 14,
    fontWeight: '600',
    color: '#FF4444',
  },
  barTrack: {
    height: 6,
    backgroundColor: '#F0F0F3',
    borderRadius: 3,
    overflow: 'hidden',
  },
  barFill: {
    height: 6,
    backgroundColor: '#FF4444',
    borderRadius: 3,
  },
  categoryPct: {
    fontSize: 11,
    color: '#60646C',
  },

  /* Recent transactions header */
  recentHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  seeAll: {
    fontSize: 13,
    color: '#1976D2',
  },

  /* FAB — absolute bottom-right */
  fab: {
    position: 'absolute',
    bottom: BottomTabInset + Spacing.three,
    right: Spacing.four,
    width: 56,
    height: 56,
    borderRadius: 28,
    backgroundColor: '#1976D2',
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 3 },
    shadowOpacity: 0.3,
    shadowRadius: 4,
    elevation: 6,
  },
  fabText: {
    color: '#ffffff',
    fontSize: 28,
    fontWeight: '400',
    lineHeight: 32,
  },
});
