import type { Handler } from 'aws-lambda';
import { Amplify } from 'aws-amplify';
import { generateClient } from 'aws-amplify/data';
import type { Schema } from '../../data/resource';

// ---------------------------------------------------------------------------
// Amplify client — IAM auth so the Lambda can write on behalf of the system
// ---------------------------------------------------------------------------

Amplify.configure({
  API: {
    GraphQL: {
      endpoint: process.env.AMPLIFY_DATA_GRAPHQL_ENDPOINT!,
      region: process.env.AWS_REGION!,
      defaultAuthMode: 'iam',
    },
  },
});

const client = generateClient<Schema>({ authMode: 'iam' });

// ---------------------------------------------------------------------------
// Types
// ---------------------------------------------------------------------------

interface DispatchRideEvent {
  rideRequestId: string;
  originLat: number;
  originLng: number;
}

interface DispatchRideResult {
  matched: boolean;
  rideId?: string;
  driverId?: string;
  message: string;
}

// ---------------------------------------------------------------------------
// Handler
// ---------------------------------------------------------------------------

export const handler: Handler<DispatchRideEvent, DispatchRideResult> = async (event) => {
  const { rideRequestId, originLat, originLng } = event;
  console.log('dispatchRide invoked', JSON.stringify(event));

  // 1. Fetch the RideRequest to get rider ID + destination
  const { data: rideReq, errors: reqErrors } =
    await client.models.RideRequest.get({ id: rideRequestId });

  if (reqErrors || !rideReq) {
    console.error('RideRequest fetch failed', reqErrors);
    return { matched: false, message: 'RideRequest not found.' };
  }

  if (rideReq.status !== 'REQUESTED') {
    return { matched: false, message: `RideRequest already in status: ${rideReq.status}` };
  }

  // 2. List all online DriverProfiles
  const { data: profiles, errors: profileErrors } =
    await client.models.DriverProfile.list({
      filter: { isOnline: { eq: true } },
    });

  if (profileErrors || !profiles.length) {
    console.warn('No online drivers found');
    return { matched: false, message: 'No drivers available.' };
  }

  // 3. Fetch their latest DriverLocation records
  const locationResults = await Promise.all(
    profiles.map(async (p) => {
      const { data: locs } = await client.models.DriverLocation.list({
        filter: { driverId: { eq: p.userId } },
      });
      const loc = locs?.[0];
      if (!loc) return null;
      return {
        profile: p,
        location: loc,
        distanceKm: haversineKm(originLat, originLng, loc.lat, loc.lng),
      };
    })
  );

  // 4. Pick nearest driver
  const candidates = locationResults.filter(Boolean) as NonNullable<(typeof locationResults)[0]>[];
  if (!candidates.length) {
    return { matched: false, message: 'No driver locations on record.' };
  }

  candidates.sort((a, b) => a.distanceKm - b.distanceKm);
  const best = candidates[0];

  // 5. Create Ride record
  const eta = Math.ceil(best.distanceKm / 0.5); // rough ~30 km/h in traffic
  const fare = Math.max(5, best.distanceKm * 1.8);

  const { data: ride, errors: rideErrors } = await client.models.Ride.create({
    rideRequestId,
    driverId: best.profile.userId,
    riderId: rideReq.riderId,
    status: 'MATCHED',
    driverETA: eta,
    fareEstimate: parseFloat(fare.toFixed(2)),
  });

  if (rideErrors || !ride) {
    console.error('Ride creation failed', rideErrors);
    return { matched: false, message: 'Failed to create Ride record.' };
  }

  // 6. Update RideRequest status to MATCHED
  await client.models.RideRequest.update({
    id: rideRequestId,
    status: 'MATCHED',
  });

  console.log(`Matched rider ${rideReq.riderId} → driver ${best.profile.userId}, rideId=${ride.id}`);

  return {
    matched: true,
    rideId: ride.id,
    driverId: best.profile.userId,
    message: `Matched. ETA ${eta} min, $${fare.toFixed(2)} estimated fare.`,
  };
};

// ---------------------------------------------------------------------------
// Haversine distance
// ---------------------------------------------------------------------------

function haversineKm(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const R = 6371;
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLng = ((lng2 - lng1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((lat1 * Math.PI) / 180) *
      Math.cos((lat2 * Math.PI) / 180) *
      Math.sin(dLng / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}
