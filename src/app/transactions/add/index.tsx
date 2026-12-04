import { Pressable, Keyboard, StyleSheet, ScrollView, TextInput } from 'react-native';
import { useState, useEffect } from 'react';
import { useLocalSearchParams, useNavigation, router } from 'expo-router';

import { ThemedText } from '@/components/themed-text';
import { ThemedView } from '@/components/themed-view';
import { useToast } from '@/components/toast';
import { CATEGORIES, Transaction, formatMoney, validateAmount, validateNote, MAX_NOTE_LENGTH } from '@/lib/store';
import { useTransactions } from '@/hooks/useTransactions';
import { BottomTabInset, MaxContentWidth, Spacing } from '@/constants/theme';
import { useColorScheme } from '@/hooks/use-color-scheme';

export default function TransactionAddScreen() {
  const colorScheme = useColorScheme();
  const scheme = colorScheme === 'dark' ? '#1a1a1a' : '#ffffff';
  const { id } = useLocalSearchParams();
  const {
    addTransaction,
    updateTransaction,
    refresh,
    loading,
    categories,
  } = useTransactions();
  const navigation = useNavigation();
  const toast = useToast();

  const activeCategories = categories.length > 0 ? categories : CATEGORIES;
  const firstCatId = activeCategories[0]?.id ?? 'other';

  useEffect(() => {
    navigation.setOptions({
      headerStyle: { backgroundColor: scheme },
      headerTintColor: scheme === '#1a1a1a' ? '#ffffff' : '#000000',
      headerBackTitle: 'Back',
    });
  }, [navigation, scheme]);

  const isEdit = !!id;
  const [type, setType] = useState<Transaction['type']>('expense');
  const [amount, setAmount] = useState<string>('');
  const [category, setCategory] = useState<string>(firstCatId);
  const [date, setDate] = useState<string>(new Date().toISOString().split('T')[0]);
  const [note, setNote] = useState<string>('');
  const [errors, setErrors] = useState<{ amount?: string; category?: string; note?: string }>({});

  const handleSubmit = async () => {
    Keyboard.dismiss();

    const amtErr = validateAmount(amount);
    const catErr = !category ? 'Category is required' : undefined;
    const noteErr = validateNote(note);

    const newErrors: typeof errors = {};
    if (amtErr) newErrors.amount = amtErr;
    if (catErr) newErrors.category = catErr;
    if (noteErr) newErrors.note = noteErr;
    setErrors(newErrors);

    if (Object.keys(newErrors).length > 0) return;

    const data: Omit<Transaction, 'id'> = {
      type,
      amount: Number(amount),
      category,
      date,
      note: note.trim() || undefined,
    };

    try {
      if (isEdit) {
        await updateTransaction(String(id), data);
        toast.show('Transaction updated', 'success');
      } else {
        await addTransaction(data);
        toast.show('Transaction added', 'success');
      }
      setAmount('');
      setType('expense');
      setCategory(firstCatId);
      setNote('');
      setDate(new Date().toISOString().split('T')[0]);
      await refresh();
      router.back();
    } catch {
      toast.show('Failed to save transaction. Please try again.');
    }
  };

  const formattedAmount = amount ? formatMoney(Number(amount) || 0) : '৳0.00';

  return (
    <ThemedView style={styles.container}>
      <ThemedView style={styles.header}>
        <ThemedText type="title">{isEdit ? 'Edit transaction' : 'Add transaction'}</ThemedText>
      </ThemedView>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        keyboardShouldPersistTaps="handled"
        showsVerticalScrollIndicator={false}
      >
        {/* Type selector */}
        <ThemedView style={styles.section}>
          <ThemedText style={styles.sectionTitle}>Type</ThemedText>
          <ThemedView style={styles.typeRow}>
            {(['income', 'expense'] as Transaction['type'][]).map((t) => (
              <ThemedView
                key={t}
                style={[
                  styles.typeButton,
                  type === t && styles.typeButtonActive,
                  {
                    backgroundColor: type === t ? (t === 'income' ? '#E3F2FD' : '#FFEBEE') : '#F3F4F6',
                  },
                ]}
              >
                <Pressable style={{ flex: 1, alignItems: 'center' }} onPress={() => setType(t)}>
                  <ThemedText
                    style={[
                      styles.typeButtonText,
                      type === t && { color: t === 'income' ? '#1976D2' : '#C62828' },
                    ]}
                  >
                    {t === 'income' ? 'Income' : 'Expense'}
                  </ThemedText>
                </Pressable>
              </ThemedView>
            ))}
          </ThemedView>
        </ThemedView>

        {/* Amount */}
        <ThemedView style={styles.section}>
          <ThemedText style={styles.sectionTitle}>Amount</ThemedText>
          <ThemedView style={styles.amountRow}>
            <ThemedText style={styles.currencySymbol}>৳</ThemedText>
            <TextInput
              style={[
                styles.amountInput,
                { color: scheme === '#1a1a1a' ? '#ffffff' : '#000000' },
              ]}
              value={amount}
              onChangeText={setAmount}
              keyboardType="numeric"
              placeholder="0.00"
              placeholderTextColor="#9E9E9E"
            />
          </ThemedView>
          {errors.amount && <ThemedText style={styles.error}>{errors.amount}</ThemedText>}
          <ThemedText style={styles.previewText}>{formattedAmount}</ThemedText>
        </ThemedView>

        {/* Category */}
        <ThemedView style={styles.section}>
          <ThemedText style={styles.sectionTitle}>
            Category
            <Pressable onPress={() => router.push('/categories')} hitSlop={8}>
              <ThemedText style={styles.manageLink}> manage</ThemedText>
            </Pressable>
          </ThemedText>
          <ScrollView
            horizontal
            showsHorizontalScrollIndicator={false}
            contentContainerStyle={styles.categoryScroll}
          >
            {activeCategories.map((cat) => (
              <Pressable
                key={cat.id}
                style={[
                  styles.categoryChip,
                  category === cat.id && styles.categoryChipActive,
                  {
                    backgroundColor: category === cat.id ? (type === 'income' ? '#E3F2FD' : '#FFEBEE') : '#F3F4F6',
                  },
                ]}
                onPress={() => setCategory(cat.id)}
              >
                <ThemedText
                  style={[
                    styles.categoryChipText,
                    category === cat.id && { color: type === 'income' ? '#1976D2' : '#C62828' },
                  ]}
                >
                  {cat.icon} {cat.label}
                </ThemedText>
              </Pressable>
            ))}
          </ScrollView>
          {errors.category && <ThemedText style={styles.error}>{errors.category}</ThemedText>}
        </ThemedView>

        {/* Date */}
        <ThemedView style={styles.section}>
          <ThemedText style={styles.sectionTitle}>Date</ThemedText>
          <Pressable style={styles.dateRow} onPress={() => setDate(new Date().toISOString().split('T')[0])}>
            <ThemedText>{date}</ThemedText>
          </Pressable>
        </ThemedView>

        {/* Note */}
        <ThemedView style={styles.section}>
          <ThemedText style={styles.sectionTitle}>Note (optional, max {MAX_NOTE_LENGTH})</ThemedText>
          <TextInput
            style={[
              styles.noteInput,
              { color: scheme === '#1a1a1a' ? '#ffffff' : '#000000' },
            ]}
            value={note}
            onChangeText={setNote}
            numberOfLines={3}
            multiline
            maxLength={MAX_NOTE_LENGTH + 10}
            placeholder="Optional note"
            placeholderTextColor="#9E9E9E"
          />
          {errors.note && <ThemedText style={styles.error}>{errors.note}</ThemedText>}
        </ThemedView>

        {/* Actions */}
        <ThemedView style={styles.actions}>
          <Pressable
            style={[styles.cancelButton, { backgroundColor: '#F3F4F6' }]}
            onPress={() => router.back()}
          >
            <ThemedText style={styles.cancelText}>Cancel</ThemedText>
          </Pressable>
          <Pressable
            style={[
              styles.submitButton,
              { backgroundColor: type === 'income' ? '#1976D2' : '#C62828' },
            ]}
            onPress={handleSubmit}
            disabled={loading}
          >
            <ThemedText style={styles.submitText}>
              {loading ? 'Saving...' : isEdit ? 'Update' : 'Save'}
            </ThemedText>
          </Pressable>
        </ThemedView>
      </ScrollView>
    </ThemedView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
  },
  header: {
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.three,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: '#E0E1E6',
  },
  scrollContent: {
    paddingHorizontal: Spacing.four,
    paddingTop: Spacing.four,
    paddingBottom: BottomTabInset + Spacing.three,
    gap: Spacing.four,
  },
  section: {
    marginBottom: Spacing.four,
  },
  sectionTitle: {
    fontWeight: '600',
    fontSize: 14,
    marginBottom: Spacing.two,
    color: '#000000',
  },
  manageLink: {
    color: '#1976D2',
    fontWeight: '400',
    fontSize: 12,
    marginLeft: 6,
  },
  typeRow: {
    flexDirection: 'row',
    gap: Spacing.two,
  },
  typeButton: {
    flex: 1,
    paddingVertical: Spacing.three,
    borderRadius: Spacing.three,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: '#D1D5DB',
  },
  typeButtonActive: {
    borderWidth: 0,
  },
  typeButtonText: {
    fontSize: 16,
  },
  amountRow: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  currencySymbol: {
    fontSize: 28,
    fontWeight: '600',
    marginRight: Spacing.two,
    color: '#000000',
  },
  amountInput: {
    flex: 1,
    fontSize: 28,
    fontWeight: '600',
    paddingVertical: Spacing.two,
    color: '#000000',
  },
  error: {
    color: '#C62828',
    fontSize: 12,
    marginTop: 4,
  },
  previewText: {
    fontSize: 14,
    color: '#60646C',
    marginTop: Spacing.one,
  },
  categoryScroll: {
    gap: Spacing.two,
  },
  categoryChip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: Spacing.one,
    paddingHorizontal: Spacing.three,
    paddingVertical: Spacing.two,
    borderRadius: Spacing.three,
    borderWidth: 1,
    borderColor: '#D1D5DB',
  },
  categoryChipActive: {
    borderWidth: 0,
  },
  categoryChipText: {
    fontSize: 14,
  },
  dateRow: {
    paddingVertical: Spacing.three,
    paddingHorizontal: Spacing.three,
    borderRadius: Spacing.three,
    borderWidth: 1,
    borderColor: '#D1D5DB',
    fontSize: 16,
  },
  noteInput: {
    paddingVertical: Spacing.three,
    paddingHorizontal: Spacing.three,
    borderRadius: Spacing.three,
    borderWidth: 1,
    borderColor: '#D1D5DB',
    fontSize: 16,
    minHeight: 48,
  },
  actions: {
    flexDirection: 'row',
    gap: Spacing.three,
    marginTop: Spacing.five,
    paddingBottom: Spacing.two,
  },
  cancelButton: {
    flex: 1,
    paddingVertical: Spacing.three,
    borderRadius: Spacing.three,
    alignItems: 'center',
  },
  cancelText: {
    fontSize: 16,
    fontWeight: '600',
  },
  submitButton: {
    flex: 1,
    paddingVertical: Spacing.three,
    borderRadius: Spacing.three,
    alignItems: 'center',
  },
  submitText: {
    fontSize: 16,
    fontWeight: '700',
    color: '#ffffff',
  },
});
