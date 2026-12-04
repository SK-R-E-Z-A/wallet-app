import AsyncStorage from '@react-native-async-storage/async-storage';
import { createContext, useContext, useEffect, useState } from 'react';

export type TransactionType = 'income' | 'expense';

export interface Category {
  id: string;
  label: string;
  icon: string;
}

export interface Transaction {
  id: string;
  type: TransactionType;
  amount: number;
  category: string;
  date: string;
  note?: string;
}

export interface Budget {
  categoryId: string;
  monthlyLimit: number;
}

export const DEFAULT_CATEGORIES: Category[] = [
  { id: 'food', label: 'Food', icon: '🍽️' },
  { id: 'transport', label: 'Transport', icon: '🚗' },
  { id: 'shopping', label: 'Shopping', icon: '🛍️' },
  { id: 'entertainment', label: 'Entertainment', icon: '🎮' },
  { id: 'bills', label: 'Bills', icon: '💡' },
  { id: 'health', label: 'Health', icon: '🏥' },
  { id: 'salary', label: 'Salary', icon: '💰' },
  { id: 'other', label: 'Other', icon: '📦' },
];

// Keep backward-compatible export
export const CATEGORIES = DEFAULT_CATEGORIES;

const STORAGE_KEY = '@walletapp:transactions';
const CATEGORY_KEY = '@walletapp:categories';
const BUDGET_KEY = '@walletapp:budgets';

export async function loadStore(): Promise<Transaction[]> {
  try {
    const raw = await AsyncStorage.getItem(STORAGE_KEY);
    return raw ? (JSON.parse(raw) as Transaction[]) : [];
  } catch {
    return [];
  }
}

export async function saveStore(transactions: Transaction[]) {
  try {
    await AsyncStorage.setItem(STORAGE_KEY, JSON.stringify(transactions));
  } catch {
    // Silently fail — data preserved in memory; next load attempts storage again
  }
}

// --- Category persistence ---

export async function loadCategories(): Promise<Category[]> {
  try {
    const raw = await AsyncStorage.getItem(CATEGORY_KEY);
    return raw ? (JSON.parse(raw) as Category[]) : DEFAULT_CATEGORIES;
  } catch {
    return DEFAULT_CATEGORIES;
  }
}

export async function saveCategories(categories: Category[]) {
  try {
    await AsyncStorage.setItem(CATEGORY_KEY, JSON.stringify(categories));
  } catch {}
}

// --- Budget persistence ---

export async function loadBudgets(): Promise<Budget[]> {
  try {
    const raw = await AsyncStorage.getItem(BUDGET_KEY);
    return raw ? (JSON.parse(raw) as Budget[]) : [];
  } catch {
    return [];
  }
}

export async function saveBudgets(budgets: Budget[]) {
  try {
    await AsyncStorage.setItem(BUDGET_KEY, JSON.stringify(budgets));
  } catch {}
}

// --- Validation helpers ---

export function validateAmount(value: string): string | null {
  if (!value.trim()) return 'Amount is required';
  const n = Number(value);
  if (!Number.isFinite(n)) return 'Amount must be a valid number';
  if (n <= 0) return 'Amount must be positive';
  return null;
}

export const MAX_NOTE_LENGTH = 200;

export function validateNote(value: string): string | null {
  if (value.length > MAX_NOTE_LENGTH) return `Note must be at most ${MAX_NOTE_LENGTH} characters`;
  return null;
}

// --- CSV builder ---

export function buildCsv(
  transactions: Transaction[],
  categories: Category[],
): string {
  const header = 'type,amount,category,date,note\n';
  const catLabel = (id: string) => categories.find((c) => c.id === id)?.label ?? id;
  const rows = transactions
    .map((t) => {
      const note = t.note ? `"${t.note.replace(/"/g, '""')}"` : '';
      return [t.type, t.amount, catLabel(t.category), t.date, note].join(',');
    })
    .join('\n');
  return header + (rows ? rows + '\n' : '');
}

// --- Monthly / yearly summary helpers ---

export function getMonthlySummary(
  transactions: Transaction[],
  year: number,
  month: number,
) {
  const monthly = transactions.filter(
    (t) => new Date(t.date).getFullYear() === year && new Date(t.date).getMonth() === month,
  );
  const income = monthly.filter((t) => t.type === 'income').reduce((s, t) => s + t.amount, 0);
  const expense = monthly.filter((t) => t.type === 'expense').reduce((s, t) => s + t.amount, 0);
  return { monthly, income, expense, total: income - expense };
}

export function getYearlySummary(
  transactions: Transaction[],
  year: number,
) {
  const yearly = transactions.filter((t) => new Date(t.date).getFullYear() === year);
  const income = yearly.filter((t) => t.type === 'income').reduce((s, t) => s + t.amount, 0);
  const expense = yearly.filter((t) => t.type === 'expense').reduce((s, t) => s + t.amount, 0);
  return { yearly, income, expense, total: income - expense };
}

export function getCategoryBreakdown(
  transactions: Transaction[],
  categories: Category[],
): { id: string; label: string; icon: string; amount: number; pct: number }[] {
  const totals: Record<string, number> = {};
  for (const t of transactions) {
    if (t.type === 'expense') {
      totals[t.category] = (totals[t.category] ?? 0) + t.amount;
    }
  }
  const grand = Object.values(totals).reduce((s, v) => s + v, 0);
  return Object.entries(totals)
    .sort(([, a], [, b]) => b - a)
    .map(([id, amount]) => {
      const cat = categories.find((c) => c.id === id);
      return {
        id,
        label: cat?.label ?? id,
        icon: cat?.icon ?? '📦',
        amount,
        pct: grand > 0 ? amount / grand : 0,
      };
    });
}

// --- React hook API ---

interface StoreContextValue {
  transactions: Transaction[];
  addTransaction: (t: Omit<Transaction, 'id'>) => Promise<void>;
  updateTransaction: (id: string, t: Partial<Transaction>) => Promise<void>;
  deleteTransaction: (id: string) => Promise<void>;
  refresh: () => Promise<void>;
}

const StoreContext = createContext<StoreContextValue | undefined>(undefined);

function persist(transactions: Transaction[]) {
  AsyncStorage.setItem(STORAGE_KEY, JSON.stringify(transactions)).catch(() => {});
}

export function useTransactions() {
  const ctx = useContext(StoreContext);
  if (!ctx) throw new Error('useTransactions must be used within a StoreProvider');
  return ctx;
}

export function formatMoney(amount: number): string {
  const abs = Math.abs(amount);
  const formatted = abs.toLocaleString('en-BD', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
  return `৳${formatted}`;
}

export function formatMoneySigned(amount: number): string {
  const signed = amount >= 0 ? `+${formatMoney(amount)}` : formatMoney(amount);
  return signed;
}
