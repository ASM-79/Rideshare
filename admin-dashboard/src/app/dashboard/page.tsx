'use client';

import { useEffect, useState, useCallback } from 'react';
import { fetchOverviewStats, type OverviewStats } from '@/lib/api';
import StatCard from '@/components/StatCard';

export default function OverviewPage() {
  const [stats, setStats] = useState<OverviewStats | null>(null);
  const [error, setError] = useState('');
  const [lastUpdated, setLastUpdated] = useState<Date | null>(null);

  const load = useCallback(async () => {
    try {
      const data = await fetchOverviewStats();
      setStats(data);
      setLastUpdated(new Date());
      setError('');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to fetch stats');
    }
  }, []);

  useEffect(() => {
    load();
    const interval = setInterval(load, 10_000);
    return () => clearInterval(interval);
  }, [load]);

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Overview</h1>
          {lastUpdated && (
            <p className="mt-1 text-xs text-gray-500">
              Last updated: {lastUpdated.toLocaleTimeString()} · auto-refreshes every 10 s
            </p>
          )}
        </div>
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

      {!stats && !error && (
        <div className="text-sm text-gray-500">Loading stats…</div>
      )}

      {stats && (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Active Rides" value={stats.activeRides} color="green" />
          <StatCard label="Online Drivers" value={stats.onlineDrivers} color="blue" />
          <StatCard label="Pending Requests" value={stats.pendingRequests} color="yellow" />
          <StatCard label="Scheduled Routes" value={stats.scheduledRoutes} color="purple" />
        </div>
      )}
    </div>
  );
}
