'use client';

import { useEffect, useRef } from 'react';
import type { Map as LeafletMap } from 'leaflet';

export interface MapRider {
  userId: string;
  name: string;
  originLat: number;
  originLng: number;
  originAddress: string;
  destLat: number;
  destLng: number;
  destAddress: string;
}

export interface MapDriver {
  userId: string;
  name: string;
  startLat: number;
  startLng: number;
  startAddress: string;
  destLat: number;
  destLng: number;
  destAddress: string;
  startTime: Date;
  endTime: Date;
}

interface Props {
  riders: MapRider[];
  drivers: MapDriver[];
  currentTime: Date;
}

export default function SimulationMap({ riders, drivers, currentTime }: Props) {
  const containerRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<LeafletMap | null>(null);
  const layerGroupRef = useRef<ReturnType<typeof import('leaflet')['layerGroup']> | null>(null);

  // Initialise map once
  useEffect(() => {
    if (mapRef.current || !containerRef.current) return;

    (async () => {
      const L = (await import('leaflet')).default;

      // Leaflet default icon path fix for webpack
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      delete (L.Icon.Default.prototype as any)._getIconUrl;
      L.Icon.Default.mergeOptions({
        iconRetinaUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon-2x.png',
        iconUrl:       'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon.png',
        shadowUrl:     'https://unpkg.com/leaflet@1.9.4/dist/images/marker-shadow.png',
      });

      const map = L.map(containerRef.current!).setView([40.7128, -74.0060], 11);
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '© OpenStreetMap contributors',
      }).addTo(map);

      mapRef.current = map;
      layerGroupRef.current = L.layerGroup().addTo(map);
    })();

    return () => {
      mapRef.current?.remove();
      mapRef.current = null;
      layerGroupRef.current = null;
    };
  }, []);

  // Redraw markers/lines whenever data or time changes
  useEffect(() => {
    if (!mapRef.current || !layerGroupRef.current) return;

    (async () => {
      const L = (await import('leaflet')).default;
      const group = layerGroupRef.current!;
      group.clearLayers();

      const ts = currentTime.getTime();

      const makeCircle = (lat: number, lng: number, color: string, radius = 8) =>
        L.circleMarker([lat, lng], {
          radius,
          fillColor: color,
          color: '#fff',
          weight: 1.5,
          opacity: 1,
          fillOpacity: 0.9,
        });

      // ── Riders ──────────────────────────────────────────────────────────────
      for (const r of riders) {
        // pickup
        makeCircle(r.originLat, r.originLng, '#22c55e')
          .bindTooltip(`<b>${r.name}</b><br>Pickup: ${r.originAddress}`, { sticky: true })
          .addTo(group);

        // destination
        makeCircle(r.destLat, r.destLng, '#ef4444')
          .bindTooltip(`<b>${r.name}</b><br>Destination: ${r.destAddress}`, { sticky: true })
          .addTo(group);

        // connecting line (dashed)
        L.polyline([[r.originLat, r.originLng], [r.destLat, r.destLng]], {
          color: '#22c55e',
          weight: 2,
          opacity: 0.6,
          dashArray: '6 4',
        }).addTo(group);
      }

      // ── Drivers ─────────────────────────────────────────────────────────────
      for (const d of drivers) {
        const active = ts >= d.startTime.getTime() && ts <= d.endTime.getTime();
        const color  = active ? '#6366f1' : '#4b5563';
        const alpha  = active ? 0.9 : 0.35;

        // start
        makeCircle(d.startLat, d.startLng, color)
          .setStyle({ fillOpacity: alpha, opacity: alpha })
          .bindTooltip(
            `<b>${d.name}</b><br>Start: ${d.startAddress}<br>${active ? '🟢 Active' : '⚫ Inactive'}`,
            { sticky: true }
          )
          .addTo(group);

        // destination
        makeCircle(d.destLat, d.destLng, '#a855f7')
          .setStyle({ fillOpacity: alpha, opacity: alpha })
          .bindTooltip(
            `<b>${d.name}</b><br>Dest: ${d.destAddress}`,
            { sticky: true }
          )
          .addTo(group);

        // route line
        L.polyline([[d.startLat, d.startLng], [d.destLat, d.destLng]], {
          color,
          weight: active ? 3 : 1.5,
          opacity: active ? 0.8 : 0.3,
        }).addTo(group);
      }

      // Auto-fit bounds if there are any points
      const allLatLngs: [number, number][] = [
        ...riders.flatMap(r => [[r.originLat, r.originLng], [r.destLat, r.destLng]] as [number, number][]),
        ...drivers.flatMap(d => [[d.startLat, d.startLng], [d.destLat, d.destLng]] as [number, number][]),
      ];
      if (allLatLngs.length > 0) {
        mapRef.current!.fitBounds(allLatLngs, { padding: [40, 40], maxZoom: 13 });
      }
    })();
  }, [riders, drivers, currentTime]);

  return (
    <>
      {/* Leaflet CSS */}
      <link
        rel="stylesheet"
        href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
      />
      <div ref={containerRef} style={{ height: '100%', width: '100%' }} />
    </>
  );
}
