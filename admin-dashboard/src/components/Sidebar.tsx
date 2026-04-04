'use client';

import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { signOut } from 'aws-amplify/auth';

const navItems = [
  { href: '/dashboard', label: 'Overview', icon: '◉' },
  { href: '/dashboard/rides', label: 'Rides', icon: '🚗' },
  { href: '/dashboard/requests', label: 'Ride Requests', icon: '📋' },
  { href: '/dashboard/drivers', label: 'Drivers', icon: '👤' },
  { href: '/dashboard/riders', label: 'Riders', icon: '🧑' },
  { href: '/dashboard/simulate', label: 'Simulate', icon: '⚡' },
];

export default function Sidebar() {
  const pathname = usePathname();
  const router = useRouter();

  async function handleSignOut() {
    await signOut();
    router.replace('/login');
  }

  return (
    <aside className="flex h-screen w-56 flex-col bg-gray-900 text-white flex-shrink-0">
      <div className="px-6 py-5 border-b border-gray-700">
        <span className="text-lg font-bold tracking-wide">RideShare</span>
        <span className="ml-2 text-xs text-gray-400 uppercase tracking-widest">Admin</span>
      </div>

      <nav className="flex-1 overflow-y-auto px-3 py-4 space-y-1">
        {navItems.map((item) => {
          const isActive =
            item.href === '/dashboard'
              ? pathname === '/dashboard'
              : pathname.startsWith(item.href);

          return (
            <Link
              key={item.href}
              href={item.href}
              className={`flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors ${
                isActive
                  ? 'bg-indigo-600 text-white'
                  : 'text-gray-300 hover:bg-gray-800 hover:text-white'
              }`}
            >
              <span className="text-base">{item.icon}</span>
              {item.label}
            </Link>
          );
        })}
      </nav>

      <div className="border-t border-gray-700 px-3 py-4">
        <button
          onClick={handleSignOut}
          className="w-full flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium text-gray-300 hover:bg-gray-800 hover:text-white transition-colors"
        >
          <span className="text-base">→</span>
          Sign Out
        </button>
      </div>
    </aside>
  );
}
