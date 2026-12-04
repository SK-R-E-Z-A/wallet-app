import React, { createContext, useContext, useEffect } from 'react';
import { Animated, StyleSheet, View, Text, Dimensions } from 'react-native';
import { useColorScheme } from '@/hooks/use-color-scheme';
import { Colors } from '@/constants/theme';
import { Spacing } from '@/constants/theme';

const { width } = Dimensions.get('window');
const TOAST_WIDTH = Math.min(width - Spacing.eight * 2, 400);

interface ToastContextValue {
  show: (message: string, type?: 'error' | 'success') => void;
}

const ToastContext = createContext<ToastContextValue | undefined>(undefined);

function ToastProvider({ children }: { children: React.ReactNode }) {
  const [visible, setVisible] = React.useState(false);
  const [message, setMessage] = React.useState('');
  const [type, setType] = React.useState<'error' | 'success'>('error');
  const [opacity] = React.useState(new Animated.Value(0));
  const [y] = React.useState(new Animated.Value(-100));

  const colorScheme = useColorScheme();
  const colors = Colors[colorScheme === 'unspecified' ? 'light' : colorScheme];

  const show = (msg: string, t: 'error' | 'success' = 'error') => {
    setMessage(msg);
    setType(t);
    setVisible(true);

    Animated.parallel([
      Animated.timing(opacity, { toValue: 1, duration: 200, useNativeDriver: true }),
      Animated.spring(y, { toValue: 0, duration: 300, friction: 9, tension: 100, useNativeDriver: true }),
    ]).start();
  };

  const hide = () => {
    Animated.parallel([
      Animated.timing(opacity, { toValue: 0, duration: 150, useNativeDriver: true }),
      Animated.timing(y, { toValue: -100, duration: 200, useNativeDriver: true }),
    ]).start(() => setVisible(false));
  };

  useEffect(() => {
    const timer = setTimeout(hide, 3000);
    return () => clearTimeout(timer);
  }, [visible]);

  return (
    <ToastContext.Provider value={{ show }}>
      {children}
      <View
        style={[
          styles.container,
          { backgroundColor: type === 'error' ? colors.backgroundElement : '#00C853' },
        ]}
      >
        <Animated.View
          style={[
            styles.toast,
            { opacity, transform: [{ translateY: y }] },
          ]}
        >
          <Text style={[styles.text, { color: colors.text }]}>
            {message}
          </Text>
        </Animated.View>
      </View>
    </ToastContext.Provider>
  );
}

export function useToast() {
  const ctx = useContext(ToastContext);
  if (!ctx) throw new Error('useToast must be used within ToastProvider');
  return ctx;
}

export function ToastProviderComponent({ children }: { children: React.ReactNode }) {
  return <ToastProvider>{children}</ToastProvider>;
}

const styles = StyleSheet.create({
  container: {
    position: 'absolute',
    bottom: 100,
    left: 0,
    right: 0,
    alignItems: 'center',
    justifyContent: 'center',
    pointerEvents: 'none',
  },
  toast: {
    width: TOAST_WIDTH,
    borderRadius: Spacing.three,
    padding: Spacing.three,
    elevation: 8,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.2,
    shadowRadius: 4,
  },
  text: {
    fontSize: 14,
    fontWeight: '600',
    textAlign: 'center',
  },
});
