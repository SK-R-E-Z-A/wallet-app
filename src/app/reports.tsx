import { useState, useMemo } from 'react';
import { ScrollView, StyleSheet, View, Pressable } from 'react-native';

import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { useTransactions } from '@/hooks/useTransactions';
import {
  formatMoney,
  getMonthlySummary,
  getYearlySummary,
  getCategoryBreakdown,
  CATEGORIES,
  Transaction,
} from '@/lib/store';
import { Spacing, MaxContentWidth } from '@/constants/theme';

type ViewMode = 'monthly' | 'yearly';

export default function ReportsScreen() {
  const { transactions, categories } = useTransactions();
  const [viewMode, setViewMode] = useState<ViewMode>('monthly');
  const now = new Date();
  const [year, setYear] = useState(now.getFullYear());
  const [month, setMonth] = useState(now.getMonth());

  const activeCategories = categories.length > 0 ? categories : CATEGORIES;

  const monthly = useMemo(
    () => getMonthlySummary(transactions, year, month),
    [transactions, year, month],
  );
  const yearly = useMemo(
    () => getYearlySummary(transactions, year),
    [transactions, year],
  );

  const breakdown = useMemo(
    () =>
      viewMode === 'monthly'
        ? getCategoryBreakdown(monthly.monthly, activeCategories)
        : getCategoryBreakdown(yearly.yearly, activeCategories),
    [viewMode, monthly, yearly, activeCategories],
  );

  // Monthly spending trend (12 months of the selected year)
  const trend = useMemo(() => {
    return Array.from({ length: 12 }, (_, m) => {
      const s = getMonthlySummary(transactions, year, m);
      return { month: m, income: s.income, expense: s.expense };
    });
  }, [transactions, year]);

  const maxTrend = Math.max(
    ...trend.map((t) => Math.max(t.income, t.expense)),
    1,
  );

  const monthNames = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

  return (
    <ThemedView style={styles.container}>
      <ThemedView style={styles.header}>
        <ThemedText type="title">Reports</ThemedText>
      </ThemedView>

      <ScrollView contentContainerStyle={styles.scrollContent} showsVerticalScrollIndicator={false}>
        {/* View toggle */}
        <View style={styles.toggleRow}>
          <Pressable
            style={[styles.toggleBtn, viewMode === 'monthly' && styles.toggleBtnActive]}
            onPress={() => setViewMode('monthly')}
          >
            <ThemedText style={[styles.toggleText, viewMode === 'monthly' && styles.toggleTextActive]}>
              Monthly
            </ThemedText>
          </Pressable>
          <Pressable
            style={[styles.toggleBtn, viewMode === 'yearly' && styles.toggleBtnActive]}
            onPress={() => setViewMode('yearly')}
          >
            <ThemedText style={[styles.toggleText, viewMode === 'yearly' && styles.toggleTextActive]}>
              Yearly
            </ThemedText>
          </Pressable>
        </View>

        {/* Year / month picker */}
        <View style={styles.pickerRow}>
          {viewMode === 'monthly' ? (
            <>
              <Pressable style={styles.pickerBtn} onPress={() => setMonth((m) => (m > 0 ? m - 1 : 11))}>
                <ThemedText style={styles.pickerText}>‹</ThemedText>
              </Pressable>
              <ThemedText style={styles.pickerLabel}>
                {monthNames[month]} {year}
              </ThemedText>
              <Pressable style={styles.pickerBtn} onPress={() => setMonth((m) => (m < 11 ? m + 1 : 0))}>
                <ThemedText style={styles.pickerText}>›</ThemedText>
              </Pressable>
            </>
          ) : (
            <>
              <Pressable style={styles.pickerBtn} onPress={() => setYear((y) => y - 1)}>
                <ThemedText style={styles.pickerText}>‹</ThemedText>
              </Pressable>
              <ThemedText style={styles.pickerLabel}>{year}</ThemedText>
              <Pressable style={styles.pickerBtn} onPress={() => setYear((y) => y + 1)}>
                <ThemedText style={styles.pickerText}>›</ThemedText>
              </Pressable>
            </>
          )}
        </View>

        {/* Summary */}
        {viewMode === 'monthly' ? (
          <View style={styles.summaryCard}>
            <View style={styles.summaryRow}>
              <SummaryCell label="Income" value={monthly.income} color="#00C853" />
              <View style={styles.divider} />
              <SummaryCell label="Expenses" value={monthly.expense} color="#FF4444" />
              <View style={styles.divider} />
              <SummaryCell
                label="Net"
                value={monthly.total}
                color={monthly.total >= 0 ? '#00C853' : '#FF4444'}
              />
            </View>
          </View>
        ) : (
          <View style={styles.summaryCard}>
            <View style={styles.summaryRow}>
              <SummaryCell label="Income" value={yearly.income} color="#00C853" />
              <View style={styles.divider} />
              <SummaryCell label="Expenses" value={yearly.expense} color="#FF4444" />
              <View style={styles.divider} />
              <SummaryCell
                label="Net"
                value={yearly.total}
                color={yearly.total >= 0 ? '#00C853' : '#FF4444'}
              />
            </View>
          </View>
        )}

        {/* Spending trend (yearly view shows 12-month bars) */}
        {viewMode === 'yearly' && (
          <View style={styles.trendCard}>
            <ThemedText style={styles.cardTitle}>Spending Trend {year}</ThemedText>
            <View style={styles.trendRow}>
              {trend.map((t, i) => (
                <View key={i} style={styles.trendCol}>
                  <View style={styles.trendBarWrap}>
                    <View
                      style={[
                        styles.trendBar,
                        {
                          height: `${(t.expense / maxTrend) * 80}%`,
                          backgroundColor: '#FF4444',
                        },
                      ]}
                    />
                  </View>
                  <ThemedText style={styles.trendMonthLabel}>{monthNames[i][0]}</ThemedText>
                </View>
              ))}
            </View>
            <View style={styles.legendRow}>
              <View style={styles.legendItem}>
                <View style={[styles.legendDot, { backgroundColor: '#00C853' }]} />
                <ThemedText style={styles.legendText}>Income</ThemedText>
              </View>
              <View style={styles.legendItem}>
                <View style={[styles.legendDot, { backgroundColor: '#FF4444' }]} />
                <ThemedText style={styles.legendText}>Expenses</ThemedText>
              </View>
            </View>
          </View>
        )}

        {/* Top categories */}
        {breakdown.length > 0 && (
          <View style={styles.trendCard}>
            <ThemedText style={styles.cardTitle}>
              {viewMode === 'monthly' ? `Top Categories — ${monthNames[month]}` : `Top Categories — ${year}`}
            </ThemedText>
            {breakdown.map((item) => (
              <View key={item.id} style={styles.categoryRow}>
                <ThemedText style={styles.catIcon}>{item.icon}</ThemedText>
                <View style={styles.catMeta}>
                  <View style={styles.catHeader}>
                    <ThemedText style={styles.catLabel}>{item.label}</ThemedText>
                    <ThemedText style={styles.catAmount}>{formatMoney(item.amount)}</ThemedText>
                  </View>
                  <View style={styles.barTrack}>
                    <View
                      style={[
                        styles.barFill,
                        { width: `${Math.min(item.pct * 100, 100)}%` as any },
                      ]}
                    />
                  </View>
                  <ThemedText style={styles.catPct}>{(item.pct * 100).toFixed(0)}%</ThemedText>
                </View>
              </View>
            ))}
          </View>
        )}

        {breakdown.length === 0 && (
          <ThemedText type="small" style={styles.emptyMessage}>
            No spending data for this period.
          </ThemedText>
        )}
      </ScrollView>
    </ThemedView>
  );
}

function SummaryCell({ label, value, color }: { label: string; value: number; color: string }) {
  return (
    <View style={styles.summaryCell}>
      <ThemedText style={styles.summaryLabel}>{label}</ThemedText>
      <ThemedText style={[styles.summaryValue, { color }]}>
        {formatMoney(value)}
      </ThemedText>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    maxWidth: MaxContentWidth,
    alignSelf: 'center',
    width: '100%',
    backgroundColor: '#fff',
  },
  header: {
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.three,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: '#E0E1E6',
  },
  scrollContent: {
    padding: Spacing.four,
    gap: Spacing.three,
  },
  toggleRow: {
    flexDirection: 'row',
    borderRadius: Spacing.two,
    backgroundColor: '#F0F0F3',
    padding: 2,
  },
  toggleBtn: {
    flex: 1,
    paddingVertical: Spacing.two,
    borderRadius: Spacing.two - 2,
    alignItems: 'center',
  },
  toggleBtnActive: {
    backgroundColor: '#1976D2',
  },
  toggleText: {
    fontSize: 14,
    fontWeight: '600',
  },
  toggleTextActive: {
    color: '#fff',
  },
  pickerRow: {
    flexDirection: 'row',
    justifyContent: 'center',
    alignItems: 'center',
    gap: Spacing.three,
  },
  pickerBtn: {
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: '#F0F0F3',
    alignItems: 'center',
    justifyContent: 'center',
  },
  pickerText: {
    fontSize: 20,
    color: '#333',
  },
  pickerLabel: {
    fontSize: 16,
    fontWeight: '600',
    minWidth: 100,
    textAlign: 'center',
  },
  summaryCard: {
    backgroundColor: '#F9FAFB',
    borderRadius: Spacing.two,
    padding: Spacing.three,
  },
  summaryRow: {
    flexDirection: 'row',
    gap: Spacing.two,
  },
  summaryCell: {
    flex: 1,
    alignItems: 'center',
    gap: 4,
  },
  divider: {
    width: StyleSheet.hairlineWidth,
    backgroundColor: '#E0E1E6',
  },
  summaryLabel: {
    fontSize: 12,
    color: '#60646C',
  },
  summaryValue: {
    fontSize: 15,
    fontWeight: '700',
  },
  trendCard: {
    backgroundColor: '#F9FAFB',
    borderRadius: Spacing.two,
    padding: Spacing.three,
    gap: Spacing.two,
  },
  cardTitle: {
    fontSize: 15,
    fontWeight: '600',
    marginBottom: Spacing.two,
  },
  trendRow: {
    flexDirection: 'row',
    gap: 3,
    alignItems: 'flex-end',
    height: 100,
    paddingVertical: Spacing.two,
  },
  trendCol: {
    flex: 1,
    alignItems: 'center',
    gap: 4,
    height: '100%',
    justifyContent: 'flex-end',
  },
  trendBarWrap: {
    width: '100%',
    flex: 1,
    backgroundColor: '#E0E1E6',
    borderRadius: 3,
    alignItems: 'flex-end',
    justifyContent: 'flex-end',
    overflow: 'hidden',
  },
  trendBar: {
    width: '100%',
    borderRadius: 3,
  },
  trendMonthLabel: {
    fontSize: 9,
    color: '#60646C',
    textAlign: 'center',
  },
  legendRow: {
    flexDirection: 'row',
    gap: Spacing.three,
    marginTop: Spacing.one,
  },
  legendItem: {
    flexDirection: 'row',
    gap: Spacing.one,
    alignItems: 'center',
  },
  legendDot: {
    width: 10,
    height: 10,
    borderRadius: 5,
  },
  legendText: {
    fontSize: 11,
    color: '#60646C',
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: Spacing.two,
  },
  catIcon: {
    fontSize: 20,
    width: 28,
    textAlign: 'center',
  },
  catMeta: {
    flex: 1,
    gap: 4,
  },
  catHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  catLabel: {
    fontSize: 14,
    fontWeight: '500',
  },
  catAmount: {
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
  catPct: {
    fontSize: 11,
    color: '#60646C',
  },
  emptyMessage: {
    textAlign: 'center',
    color: '#60646C',
    padding: Spacing.four,
  },
});
