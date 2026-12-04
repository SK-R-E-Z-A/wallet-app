import { createContext, useContext, useEffect, useState } from 'react';

import {
  loadStore,
  saveStore,
  loadCategories,
  saveCategories,
  loadBudgets,
  saveBudgets,
  Transaction,
  Category,
  Budget,
} from '@/lib/store';

interface TransactionsContextValue {
  transactions: Transaction[];
  categories: Category[];
  budgets: Budget[];
  addTransaction: (t: Omit<Transaction, 'id'>) => Promise<void>;
  updateTransaction: (id: string, t: Partial<Transaction>) => Promise<void>;
  deleteTransaction: (id: string) => Promise<void>;
  refresh: () => Promise<void>;
  loading: boolean;
  error: string | null;
  addCategory: (cat: Category) => Promise<void>;
  updateCategory: (id: string, cat: Partial<Category>) => Promise<void>;
  deleteCategory: (id: string) => Promise<void>;
  setBudget: (categoryId: string, limit: number) => Promise<void>;
  exportCsv: (filter?: { category?: string; startDate?: string; endDate?: string }) => Promise<string | null>;
}

const TransactionsContext = createContext<TransactionsContextValue | undefined>(undefined);

export function TransactionsProvider({ children }: { children: React.ReactNode }) {
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [budgets, setBudgets] = useState<Budget[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const refresh = async () => {
    setLoading(true);
    setError(null);
    try {
      const loaded = await loadStore();
      const cats = await loadCategories();
      const budgs = await loadBudgets();
      setTransactions(loaded);
      setCategories(cats);
      setBudgets(budgs);
    } catch (err) {
      setError('Failed to load data');
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    refresh();
  }, []);

  const addTransaction = async (t: Omit<Transaction, 'id'>) => {
    try {
      const newTransaction: Transaction = {
        ...t,
        id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
      };
      const next = [...transactions, newTransaction];
      await saveStore(next);
      setTransactions(next);
    } catch (err) {
      setError('Failed to add transaction');
      throw err;
    }
  };

  const updateTransaction = async (id: string, t: Partial<Transaction>) => {
    try {
      const next = transactions.map((tx) =>
        tx.id === id ? { ...tx, ...t } : tx
      );
      await saveStore(next);
      setTransactions(next);
    } catch (err) {
      setError('Failed to update transaction');
      throw err;
    }
  };

  const deleteTransaction = async (id: string) => {
    try {
      const next = transactions.filter((tx) => tx.id !== id);
      await saveStore(next);
      setTransactions(next);
    } catch (err) {
      setError('Failed to delete transaction');
      throw err;
    }
  };

  const addCategory = async (cat: Category) => {
    try {
      const next = [...categories, cat];
      setCategories(next);
      await saveCategories(next);
    } catch (err) {
      setError('Failed to add category');
      throw err;
    }
  };

  const updateCategory = async (id: string, cat: Partial<Category>) => {
    try {
      const next = categories.map((c) =>
        c.id === id ? { ...c, ...cat } : c
      );
      setCategories(next);
      await saveCategories(next);
    } catch (err) {
      setError('Failed to update category');
      throw err;
    }
  };

  const deleteCategory = async (id: string) => {
    if (transactions.some((t) => t.category === id)) {
      setError('Cannot delete category with transactions');
      throw new Error('Cannot delete category with transactions');
    }
    try {
      const next = categories.filter((c) => c.id !== id);
      setCategories(next);
      await saveCategories(next);
    } catch (err) {
      setError('Failed to delete category');
      throw err;
    }
  };

  const setBudget = async (categoryId: string, limit: number) => {
    try {
      let next: Budget[];
      const existingIndex = budgets.findIndex((b) => b.categoryId === categoryId);
      if (existingIndex >= 0) {
        next = [...budgets];
        next[existingIndex] = { categoryId, monthlyLimit: limit };
      } else {
        next = [...budgets, { categoryId, monthlyLimit: limit }];
      }
      setBudgets(next);
      await saveBudgets(next);
    } catch (err) {
      setError('Failed to set budget');
      throw err;
    }
  };

  const exportCsv = async (filter?: { category?: string; startDate?: string; endDate?: string }) => {
    try {
      let filtered = transactions;
      if (filter?.category) {
        filtered = filtered.filter((t) => t.category === filter.category);
      }
      if (filter?.startDate) {
        filtered = filtered.filter((t) => t.date >= filter.startDate);
      }
      if (filter?.endDate) {
        filtered = filtered.filter((t) => t.date <= filter.endDate);
      }
      const csv = buildCsv(filtered, categories);
      return csv;
    } catch (err) {
      setError('Failed to export CSV');
      throw err;
    }
  };

  return (
    <TransactionsContext.Provider
      value={{
        transactions,
        categories,
        budgets,
        addTransaction,
        updateTransaction,
        deleteTransaction,
        refresh,
        loading,
        error,
        addCategory,
        updateCategory,
        deleteCategory,
        setBudget,
        exportCsv,
      }}
    >
      {children}
    </TransactionsContext.Provider>
  );
}

export function useTransactions() {
  const ctx = useContext(TransactionsContext);
  if (!ctx) throw new Error('useTransactions must be used within a TransactionsProvider');
  return ctx;
}

function buildCsv(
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
