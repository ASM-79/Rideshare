'use client';

import { useEffect, useState } from 'react';
import { listRiders, type User } from '@/lib/api';
import DataTable, { type Column } from '@/components/DataTable';

function fmt(dt?: string) {
  if (!dt) return '—';
  return new Date(dt).toLocaleString();
}

const columns: Column[] = [
  {
    key: 'id',
    label: 'ID',
    render: (u: User) => (
      <span className="font-mono text-xs text-gray-400">{u.id.slice(0, 12)}…</span>
    ),
  },
  { key: 'name', label: 'Name', render: (u: User) => u.name ?? '—' },
  { key: 'email', label: 'Email', render: (u: User) => u.email ?? '—' },
  {
    key: 'role',
    label: 'Role',
    render: (u: User) => (
      <span className="rounded-full bg-green-900/60 px-2 py-0.5 text-xs font-semibold text-green-400">
        {u.role}
      </span>
    ),
  },
  { key: 'createdAt', label: 'Created', render: (u: User) => fmt(u.createdAt) },
];

export default function RidersPage() {
  const [riders, setRiders] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function load() {
    setLoading(true);
    setError('');
    try {
      setRiders(await listRiders());
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to fetch riders');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <h1 className="text-2xl font-bold text-white">
          Riders{' '}
          <span className="ml-2 text-base text-gray-500 font-normal">({riders.length})</span>
        </h1>
        <button
          onClick={load}
          className="rounded-lg border border-gray-700 bg-gray-800 px-4 py-2 text-xs text-gray-300 hover:bg-gray-700 transition-colors"
        >
          Refresh
        </button>
      </div>

      {error && (
        <div className="mb-4 rounded-lg border border-red-700 bg-red-900/30 px-4 py-3 text-sm text-red-400">
          {error}
        </div>
      )}
      {loading && <div className="text-sm text-gray-500">Loading…</div>}
      {!loading && (
        <DataTable columns={columns} data={riders} keyField="id" emptyMessage="No riders found." />
      )}
    </div>
  );
}
