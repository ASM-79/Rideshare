'use client';

import { useState, useMemo, useCallback } from 'react';
import dynamic from 'next/dynamic';
import {
  createUser,
  createRideRequest,
  createDriverRoute,
  deleteUser,
  deleteRideRequest,
  deleteDriverRoute,
  type RideRequest,
  type DriverRoute,
} from '@/lib/api';
import type { MapRider, MapDriver } from './SimulationMap';

const SimulationMap = dynamic(() => import('./SimulationMap'), {
  ssr: false,
  loading: () => <div className="flex h-full items-center justify-center text-gray-500 text-sm">Loading map…</div>,
});

// ─── Random data pools ────────────────────────────────────────────────────────

const FIRST_NAMES = ['Alex', 'Jordan', 'Casey', 'Morgan', 'Taylor', 'Riley', 'Quinn', 'Avery', 'Sam', 'Drew'];
const LAST_NAMES  = ['Smith', 'Johnson', 'Brown', 'Davis', 'Wilson', 'Martinez', 'Anderson', 'Thomas', 'Lee', 'Harris'];

const NYC_LOCATIONS = [
  { address: 'Grand Central Terminal, New York, NY',   lat: 40.7527, lng: -73.9772 },
  { address: 'Times Square, New York, NY',             lat: 40.7580, lng: -73.9855 },
  { address: 'Brooklyn Bridge, New York, NY',          lat: 40.7061, lng: -73.9969 },
  { address: 'JFK Airport, Queens, NY',                lat: 40.6413, lng: -73.7781 },
  { address: 'LaGuardia Airport, Queens, NY',          lat: 40.7769, lng: -73.8740 },
  { address: 'Yankee Stadium, Bronx, NY',              lat: 40.8296, lng: -73.9262 },
  { address: 'Central Park South, New York, NY',       lat: 40.7648, lng: -73.9808 },
  { address: 'Wall Street, New York, NY',              lat: 40.7074, lng: -74.0113 },
  { address: 'Penn Station, New York, NY',             lat: 40.7506, lng: -73.9971 },
  { address: 'Rockefeller Center, New York, NY',       lat: 40.7587, lng: -73.9787 },
  { address: 'Madison Square Garden, New York, NY',    lat: 40.7505, lng: -73.9934 },
  { address: 'Lincoln Center, New York, NY',           lat: 40.7725, lng: -73.9835 },
  { address: 'Chelsea Market, New York, NY',           lat: 40.7424, lng: -74.0044 },
  { address: 'Prospect Park, Brooklyn, NY',            lat: 40.6602, lng: -73.9690 },
  { address: 'Flushing Meadows, Queens, NY',           lat: 40.7282, lng: -73.8456 },
  { address: 'New York University, New York, NY',      lat: 40.7295, lng: -73.9965 },
  { address: 'Columbia University, New York, NY',      lat: 40.8075, lng: -73.9626 },
  { address: 'Staten Island Ferry Terminal, NY',       lat: 40.6437, lng: -74.0735 },
  { address: 'Barclays Center, Brooklyn, NY',          lat: 40.6826, lng: -73.9754 },
  { address: 'Citi Field, Queens, NY',                 lat: 40.7571, lng: -73.8458 },
];

function pick<T>(arr: T[]): T { return arr[Math.floor(Math.random() * arr.length)]; }
function randomName() { return `${pick(FIRST_NAMES)} ${pick(LAST_NAMES)}`; }
function randomTwoDifferentLocations() {
  const a = pick(NYC_LOCATIONS);
  let b = pick(NYC_LOCATIONS);
  while (b === a) b = pick(NYC_LOCATIONS);
  return [a, b] as const;
}
function randomFutureTime(minH = 0.5, maxH = 4): Date {
  return new Date(Date.now() + (minH + Math.random() * (maxH - minH)) * 3_600_000);
}

// ─── Local state types ────────────────────────────────────────────────────────

interface SimRider {
  userId: string;
  requestId: string;
  name: string;
  originLat: number; originLng: number; originAddress: string;
  destLat:   number; destLng:   number; destAddress:   string;
}

interface SimDriver {
  userId: string;
  routeId: string;
  name: string;
  startLat: number; startLng: number; startAddress: string;
  destLat:  number; destLng:  number; destAddress:  string;
  startTime: Date;
  endTime:   Date;
}

// ─── UI helpers ───────────────────────────────────────────────────────────────

function ErrorBox({ message }: { message: string }) {
  return (
    <div className="mt-3 rounded-xl border border-red-700 bg-red-900/30 p-3 text-xs text-red-400">
      {message}
    </div>
  );
}

const inputCls =
  'w-full rounded-lg border border-gray-600 bg-gray-800 px-3 py-2 text-sm text-white placeholder-gray-500 focus:border-indigo-500 focus:outline-none focus:ring-1 focus:ring-indigo-500';
const labelCls = 'block text-xs font-medium uppercase tracking-wider text-gray-400 mb-1';

// ─── Page ─────────────────────────────────────────────────────────────────────

export default function SimulatePage() {
  const now = useMemo(() => Date.now(), []);
  const SLIDER_HOURS = 8;

  // Time slider: 0 = now, SLIDER_HOURS*60 = now + 8 h (in minutes)
  const [sliderMin, setSliderMin] = useState(0);
  const currentTime = useMemo(
    () => new Date(now + sliderMin * 60_000),
    [now, sliderMin]
  );

  // ── Rider state ──
  const [riderCount, setRiderCount] = useState(1);
  const [riderLoading, setRiderLoading] = useState(false);
  const [riderError, setRiderError] = useState('');
  const [simRiders, setSimRiders] = useState<SimRider[]>([]);
  const [removingRiderId, setRemovingRiderId] = useState<string | null>(null);

  // ── Driver state ──
  const [driverCount, setDriverCount] = useState(1);
  const [driverLoading, setDriverLoading] = useState(false);
  const [driverError, setDriverError] = useState('');
  const [simDrivers, setSimDrivers] = useState<SimDriver[]>([]);
  const [removingDriverId, setRemovingDriverId] = useState<string | null>(null);

  // ── Manual rider ──
  const [manualRiderName, setManualRiderName] = useState('');
  const [manualPickup, setManualPickup] = useState('');
  const [manualDest, setManualDest] = useState('');
  const [manualRiderLoading, setManualRiderLoading] = useState(false);
  const [manualRiderError, setManualRiderError] = useState('');

  // ── Manual driver ──
  const [manualDriverName, setManualDriverName] = useState('');
  const [manualStart, setManualStart] = useState('');
  const [manualDriverDest, setManualDriverDest] = useState('');
  const [manualDepart, setManualDepart] = useState('');
  const [manualArriveBy, setManualArriveBy] = useState('');
  const [manualFlex, setManualFlex] = useState('15');
  const [manualDriverLoading, setManualDriverLoading] = useState(false);
  const [manualDriverError, setManualDriverError] = useState('');

  // ── Map data (converts SimRider/SimDriver → MapRider/MapDriver) ──
  const mapRiders = useMemo<MapRider[]>(
    () => simRiders.map(r => ({
      userId: r.userId, name: r.name,
      originLat: r.originLat, originLng: r.originLng, originAddress: r.originAddress,
      destLat:   r.destLat,   destLng:   r.destLng,   destAddress:   r.destAddress,
    })),
    [simRiders]
  );

  const mapDrivers = useMemo<MapDriver[]>(
    () => simDrivers.map(d => ({
      userId: d.userId, name: d.name,
      startLat: d.startLat, startLng: d.startLng, startAddress: d.startAddress,
      destLat:  d.destLat,  destLng:  d.destLng,  destAddress:  d.destAddress,
      startTime: d.startTime,
      endTime:   d.endTime,
    })),
    [simDrivers]
  );

  // ─── Random Riders ────────────────────────────────────────────────────────

  const generateRandomRiders = useCallback(async () => {
    setRiderLoading(true);
    setRiderError('');
    const created: SimRider[] = [];
    try {
      await Promise.all(
        Array.from({ length: riderCount }, async () => {
          const ts  = Date.now() + Math.random();
          const id  = `sim-rider-${ts.toString(36)}`;
          const name = randomName();
          const [origin, dest] = randomTwoDifferentLocations();

          await createUser({ id, name, email: `${id}@sim.rideshare`, role: 'RIDER' });
          const req: RideRequest = await createRideRequest({
            riderId: id,
            originLat: origin.lat, originLng: origin.lng, originAddress: origin.address,
            destLat:   dest.lat,   destLng:   dest.lng,   destAddress:   dest.address,
            status: 'REQUESTED',
          });

          created.push({
            userId: id, requestId: req.id, name,
            originLat: origin.lat, originLng: origin.lng, originAddress: origin.address,
            destLat:   dest.lat,   destLng:   dest.lng,   destAddress:   dest.address,
          });
        })
      );
      setSimRiders(prev => [...prev, ...created]);
    } catch (err) {
      setRiderError(err instanceof Error ? err.message : 'Failed to generate riders');
    } finally {
      setRiderLoading(false);
    }
  }, [riderCount]);

  const removeRider = useCallback(async (r: SimRider) => {
    setRemovingRiderId(r.userId);
    try {
      await Promise.all([deleteRideRequest(r.requestId), deleteUser(r.userId)]);
      setSimRiders(prev => prev.filter(x => x.userId !== r.userId));
    } finally {
      setRemovingRiderId(null);
    }
  }, []);

  // ─── Manual Rider ─────────────────────────────────────────────────────────

  async function submitManualRider(e: React.FormEvent) {
    e.preventDefault();
    setManualRiderError('');
    setManualRiderLoading(true);
    const id   = `sim-rider-${Date.now().toString(36)}`;
    const name = manualRiderName.trim() || randomName();
    try {
      await createUser({ id, name, email: `${id}@sim.rideshare`, role: 'RIDER' });
      const req = await createRideRequest({
        riderId: id,
        originLat: 0, originLng: 0, originAddress: manualPickup,
        destLat:   0, destLng:   0, destAddress:   manualDest,
        status: 'REQUESTED',
      });
      setSimRiders(prev => [...prev, {
        userId: id, requestId: req.id, name,
        originLat: 0, originLng: 0, originAddress: manualPickup,
        destLat:   0, destLng:   0, destAddress:   manualDest,
      }]);
      setManualRiderName(''); setManualPickup(''); setManualDest('');
    } catch (err) {
      setManualRiderError(err instanceof Error ? err.message : 'Failed');
    } finally {
      setManualRiderLoading(false);
    }
  }

  // ─── Random Drivers ───────────────────────────────────────────────────────

  const generateRandomDrivers = useCallback(async () => {
    setDriverLoading(true);
    setDriverError('');
    const created: SimDriver[] = [];
    try {
      await Promise.all(
        Array.from({ length: driverCount }, async () => {
          const ts  = Date.now() + Math.random();
          const id  = `sim-driver-${ts.toString(36)}`;
          const name = randomName();
          const [startLoc, destLoc] = randomTwoDifferentLocations();
          const startTime = randomFutureTime(0.5, 4);
          const endTime   = new Date(startTime.getTime() + (30 + Math.random() * 90) * 60_000);
          const flex = [10, 15, 20, 30][Math.floor(Math.random() * 4)];

          await createUser({ id, name, email: `${id}@sim.rideshare`, role: 'DRIVER' });
          const route: DriverRoute = await createDriverRoute({
            driverId: id,
            startLat: startLoc.lat, startLng: startLoc.lng, startAddress: startLoc.address,
            destLat:  destLoc.lat,  destLng:  destLoc.lng,  destAddress:  destLoc.address,
            startTime: startTime.toISOString(),
            endTime:   endTime.toISOString(),
            timeFreedomMinutes: flex,
            status: 'SCHEDULED',
          });

          created.push({
            userId: id, routeId: route.id, name,
            startLat: startLoc.lat, startLng: startLoc.lng, startAddress: startLoc.address,
            destLat:  destLoc.lat,  destLng:  destLoc.lng,  destAddress:  destLoc.address,
            startTime,
            endTime,
          });
        })
      );
      setSimDrivers(prev => [...prev, ...created]);
    } catch (err) {
      setDriverError(err instanceof Error ? err.message : 'Failed to generate drivers');
    } finally {
      setDriverLoading(false);
    }
  }, [driverCount]);

  const removeDriver = useCallback(async (d: SimDriver) => {
    setRemovingDriverId(d.userId);
    try {
      await Promise.all([deleteDriverRoute(d.routeId), deleteUser(d.userId)]);
      setSimDrivers(prev => prev.filter(x => x.userId !== d.userId));
    } finally {
      setRemovingDriverId(null);
    }
  }, []);

  // ─── Manual Driver ────────────────────────────────────────────────────────

  async function submitManualDriver(e: React.FormEvent) {
    e.preventDefault();
    setManualDriverError('');
    setManualDriverLoading(true);
    const id   = `sim-driver-${Date.now().toString(36)}`;
    const name = manualDriverName.trim() || randomName();
    try {
      await createUser({ id, name, email: `${id}@sim.rideshare`, role: 'DRIVER' });
      const route = await createDriverRoute({
        driverId: id,
        startLat: 0, startLng: 0, startAddress: manualStart,
        destLat:  0, destLng:  0, destAddress:  manualDriverDest,
        startTime: new Date(manualDepart).toISOString(),
        endTime:   new Date(manualArriveBy).toISOString(),
        timeFreedomMinutes: parseInt(manualFlex, 10) || 15,
        status: 'SCHEDULED',
      });
      setSimDrivers(prev => [...prev, {
        userId: id, routeId: route.id, name,
        startLat: 0, startLng: 0, startAddress: manualStart,
        destLat:  0, destLng:  0, destAddress:  manualDriverDest,
        startTime: new Date(manualDepart),
        endTime:   new Date(manualArriveBy),
      }]);
      setManualDriverName(''); setManualStart(''); setManualDriverDest('');
      setManualDepart(''); setManualArriveBy(''); setManualFlex('15');
    } catch (err) {
      setManualDriverError(err instanceof Error ? err.message : 'Failed');
    } finally {
      setManualDriverLoading(false);
    }
  }

  // ─── Time slider label ────────────────────────────────────────────────────

  const timeLabel = currentTime.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
  const activeDriverCount = simDrivers.filter(
    d => currentTime >= d.startTime && currentTime <= d.endTime
  ).length;

  // ─── Render ───────────────────────────────────────────────────────────────

  return (
    <div className="space-y-8 max-w-4xl">
      <div>
        <h1 className="text-2xl font-bold text-white mb-1">Simulate</h1>
        <p className="text-sm text-gray-500">Create and remove fake test data, then visualise it on the map.</p>
      </div>

      {/* ══ MAP ════════════════════════════════════════════════════════════════ */}
      <section className="rounded-2xl border border-gray-700 bg-gray-900 overflow-hidden">
        <div className="px-6 pt-5 pb-4 space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-semibold text-white">Live Map</h2>
            <div className="flex items-center gap-4 text-xs text-gray-400">
              <span><span className="inline-block w-2 h-2 rounded-full bg-green-500 mr-1" />Rider pickup</span>
              <span><span className="inline-block w-2 h-2 rounded-full bg-red-500 mr-1" />Rider destination</span>
              <span><span className="inline-block w-2 h-2 rounded-full bg-indigo-500 mr-1" />Driver (active)</span>
              <span><span className="inline-block w-2 h-2 rounded-full bg-gray-500 mr-1" />Driver (inactive)</span>
            </div>
          </div>

          {/* Time slider */}
          <div className="space-y-1">
            <div className="flex items-center justify-between text-xs text-gray-400">
              <span>Now</span>
              <span className="font-semibold text-white">
                {timeLabel}
                {simDrivers.length > 0 && (
                  <span className="ml-2 text-indigo-400">
                    — {activeDriverCount}/{simDrivers.length} driver{simDrivers.length !== 1 ? 's' : ''} active
                  </span>
                )}
              </span>
              <span>+{SLIDER_HOURS}h</span>
            </div>
            <input
              type="range"
              min={0}
              max={SLIDER_HOURS * 60}
              step={5}
              value={sliderMin}
              onChange={e => setSliderMin(Number(e.target.value))}
              className="w-full accent-indigo-500"
            />
          </div>
        </div>

        <div style={{ height: 420 }}>
          <SimulationMap riders={mapRiders} drivers={mapDrivers} currentTime={currentTime} />
        </div>
      </section>

      {/* ══ RIDERS ════════════════════════════════════════════════════════════ */}
      <section className="rounded-2xl border border-gray-700 bg-gray-900 p-6 space-y-6">
        <h2 className="text-lg font-semibold text-white">Riders</h2>

        <div className="rounded-xl border border-gray-700 bg-gray-800/60 p-4 space-y-3">
          <p className="text-xs font-semibold uppercase tracking-wider text-indigo-400">Random Generator</p>
          <div className="flex items-end gap-4">
            <div className="w-32">
              <label className={labelCls}>Count</label>
              <input
                type="number" min={1} max={20} value={riderCount}
                onChange={e => setRiderCount(Math.max(1, Math.min(20, parseInt(e.target.value) || 1)))}
                className={inputCls}
              />
            </div>
            <button
              onClick={generateRandomRiders}
              disabled={riderLoading}
              className="rounded-lg bg-indigo-600 px-5 py-2 text-sm font-semibold text-white hover:bg-indigo-500 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
            >
              {riderLoading ? 'Generating…' : `Generate ${riderCount} Rider${riderCount > 1 ? 's' : ''}`}
            </button>
          </div>
          {riderError && <ErrorBox message={riderError} />}
        </div>

        <details className="group">
          <summary className="cursor-pointer text-xs font-semibold uppercase tracking-wider text-gray-400 hover:text-white list-none flex items-center gap-2">
            <span className="transition-transform group-open:rotate-90">▶</span>
            Manual Entry
          </summary>
          <form onSubmit={submitManualRider} className="mt-4 space-y-3">
            <div>
              <label className={labelCls}>Name (optional)</label>
              <input type="text" value={manualRiderName} onChange={e => setManualRiderName(e.target.value)} className={inputCls} placeholder="Auto-generated if blank" />
            </div>
            <div>
              <label className={labelCls}>Pickup Address</label>
              <input type="text" required value={manualPickup} onChange={e => setManualPickup(e.target.value)} className={inputCls} placeholder="123 Main St, New York, NY" />
            </div>
            <div>
              <label className={labelCls}>Destination Address</label>
              <input type="text" required value={manualDest} onChange={e => setManualDest(e.target.value)} className={inputCls} placeholder="456 Park Ave, New York, NY" />
            </div>
            <button type="submit" disabled={manualRiderLoading} className="rounded-lg bg-gray-700 px-4 py-2 text-sm font-semibold text-white hover:bg-gray-600 disabled:opacity-60 transition-colors">
              {manualRiderLoading ? 'Creating…' : 'Create Rider'}
            </button>
            {manualRiderError && <ErrorBox message={manualRiderError} />}
          </form>
        </details>

        {simRiders.length > 0 && (
          <div className="space-y-2">
            <p className="text-xs font-semibold uppercase tracking-wider text-gray-400">Active ({simRiders.length})</p>
            {simRiders.map(r => (
              <div key={r.userId} className="flex items-start justify-between rounded-lg border border-gray-700 bg-gray-800 px-4 py-3 gap-4">
                <div className="min-w-0">
                  <p className="text-sm font-medium text-white truncate">{r.name}</p>
                  <p className="text-xs text-gray-400 truncate"><span className="text-green-400">↑</span> {r.originAddress}</p>
                  <p className="text-xs text-gray-400 truncate"><span className="text-red-400">↓</span> {r.destAddress}</p>
                </div>
                <button
                  onClick={() => removeRider(r)}
                  disabled={removingRiderId === r.userId}
                  className="shrink-0 rounded-md border border-red-700 px-3 py-1 text-xs text-red-400 hover:bg-red-900/40 disabled:opacity-50 transition-colors"
                >
                  {removingRiderId === r.userId ? '…' : 'Remove'}
                </button>
              </div>
            ))}
          </div>
        )}
      </section>

      {/* ══ DRIVERS ══════════════════════════════════════════════════════════ */}
      <section className="rounded-2xl border border-gray-700 bg-gray-900 p-6 space-y-6">
        <h2 className="text-lg font-semibold text-white">Drivers</h2>

        <div className="rounded-xl border border-gray-700 bg-gray-800/60 p-4 space-y-3">
          <p className="text-xs font-semibold uppercase tracking-wider text-indigo-400">Random Generator</p>
          <div className="flex items-end gap-4">
            <div className="w-32">
              <label className={labelCls}>Count</label>
              <input
                type="number" min={1} max={20} value={driverCount}
                onChange={e => setDriverCount(Math.max(1, Math.min(20, parseInt(e.target.value) || 1)))}
                className={inputCls}
              />
            </div>
            <button
              onClick={generateRandomDrivers}
              disabled={driverLoading}
              className="rounded-lg bg-indigo-600 px-5 py-2 text-sm font-semibold text-white hover:bg-indigo-500 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
            >
              {driverLoading ? 'Generating…' : `Generate ${driverCount} Driver${driverCount > 1 ? 's' : ''}`}
            </button>
          </div>
          {driverError && <ErrorBox message={driverError} />}
        </div>

        <details className="group">
          <summary className="cursor-pointer text-xs font-semibold uppercase tracking-wider text-gray-400 hover:text-white list-none flex items-center gap-2">
            <span className="transition-transform group-open:rotate-90">▶</span>
            Manual Entry
          </summary>
          <form onSubmit={submitManualDriver} className="mt-4 space-y-3">
            <div>
              <label className={labelCls}>Name (optional)</label>
              <input type="text" value={manualDriverName} onChange={e => setManualDriverName(e.target.value)} className={inputCls} placeholder="Auto-generated if blank" />
            </div>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <div>
                <label className={labelCls}>Start Address</label>
                <input type="text" required value={manualStart} onChange={e => setManualStart(e.target.value)} className={inputCls} placeholder="789 Broadway, New York, NY" />
              </div>
              <div>
                <label className={labelCls}>Destination Address</label>
                <input type="text" required value={manualDriverDest} onChange={e => setManualDriverDest(e.target.value)} className={inputCls} placeholder="101 5th Ave, New York, NY" />
              </div>
            </div>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
              <div>
                <label className={labelCls}>Depart Time</label>
                <input type="datetime-local" required value={manualDepart} onChange={e => setManualDepart(e.target.value)} className={inputCls} />
              </div>
              <div>
                <label className={labelCls}>Arrive By</label>
                <input type="datetime-local" required value={manualArriveBy} onChange={e => setManualArriveBy(e.target.value)} className={inputCls} />
              </div>
              <div>
                <label className={labelCls}>Flex (min)</label>
                <input type="number" min={0} max={120} value={manualFlex} onChange={e => setManualFlex(e.target.value)} className={inputCls} />
              </div>
            </div>
            <button type="submit" disabled={manualDriverLoading} className="rounded-lg bg-gray-700 px-4 py-2 text-sm font-semibold text-white hover:bg-gray-600 disabled:opacity-60 transition-colors">
              {manualDriverLoading ? 'Creating…' : 'Create Driver'}
            </button>
            {manualDriverError && <ErrorBox message={manualDriverError} />}
          </form>
        </details>

        {simDrivers.length > 0 && (
          <div className="space-y-2">
            <p className="text-xs font-semibold uppercase tracking-wider text-gray-400">Active ({simDrivers.length})</p>
            {simDrivers.map(d => {
              const active = currentTime >= d.startTime && currentTime <= d.endTime;
              return (
                <div key={d.userId} className={`flex items-start justify-between rounded-lg border px-4 py-3 gap-4 ${active ? 'border-indigo-700 bg-indigo-950/40' : 'border-gray-700 bg-gray-800'}`}>
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <p className="text-sm font-medium text-white truncate">{d.name}</p>
                      <span className={`text-xs px-1.5 py-0.5 rounded-full ${active ? 'bg-indigo-600 text-white' : 'bg-gray-700 text-gray-400'}`}>
                        {active ? 'active' : 'inactive'}
                      </span>
                    </div>
                    <p className="text-xs text-gray-400 truncate"><span className="text-green-400">↑</span> {d.startAddress}</p>
                    <p className="text-xs text-gray-400 truncate"><span className="text-red-400">↓</span> {d.destAddress}</p>
                    <p className="text-xs text-gray-500">
                      {d.startTime.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })} →{' '}
                      {d.endTime.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                    </p>
                  </div>
                  <button
                    onClick={() => removeDriver(d)}
                    disabled={removingDriverId === d.userId}
                    className="shrink-0 rounded-md border border-red-700 px-3 py-1 text-xs text-red-400 hover:bg-red-900/40 disabled:opacity-50 transition-colors"
                  >
                    {removingDriverId === d.userId ? '…' : 'Remove'}
                  </button>
                </div>
              );
            })}
          </div>
        )}
      </section>
    </div>
  );
}
