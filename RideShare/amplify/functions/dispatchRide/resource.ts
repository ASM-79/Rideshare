import { defineFunction } from '@aws-amplify/backend';

/**
 * dispatchRide — placeholder Lambda for server-side ride matching.
 *
 * MVP: matching is done client-side in RideRequestViewModel.
 * This function exists so the backend surface area is production-ready
 * and the iOS client can invoke it via Amplify.API.post() when real
 * dispatch logic (geospatial nearest-driver, surge pricing, etc.) is added.
 *
 * To wire real dispatch:
 *   1. Grant this function data access in backend.ts (see comment there).
 *   2. Replace the handler stub with AppSync mutation calls.
 *   3. Update RideRequestViewModel to invoke this function instead of
 *      running mock matching locally.
 */
export const dispatchRide = defineFunction({
  name: 'dispatchRide',
  entry: './handler.ts',
});
