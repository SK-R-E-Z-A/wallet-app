# WalletApp Expense Tracker Implementation Plan

## Project Overview
The WalletApp is an Expo/React Native application using Expo Router for file-based navigation. Current structure includes:
- Home screen (index.tsx)
- Explore screen (explore.tsx)
- Tab-based navigation via app-tabs.tsx
- Theme system with light/dark mode support
- Reusable UI components (ThemedText, ThemedView, HintRow, etc.)

## Expense Tracker Features to Implement
1. Expense listing screen
2. Add expense form
3. Expense detail view
4. Category management
5. Basic statistics/summary

## Implementation Approach
Following the ponytail principle (minimum viable solution):
1. Reuse existing patterns and components
2. Minimal new dependencies
3. Extend current navigation structure
4. Use AsyncStorage for local persistence (expo-async-storage already available via expo package)
5. Follow existing code style and patterns

## Proposed File Structure
```
src/
├── app/
│   ├── _layout.tsx
│   ├── index.tsx (Home)
│   ├── explore.tsx
│   └── (tabs)/
│       ├── expenses.tsx (new)
│       ├── expenses/
│       │   ├── index.tsx (list)
│       │   ├── add.tsx (new expense form)
│       │   └── [id]/ (detail screen)
│       │       └── index.tsx
├── components/
│   └── expense/ (new expense-specific components)
├── hooks/
│   └── use-expenses.ts (new hook for expense logic)
├── constants/
│   └── expense-categories.ts (new)
└── utils/
    └── expense-utils.ts (new)
```

## Key Reuse Opportunities
- Theme system (Colors, Spacing, useTheme hook)
- ThemedText/ThemedView components
- HintRow for form inputs
- ExternalLink for help/resources
- Animated patterns for visual feedback
- Navigation patterns from app-tabs.tsx

## Development Steps
1. Install expo-async-storage if not present
2. Create expense category constants
3. Implement useExpenses hook for CRUD operations
4. Create expense list screen
5. Create add expense form
6. Create expense detail view
7. Add expenses tab to navigation
8. Implement basic statistics

## Non-Goals (YAGNI)
- Cloud synchronization
- Advanced analytics
- Receipt/image capture
- Recurring expenses
- Multi-currency support
- Export/import functionality

This plan follows the ponytail principle by reusing existing patterns, minimizing new code, and focusing on core expense tracking functionality.