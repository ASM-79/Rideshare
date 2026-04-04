import { type ClientSchema, a, defineData } from '@aws-amplify/backend';

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

// Mirrors the two Cognito user pool groups defined in auth/resource.ts.
// Stored on the User record so the iOS client can gate UI without a group API call.
const UserRole = a.enum(['RIDER', 'DRIVER']);

// Lifecycle of a ride request before a driver is matched.
const RequestStatus = a.enum(['REQUESTED', 'MATCHED', 'CANCELLED']);

// Full ride state machine: MATCHED → DRIVER_EN_ROUTE → IN_PROGRESS → COMPLETED
const RideStatus = a.enum([
  'MATCHED',
  'DRIVER_EN_ROUTE',
  'IN_PROGRESS',
  'COMPLETED',
]);

// ---------------------------------------------------------------------------
// Schema
// ---------------------------------------------------------------------------

const schema = a.schema({
  UserRole,
  RequestStatus,
  RideStatus,

  // -------------------------------------------------------------------------
  // User
  // One record per Cognito identity. Created during onboarding after sign-up.
  // Authorization:
  //   - owner (the user themselves) has full CRUD on their own record
  //   - any authenticated user can read profiles (needed for ride context UI)
  // -------------------------------------------------------------------------
  User: a
    .model({
      email: a.string().required(),
      name: a.string().required(),
      role: a.ref('UserRole').required(),
      phone: a.string(),
    })
    .authorization((allow) => [
      allow.owner(),
      allow.authenticated().to(['read']),
    ]),

  // -------------------------------------------------------------------------
  // DriverProfile
  // One record per driver. Created when a driver completes onboarding.
  // Authorization:
  //   - owner (the driver) has full CRUD
  //   - any authenticated user can read (riders need driver details when matched)
  // -------------------------------------------------------------------------
  DriverProfile: a
    .model({
      userId: a.string().required(),
      isOnline: a.boolean().required(),
      vehicleMake: a.string().required(),
      vehicleModel: a.string().required(),
      vehiclePlate: a.string().required(),
      rating: a.float(),
      totalRides: a.integer(),
    })
    .authorization((allow) => [
      allow.owner(),
      allow.authenticated().to(['read']),
    ]),

  // -------------------------------------------------------------------------
  // RideRequest
  // Created by a rider. Drivers read REQUESTED records to find work.
  // Authorization:
  //   - owner (the rider) has full CRUD
  //   - drivers group can read and update (update needed to claim the request)
  // -------------------------------------------------------------------------
  RideRequest: a
    .model({
      riderId: a.string().required(),
      originLat: a.float().required(),
      originLng: a.float().required(),
      originAddress: a.string().required(),
      destLat: a.float().required(),
      destLng: a.float().required(),
      destAddress: a.string().required(),
      status: a.ref('RequestStatus').required(),
    })
    .authorization((allow) => [
      allow.owner(),
      allow.groups(['drivers']).to(['read', 'update']),
    ]),

  // -------------------------------------------------------------------------
  // Ride
  // Created when a driver is matched. Both parties update status as the ride
  // progresses through the state machine.
  // Authorization:
  //   - riderId field owner: the rider referenced in riderId has full CRUD
  //   - driverId field owner: the driver referenced in driverId has full CRUD
  // Note: ownerDefinedIn expects the field to store the Cognito user sub/username.
  // -------------------------------------------------------------------------
  Ride: a
    .model({
      rideRequestId: a.string().required(),
      driverId: a.string().required(),
      riderId: a.string().required(),
      status: a.ref('RideStatus').required(),
      driverETA: a.integer(),
      startedAt: a.datetime(),
      completedAt: a.datetime(),
      fareEstimate: a.float(),
    })
    .authorization((allow) => [
      allow.ownerDefinedIn('riderId'),
      allow.ownerDefinedIn('driverId'),
    ]),

  // -------------------------------------------------------------------------
  // DriverLocation
  // Written frequently by the driver app to publish current position.
  // In MVP, any authenticated rider can read all driver locations.
  // Post-MVP: tighten to riders who have an active Ride with that driver.
  // Authorization:
  //   - owner (the driver) has full CRUD
  //   - any authenticated user can read (MVP scope — tighten post-MVP)
  // Real-time: AppSync subscriptions on this model power live map updates.
  // -------------------------------------------------------------------------
  DriverLocation: a
    .model({
      driverId: a.string().required(),
      lat: a.float().required(),
      lng: a.float().required(),
      heading: a.float(),
    })
    .authorization((allow) => [
      allow.owner(),
      allow.authenticated().to(['read']),
    ]),
});

export type Schema = ClientSchema<typeof schema>;

export const data = defineData({
  schema,
  authorizationModes: {
    // userPool is required when using owner-based and group-based rules.
    // identityPool (guest) access is intentionally disabled for all models.
    defaultAuthorizationMode: 'userPool',
  },
});
