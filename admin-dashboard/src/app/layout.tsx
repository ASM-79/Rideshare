import type { Metadata } from 'next';
import './globals.css';
import AmplifyProvider from './AmplifyProvider';

export const metadata: Metadata = {
  title: 'RideShare Admin',
  description: 'Admin dashboard for RideShare',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="bg-gray-950 text-white antialiased">
        <AmplifyProvider>{children}</AmplifyProvider>
      </body>
    </html>
  );
}
