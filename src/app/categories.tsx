import { useState } from 'react';
import {
  ScrollView,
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
import { useToast } from '@/components/toast';
import { useTransactions } from '@/hooks/useTransactions';
import { Category, CATEGORIES, DEFAULT_CATEGORIES } from '@/lib/store';
import { Spacing, MaxContentWidth } from '@/constants/theme';

const ICONS = ['🍽️', '🚗', '🛍️', '🎮', '💡', '🏥', '💰', '📦', '🏠', '📚', '🎓', '❤️', '💻', '🎵', '☕'];

export default function CategoriesScreen() {
  const {
    categories,
    addCategory,
    updateCategory,
    deleteCategory,
  } = useTransactions();
  const toast = useToast();

  const [showAdd, setShowAdd] = useState(false);
  const [newLabel, setNewLabel] = useState('');
  const [newIcon, setNewIcon] = useState(ICONS[0]);
  const [editTarget, setEditTarget] = useState<Category | null>(null);
  const [editLabel, setEditLabel] = useState('');
  const [editIcon, setEditIcon] = useState('📦');
  const [deleteTarget, setDeleteTarget] = useState<Category | null>(null);

  const activeCategories = categories.length > 0 ? categories : DEFAULT_CATEGORIES;

  const handleAdd = async () => {
    const label = newLabel.trim();
    if (!label) {
      toast.show('Category name is required');
      return;
    }
    if (activeCategories.some((c) => c.label.toLowerCase() === label.toLowerCase())) {
      toast.show('Category already exists');
      return;
    }
    const id = label.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    try {
      await addCategory({ id, label, icon: newIcon });
      toast.show('Category added', 'success');
      setNewLabel('');
      setShowAdd(false);
    } catch {
      toast.show('Failed to add category');
    }
  };

  const handleRename = async () => {
    if (!editTarget) return;
    const label = editLabel.trim();
    if (!label) {
      toast.show('Name is required');
      setEditLabel(editTarget.label);
      return;
    }
    try {
      await updateCategory(editTarget.id, { label, icon: editIcon });
      toast.show('Category updated', 'success');
      setEditTarget(null);
    } catch {
      toast.show('Failed to update category');
    }
  };

  const handleDelete = async () => {
    if (!deleteTarget) return;
    try {
      await deleteCategory(deleteTarget.id);
      toast.show('Category deleted', 'success');
      setDeleteTarget(null);
    } catch {
      toast.show('Cannot delete: category has transactions. Move them first.');
      setDeleteTarget(null);
    }
  };

  return (
    <ThemedView style={styles.container}>
      <ThemedView style={styles.header}>
        <ThemedText type="title">Categories</ThemedText>
        <Pressable
          style={styles.addButton}
          onPress={() => setShowAdd(true)}
        >
          <ThemedText style={styles.addText}>+ Add</ThemedText>
        </Pressable>
      </ThemedView>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {activeCategories.map((cat) => (
          <View key={cat.id} style={styles.categoryRow}>
            <View style={styles.categoryIconBox}>
              <ThemedText style={styles.categoryIcon}>{cat.icon}</ThemedText>
            </View>
            <ThemedText style={styles.categoryLabel}>{cat.label}</ThemedText>
            <View style={styles.rowActions}>
              <Pressable
                style={styles.iconBtn}
                onPress={() => {
                  setEditTarget(cat);
                  setEditLabel(cat.label);
                  setEditIcon(cat.icon);
                }}
                hitSlop={8}
                accessibilityLabel="Edit category"
              >
                <ThemedText>✏️</ThemedText>
              </Pressable>
              <Pressable
                style={styles.iconBtn}
                onPress={() => setDeleteTarget(cat)}
                hitSlop={8}
                accessibilityLabel="Delete category"
              >
                <ThemedText>🗑</ThemedText>
              </Pressable>
            </View>
          </View>
        ))}
      </ScrollView>

      {/* Add category modal */}
      <Modal visible={showAdd} transparent animationType="slide">
        <View style={styles.modalOverlay}>
          <View style={styles.modalContent}>
            <ThemedText type="subtitle" style={styles.modalTitle}>
              Add Category
            </ThemedText>

            <TextInput
              style={styles.input}
              placeholder="Category name"
              value={newLabel}
              onChangeText={setNewLabel}
              autoCapitalize="none"
            />

            <ThemedText style={styles.labelText}>Icon</ThemedText>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} style={styles.iconRow}>
              {ICONS.map((icon) => (
                <Pressable
                  key={icon}
                  style={[styles.iconPicker, newIcon === icon && styles.iconPickerActive]}
                  onPress={() => setNewIcon(icon)}
                >
                  <ThemedText>{icon}</ThemedText>
                </Pressable>
              ))}
            </ScrollView>

            <View style={styles.modalActions}>
              <Pressable
                style={[styles.modalBtn, { backgroundColor: '#F3F4F6' }]}
                onPress={() => { setShowAdd(false); setNewLabel(''); }}
              >
                <ThemedText style={styles.modalBtnText}>Cancel</ThemedText>
              </Pressable>
              <Pressable style={[styles.modalBtn, { backgroundColor: '#1976D2' }]} onPress={handleAdd}>
                <ThemedText style={[styles.modalBtnText, { color: '#fff' }]}>Add</ThemedText>
              </Pressable>
            </View>
          </View>
        </View>
      </Modal>

      {/* Rename modal */}
      <Modal visible={editTarget !== null} transparent animationType="slide">
        <View style={styles.modalOverlay}>
          <View style={styles.modalContent}>
            <ThemedText type="subtitle" style={styles.modalTitle}>
              Rename Category
            </ThemedText>

            <TextInput
              style={styles.input}
              placeholder="Category name"
              value={editLabel}
              onChangeText={setEditLabel}
              autoCapitalize="none"
            />

            <ThemedText style={styles.labelText}>Icon</ThemedText>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} style={styles.iconRow}>
              {ICONS.map((icon) => (
                <Pressable
                  key={icon}
                  style={[styles.iconPicker, editIcon === icon && styles.iconPickerActive]}
                  onPress={() => setEditIcon(icon)}
                >
                  <ThemedText>{icon}</ThemedText>
                </Pressable>
              ))}
            </ScrollView>

            <View style={styles.modalActions}>
              <Pressable
                style={[styles.modalBtn, { backgroundColor: '#F3F4F6' }]}
                onPress={() => setEditTarget(null)}
              >
                <ThemedText style={styles.modalBtnText}>Cancel</ThemedText>
              </Pressable>
              <Pressable style={[styles.modalBtn, { backgroundColor: '#1976D2' }]} onPress={handleRename}>
                <ThemedText style={[styles.modalBtnText, { color: '#fff' }]}>Save</ThemedText>
              </Pressable>
            </View>
          </View>
        </View>
      </Modal>

      {/* Delete confirmation */}
      <Modal visible={deleteTarget !== null} transparent animationType="fade">
        <View style={styles.modalOverlay}>
          <View style={styles.modalContent}>
            <ThemedText type="subtitle" style={styles.modalTitle}>
              Delete "{deleteTarget?.label}"?
            </ThemedText>
            <ThemedText type="small" style={styles.modalMessage}>
              Categories with transactions cannot be deleted.
            </ThemedText>
            <View style={styles.modalActions}>
              <Pressable
                style={[styles.modalBtn, { backgroundColor: '#F3F4F6' }]}
                onPress={() => setDeleteTarget(null)}
              >
                <ThemedText style={styles.modalBtnText}>Cancel</ThemedText>
              </Pressable>
              <Pressable style={[styles.modalBtn, { backgroundColor: '#C62828' }]} onPress={handleDelete}>
                <ThemedText style={[styles.modalBtnText, { color: '#fff' }]}>Delete</ThemedText>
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
    backgroundColor: '#fff',
  },
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingHorizontal: Spacing.four,
    paddingVertical: Spacing.three,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: '#E0E1E6',
  },
  addButton: {
    paddingHorizontal: Spacing.three,
    paddingVertical: Spacing.two,
    borderRadius: Spacing.two,
    backgroundColor: '#1976D2',
  },
  addText: {
    color: '#fff',
    fontWeight: '600',
    fontSize: 13,
  },
  scrollContent: {
    padding: Spacing.four,
    gap: Spacing.two,
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: Spacing.three,
    paddingVertical: Spacing.three,
    paddingHorizontal: Spacing.three,
    borderRadius: Spacing.two,
    backgroundColor: '#F9FAFB',
  },
  categoryIconBox: {
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: '#F0F0F3',
    alignItems: 'center',
    justifyContent: 'center',
  },
  categoryIcon: {
    fontSize: 16,
  },
  categoryLabel: {
    flex: 1,
    fontSize: 15,
    fontWeight: '500',
  },
  rowActions: {
    flexDirection: 'row',
    gap: Spacing.two,
  },
  iconBtn: {
    fontSize: 14,
  },
  // Modals
  modalOverlay: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.5)',
    justifyContent: 'flex-end',
    paddingHorizontal: Spacing.five,
    paddingBottom: Spacing.five,
  },
  modalContent: {
    backgroundColor: '#fff',
    borderRadius: Spacing.three,
    padding: Spacing.five,
    gap: Spacing.three,
  },
  modalTitle: {
    textAlign: 'center',
  },
  modalMessage: {
    textAlign: 'center',
    color: '#60646C',
  },
  input: {
    height: 44,
    borderRadius: Spacing.two,
    borderWidth: 1,
    borderColor: '#D1D5DB',
    paddingHorizontal: Spacing.three,
    fontSize: 15,
    backgroundColor: '#F9FAFB',
  },
  labelText: {
    fontSize: 13,
    fontWeight: '500',
    color: '#60646C',
  },
  iconRow: {
    flexDirection: 'row',
    gap: Spacing.two,
  },
  iconPicker: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: '#F0F0F3',
    alignItems: 'center',
    justifyContent: 'center',
  },
  iconPickerActive: {
    backgroundColor: '#1976D2',
  },
  modalActions: {
    flexDirection: 'row',
    gap: Spacing.three,
  },
  modalBtn: {
    flex: 1,
    paddingVertical: Spacing.three,
    borderRadius: Spacing.three,
    alignItems: 'center',
  },
  modalBtnText: {
    fontSize: 14,
    fontWeight: '600',
  },
});
