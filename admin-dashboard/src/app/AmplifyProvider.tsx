'use client';

import { useEffect } from 'react';
import { configureAmplify } from '@/lib/amplify';

export default function AmplifyProvider({ children }: { children: React.ReactNode }) {
  useEffect(() => {
    configureAmplify();
  }, []);

  // Also configure synchronously for SSR-safe usage
  configureAmplify();

  return <>{children}</>;
}
