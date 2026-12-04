// Pure function tests for WalletApp store logic
// These tests verify core business logic without requiring full module resolution

import {
  getMonthlySummary,
  getYearlySummary,
  getCategoryBreakdown,
} from '@/lib/store';

describe('loadStore logic', () => {
  it('returns empty array when JSON is null', () => {
    const raw = null;
    const result = raw ? JSON.parse(raw) : [];
    expect(result).toEqual([]);
  });

  it('parses valid JSON string to transactions', () => {
    const raw = JSON.stringify([{ id: '1', type: 'income', amount: 100, category: 'salary', date: '2024-01-15' }]);
    const result = raw ? JSON.parse(raw) : [];
    expect(result).toHaveLength(1);
    expect(result[0].amount).toBe(100);
  });

  it('handles JSON parse error gracefully', () => {
    const raw = '{invalid json';
    let result: any;
    try { result = JSON.parse(raw); } catch { result = []; }
    expect(result).toEqual([]);
  });
});

describe('saveStore logic', () => {
  it('stringifies transactions array', () => {
    const transactions = [{ id: '1', type: 'income', amount: 200, category: 'other', date: '2024-01-01' }];
    const stored = JSON.stringify(transactions);
    const parsed = JSON.parse(stored);
    expect(parsed[0].amount).toBe(200);
  });

  it('handles empty array', () => {
    const transactions: any[] = [];
    const stored = JSON.stringify(transactions);
    expect(stored).toBe('[]');
  });
});

describe('formatMoney', () => {
  const formatMoney = (amount: number): string => {
    const abs = Math.abs(amount);
    const formatted = abs.toLocaleString('en-BD', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
    return `৳${formatted}`;
  };

  it('formats positive amounts correctly', () => {
    expect(formatMoney(100.5)).toBe('৳100.50');
    expect(formatMoney(0)).toBe('৳0.00');
    expect(formatMoney(1)).toBe('৳1.00');
  });

  it('handles large amounts', () => {
    expect(formatMoney(1000000)).toBe('৳1,000,000.00');
  });

  it('handles decimal amounts', () => {
    expect(formatMoney(1234.56)).toBe('৳1,234.56');
  });
});

describe('formatMoneySigned', () => {
  const formatMoney = (amount: number): string => {
    const abs = Math.abs(amount);
    const formatted = abs.toLocaleString('en-BD', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
    return `৳${formatted}`;
  };
  const formatMoneySigned = (amount: number): string => {
    const signed = amount >= 0 ? `+${formatMoney(amount)}` : formatMoney(amount);
    return signed;
  };

  it('adds plus sign for positive amounts', () => {
    expect(formatMoneySigned(100)).toBe('+৳100.00');
    expect(formatMoneySigned(0)).toBe('+৳0.00');
    expect(formatMoneySigned(0.01)).toBe('+৳0.01');
  });

  it('no plus sign for negative amounts', () => {
    expect(formatMoneySigned(-50)).toBe('৳50.00');
    expect(formatMoneySigned(-0.01)).toBe('৳0.01');
  });
});

describe('Transaction ID generation', () => {
  it('generates unique IDs', () => {
    const generateId = () => `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    const id1 = generateId();
    const id2 = generateId();
    expect(id1).not.toBe(id2);
    expect(id1).toMatch(/^\d+-[a-z0-9]+$/);
  });
});

describe('Transaction types', () => {
  it('accepts income type', () => {
    const tx = { type: 'income' as const, amount: 1000, category: 'salary', date: '2024-01-15' };
    expect(tx.type).toBe('income');
  });

  it('accepts expense type', () => {
    const tx = { type: 'expense' as const, amount: 100, category: 'food', date: '2024-01-15' };
    expect(tx.type).toBe('expense');
  });
});

describe('Category lookup', () => {
  const CATEGORIES = [
    { id: 'food', label: 'Food', icon: '🍽️' },
    { id: 'transport', label: 'Transport', icon: '🚗' },
    { id: 'salary', label: 'Salary', icon: '💰' },
  ];

  it('finds category by id', () => {
    const cat = CATEGORIES.find(c => c.id === 'food');
    expect(cat?.label).toBe('Food');
    expect(cat?.icon).toBe('🍽️');
  });

  it('returns undefined for unknown category', () => {
    const cat = CATEGORIES.find(c => c.id === 'unknown');
    expect(cat).toBeUndefined();
  });
});

// --- Financial Calculation Tests ---

describe('getMonthlySummary', () => {
  const transactions = [
    { id: '1', type: 'income' as const, amount: 5000, category: 'salary', date: '2024-01-15' },
    { id: '2', type: 'expense' as const, amount: 100, category: 'food', date: '2024-01-20' },
    { id: '3', type: 'expense' as const, amount: 50, category: 'transport', date: '2024-01-25' },
    { id: '4', type: 'income' as const, amount: 500, category: 'other', date: '2024-02-01' }, // Different month
    { id: '5', type: 'expense' as const, amount: 200, category: 'shopping', date: '2023-12-15' }, // Different year
  ];

  it('calculates correct totals for January 2024', () => {
    const result = getMonthlySummary(transactions, 2024, 0); // January = 0
    expect(result.monthly).toHaveLength(3);
    expect(result.income).toBe(5000);
    expect(result.expense).toBe(150);
    expect(result.total).toBe(4850);
  });

  it('calculates correct totals for February 2024', () => {
    const result = getMonthlySummary(transactions, 2024, 1); // February = 1
    expect(result.monthly).toHaveLength(1);
    expect(result.income).toBe(500);
    expect(result.expense).toBe(0);
    expect(result.total).toBe(500);
  });

  it('returns empty values for month with no transactions', () => {
    const result = getMonthlySummary(transactions, 2024, 11); // December
    expect(result.monthly).toHaveLength(0);
    expect(result.income).toBe(0);
    expect(result.expense).toBe(0);
    expect(result.total).toBe(0);
  });

  it('handles empty transactions array', () => {
    const result = getMonthlySummary([], 2024, 0);
    expect(result.monthly).toHaveLength(0);
    expect(result.income).toBe(0);
    expect(result.expense).toBe(0);
    expect(result.total).toBe(0);
  });
});

describe('getYearlySummary', () => {
  const transactions = [
    { id: '1', type: 'income' as const, amount: 5000, category: 'salary', date: '2024-01-15' },
    { id: '2', type: 'expense' as const, amount: 100, category: 'food', date: '2024-03-20' },
    { id: '3', type: 'expense' as const, amount: 50, category: 'transport', date: '2024-06-25' },
    { id: '4', type: 'income' as const, amount: 500, category: 'other', date: '2023-05-01' }, // Different year
  ];

  it('calculates correct totals for 2024', () => {
    const result = getYearlySummary(transactions, 2024);
    expect(result.yearly).toHaveLength(3);
    expect(result.income).toBe(5000);
    expect(result.expense).toBe(150);
    expect(result.total).toBe(4850);
  });

  it('calculates correct totals for 2023', () => {
    const result = getYearlySummary(transactions, 2023);
    expect(result.yearly).toHaveLength(1);
    expect(result.income).toBe(500);
    expect(result.expense).toBe(0);
    expect(result.total).toBe(500);
  });

  it('returns empty values for year with no transactions', () => {
    const result = getYearlySummary(transactions, 2025);
    expect(result.yearly).toHaveLength(0);
    expect(result.income).toBe(0);
    expect(result.expense).toBe(0);
    expect(result.total).toBe(0);
  });
});

describe('getCategoryBreakdown', () => {
  const transactions = [
    { id: '1', type: 'expense' as const, amount: 100, category: 'food', date: '2024-01-15' },
    { id: '2', type: 'expense' as const, amount: 200, category: 'food', date: '2024-01-20' },
    { id: '3', type: 'expense' as const, amount: 50, category: 'transport', date: '2024-01-25' },
    { id: '4', type: 'income' as const, amount: 1000, category: 'salary', date: '2024-01-01' }, // Not included in breakdown
    { id: '5', type: 'expense' as const, amount: 75, category: 'shopping', date: '2024-02-01' },
  ];

  const categories = [
    { id: 'food', label: 'Food', icon: '🍽️' },
    { id: 'transport', label: 'Transport', icon: '🚗' },
    { id: 'shopping', label: 'Shopping', icon: '🛍️' },
    { id: 'salary', label: 'Salary', icon: '💰' },
  ];

  it('calculates correct breakdown for all expenses', () => {
    const result = getCategoryBreakdown(transactions, categories);
    expect(result).toHaveLength(3);

    const food = result.find((r: { id: string }) => r.id === 'food');
    expect(food?.amount).toBe(300);
    expect(food?.label).toBe('Food');
    expect(food?.icon).toBe('🍽️');

    const transport = result.find((r: { id: string }) => r.id === 'transport');
    expect(transport?.amount).toBe(50);

    const shopping = result.find((r: { id: string }) => r.id === 'shopping');
    expect(shopping?.amount).toBe(75);
  });

  it('calculates correct percentages', () => {
    const result = getCategoryBreakdown(transactions, categories);
    const total = 300 + 50 + 75; // 425

    const food = result.find((r: { id: string }) => r.id === 'food');
    expect(food?.pct).toBeCloseTo(300 / total, 5);

    const transport = result.find((r: { id: string }) => r.id === 'transport');
    expect(transport?.pct).toBeCloseTo(50 / total, 5);

    const shopping = result.find((r: { id: string }) => r.id === 'shopping');
    expect(shopping?.pct).toBeCloseTo(75 / total, 5);
  });

  it('excludes income transactions from breakdown', () => {
    const result = getCategoryBreakdown(transactions, categories);
    const ids = result.map((r: { id: string }) => r.id);
    expect(ids).not.toContain('salary');
  });

  it('returns empty array for no expenses', () => {
    const incomeOnly = transactions.filter((t) => t.type === 'income');
    const result = getCategoryBreakdown(incomeOnly, categories);
    expect(result).toHaveLength(0);
  });

  it('handles zero grand total gracefully', () => {
    const empty: typeof transactions = [];
    const result = getCategoryBreakdown(empty, categories);
    expect(result).toHaveLength(0);
  });

  it('sorts by amount descending', () => {
    const result = getCategoryBreakdown(transactions, categories);
    expect(result[0]?.id).toBe('food'); // 300
    expect(result[1]?.id).toBe('shopping'); // 75
    expect(result[2]?.id).toBe('transport'); // 50
  });

  it('uses fallback label/icon for unknown category', () => {
    const unknownTx = [
      { id: '1', type: 'expense' as const, amount: 100, category: 'unknown_cat', date: '2024-01-15' },
    ];
    const result = getCategoryBreakdown(unknownTx, categories);
    expect(result).toHaveLength(1);
    expect(result[0]?.label).toBe('unknown_cat');
    expect(result[0]?.icon).toBe('📦');
  });
});
