import { StyleSheet, View } from 'react-native';
import { Pressable } from 'react-native-gesture-handler';

import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { Spacing, MaxContentWidth } from '@/constants/theme';
import { Transaction, formatMoney, CATEGORIES } from '@/lib/store';

interface TransactionCardProps {
  transaction: Transaction;
  onPress?: () => void;
  onDelete?: () => void;
}

export function TransactionCard({ transaction, onPress, onDelete }: TransactionCardProps) {
  const isIncome = transaction.type === 'income';
  const category = CATEGORIES.find((c) => c.id === transaction.category);
  const categoryLabel = category?.label ?? transaction.category;
  const categoryIcon = category?.icon ?? '📦';

  return (
    <View style={styles.card}>
      <Pressable
        onPress={onPress}
        style={styles.content}
        android_ripple={{ color: '#0000001A' }}
      >
        <ThemedView style={styles.left}>
          <ThemedView style={styles.iconContainer} type="backgroundElement">
            <ThemedText style={styles.iconText}>{categoryIcon}</ThemedText>
          </ThemedView>
          <ThemedView style={styles.details}>
            <ThemedText style={[styles.name, { color: isIncome ? '#00C853' : '#FF4444' }]}>
              {categoryLabel}
            </ThemedText>
            {transaction.note && (
              <ThemedText type="small" style={styles.note} numberOfLines={1}>
                {transaction.note}
              </ThemedText>
            )}
          </ThemedView>
        </ThemedView>
        <ThemedView style={styles.right}>
          <ThemedText
            style={[
              styles.amount,
              { color: isIncome ? '#00C853' : '#FF4444' },
            ]}
          >
            {isIncome ? '+' : '-'}{formatMoney(transaction.amount)}
          </ThemedText>
          <ThemedText type="small" style={styles.date}>
            {formatDate(transaction.date)}
          </ThemedText>
        </ThemedView>
      </Pressable>
      {onDelete && (
        <Pressable
          onPress={onDelete}
          style={styles.deleteBtn}
          hitSlop={8}
          accessibilityLabel="Delete transaction"
        >
          <ThemedText style={styles.deleteIcon}>🗑</ThemedText>
        </Pressable>
      )}
    </View>
  );
}

function formatDate(iso: string): string {
  const d = new Date(iso);
  return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: '2-digit' });
}

const styles = StyleSheet.create({
  card: {
    maxWidth: MaxContentWidth,
    alignSelf: 'center',
    width: '100%',
    backgroundColor: '#fff',
    borderRadius: Spacing.two,
    marginBottom: Spacing.two,
    overflow: 'hidden',
  },
  content: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.three,
  },
  left: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: Spacing.three,
    flex: 1,
    minWidth: 0,
  },
  iconContainer: {
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: '#F0F0F3',
    alignItems: 'center',
    justifyContent: 'center',
  },
  iconText: {
    fontSize: 18,
  },
  details: {
    gap: 2,
    minWidth: 0,
  },
  name: {
    fontWeight: '600',
    fontSize: 16,
  },
  note: {
    fontSize: 13,
    color: '#60646C',
  },
  right: {
    alignItems: 'flex-end',
    gap: 2,
  },
  amount: {
    fontWeight: '700',
    fontSize: 16,
  },
  date: {
    fontSize: 12,
    color: '#60646C',
  },
  deleteBtn: {
    position: 'absolute',
    right: Spacing.two,
    top: Spacing.two,
  },
  deleteIcon: {
    fontSize: 14,
  },
});
