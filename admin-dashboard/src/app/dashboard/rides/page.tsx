'use client';

import { useEffect, useState } from 'react';
import { listRides, type Ride } from '@/lib/api';
import DataTable, { StatusBadge, type Column } from '@/components/DataTable';

function fmt(dt?: string) {
  if (!dt) return '—';
  return new Date(dt).toLocaleString();
}

const columns: Column[] = [
  {
    key: 'id',
    label: 'ID',
    render: (r: Ride) => (
      <span className="font-mono text-xs text-gray-400">{r.id.slice(0, 8)}…</span>
    ),
  },
  {
    key: 'status',
    label: 'Status',
    render: (r: Ride) => <StatusBadge status={r.status} />,
  },
  {
    key: 'riderId',
    label: 'Rider ID',
    render: (r: Ride) => (
      <span className="font-mono text-xs">{r.riderId?.slice(0, 12)}…</span>
    ),
  },
  {
    key: 'driverId',
    label: 'Driver ID',
    render: (r: Ride) =>
      r.driverId ? (
        <span className="font-mono text-xs">{r.driverId.slice(0, 12)}…</span>
      ) : (
        <span className="text-gray-600">—</span>
      ),
  },
  { key: 'originAddress', label: 'Pickup', render: (r: Ride) => r.originAddress ?? '—' },
  { key: 'destAddress', label: 'Destination', render: (r: Ride) => r.destAddress ?? '—' },
  { key: 'createdAt', label: 'Created', render: (r: Ride) => fmt(r.createdAt) },
  { key: 'updatedAt', label: 'Updated', render: (r: Ride) => fmt(r.updatedAt) },
];

export default function RidesPage() {
  const [rides, setRides] = useState<Ride[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function load() {
    setLoading(true);
    setError('');
    try {
      setRides(await listRides());
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to fetch rides');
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
          Rides{' '}
          <span className="ml-2 text-base text-gray-500 font-normal">({rides.length})</span>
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
        <DataTable columns={columns} data={rides} keyField="id" emptyMessage="No rides found." />
      )}
    </div>
  );
}
