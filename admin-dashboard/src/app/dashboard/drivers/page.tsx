'use client';

import { useEffect, useState } from 'react';
import { listDrivers, listDriverRoutes, type User, type DriverRoute } from '@/lib/api';
import DataTable, { type Column } from '@/components/DataTable';

function fmt(dt?: string) {
  if (!dt) return '—';
  return new Date(dt).toLocaleString();
}

const driverColumns: Column[] = [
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
      <span className="rounded-full bg-blue-900/60 px-2 py-0.5 text-xs font-semibold text-blue-400">
        {u.role}
      </span>
    ),
  },
  { key: 'createdAt', label: 'Created', render: (u: User) => fmt(u.createdAt) },
];

const routeColumns: Column[] = [
  {
    key: 'id',
    label: 'ID',
    render: (r: DriverRoute) => (
      <span className="font-mono text-xs text-gray-400">{r.id.slice(0, 8)}…</span>
    ),
  },
  {
    key: 'driverId',
    label: 'Driver ID',
    render: (r: DriverRoute) => (
      <span className="font-mono text-xs">{r.driverId?.slice(0, 12)}…</span>
    ),
  },
  { key: 'startAddress', label: 'Start', render: (r: DriverRoute) => r.startAddress ?? '—' },
  { key: 'destAddress', label: 'Destination', render: (r: DriverRoute) => r.destAddress ?? '—' },
  { key: 'startTime', label: 'Depart', render: (r: DriverRoute) => fmt(r.startTime) },
  { key: 'endTime', label: 'Arrive By', render: (r: DriverRoute) => fmt(r.endTime) },
  {
    key: 'timeFreedomMinutes',
    label: 'Flexibility (min)',
    render: (r: DriverRoute) => r.timeFreedomMinutes ?? '—',
  },
  { key: 'createdAt', label: 'Created', render: (r: DriverRoute) => fmt(r.createdAt) },
];

export default function DriversPage() {
  const [drivers, setDrivers] = useState<User[]>([]);
  const [routes, setRoutes] = useState<DriverRoute[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function load() {
    setLoading(true);
    setError('');
    try {
      const [d, r] = await Promise.all([listDrivers(), listDriverRoutes()]);
      setDrivers(d);
      setRoutes(r);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to fetch drivers');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

  return (
    <div className="space-y-10">
      <div>
        <div className="mb-6 flex items-center justify-between">
          <h1 className="text-2xl font-bold text-white">
            Drivers{' '}
            <span className="ml-2 text-base text-gray-500 font-normal">({drivers.length})</span>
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
          <DataTable columns={driverColumns} data={drivers} keyField="id" emptyMessage="No drivers found." />
        )}
      </div>

      {!loading && (
        <div>
          <h2 className="mb-4 text-xl font-semibold text-white">
            Scheduled Routes{' '}
            <span className="ml-2 text-base text-gray-500 font-normal">({routes.length})</span>
          </h2>
          <DataTable
            columns={routeColumns}
            data={routes}
            keyField="id"
            emptyMessage="No scheduled routes found."
          />
        </div>
      )}
    </div>
  );
}
