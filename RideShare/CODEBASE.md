# RideShare — Complete Codebase & Architecture Guide

This document explains every file in the project, every AWS resource that was created,
how they are all connected, and exactly what happens — line by line — when a user
taps something in the app.

---

## Table of Contents

1. [Project Structure Overview](#1-project-structure-overview)
2. [AWS Resources — Exact Names & IDs](#2-aws-resources--exact-names--ids)
3. [Backend Files (Amplify)](#3-backend-files-amplify)
4. [iOS App Files — Every File Explained](#4-ios-app-files--every-file-explained)
5. [How Everything Connects](#5-how-everything-connects)
6. [Complete User Journey Walkthrough](#6-complete-user-journey-walkthrough)
7. [Data Flow Diagrams](#7-data-flow-diagrams)

---

## 1. Project Structure Overview

```
RideShare/                          ← Xcode iOS app
├── App/                            ← Entry point & navigation
├── Models/                         ← Swift data structs (mirrors backend schema)
├── Services/                       ← All network/AWS calls live here
├── ViewModels/                     ← Business logic, state management
├── Features/
│   ├── Auth/                       ← Login, Sign Up, Role Selection screens
│   ├── Rider/                      ← Rider map + ride request flow
│   ├── Driver/                     ← Driver map + accept/advance ride flow
│   ├── Ride/                       ← Active trip screen (shared)
│   └── Map/                        ← Shared MapKit component
amplify/                            ← AWS backend definition (TypeScript)
├── auth/                           ← Cognito configuration
├── data/                           ← AppSync GraphQL schema
├── functions/dispatchRide/         ← Lambda function for ride matching
└── backend.ts                      ← Wires everything together
amplify_outputs.json                ← Generated config (connects iOS app to AWS)
```

---

## 2. AWS Resources — Exact Names & IDs

These are the real resources running in your AWS account right now.

### Region
All resources are in: **us-east-1 (N. Virginia)**

---

### Cognito — Authentication
| Resource | Value |
|----------|-------|
| User Pool ID | `us-east-1_r10oPQX7k` |
| User Pool Client ID | `2lbkh0uqbqfbhikhattsollp41` |
| Identity Pool ID | `us-east-1:723a557d-9be5-4f47-9de9-0d3a902c1c3e` |
| Groups | `riders`, `drivers` |

**What it does:** Stores every user account. When someone signs up with email + password,
a record is created here. The User Pool Client ID is what the iOS app uses to talk to Cognito.
The Identity Pool is used to grant temporary AWS credentials to logged-in users
(needed for IAM-authorized AppSync calls).

**Find it:** AWS Console → Cognito → User pools → `us-east-1_r10oPQX7k`

---

### AppSync — GraphQL API
| Resource | Value |
|----------|-------|
| API ID | `eedcseipjbekpm7hzavlxcs6ve` |
| GraphQL Endpoint | `https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql` |
| Default Auth | Cognito User Pools (JWT token) |
| Secondary Auth | IAM (used by Lambda) |

**What it does:** The single API endpoint for ALL data operations in the app.
Every read, write, and real-time subscription goes through this URL.
AppSync auto-generates CRUD operations for every model in the schema.

**Find it:** AWS Console → AppSync → APIs → `amplifyData`

---

### DynamoDB — Database Tables
Amplify-generated tables follow the pattern `ModelName-<apiId>-NONE`.
The `DriverRoute` table was created manually and is named simply `DriverRoute`.

| Table | Stores |
|-------|--------|
| `User-eedcseipjbekpm7hzavlxcs6ve-NONE` | One record per signed-up user |
| `DriverProfile-eedcseipjbekpm7hzavlxcs6ve-NONE` | Driver vehicle info, online status |
| `RideRequest-eedcseipjbekpm7hzavlxcs6ve-NONE` | Every ride request a rider creates |
| `Ride-eedcseipjbekpm7hzavlxcs6ve-NONE` | Active/completed rides (matched rider+driver) |
| `DriverLocation-eedcseipjbekpm7hzavlxcs6ve-NONE` | GPS coordinates, updated every 5 seconds |
| `DriverRoute` | Driver-scheduled routes with times and flexibility |

**Find them:** AWS Console → DynamoDB → Tables

#### DriverRoute GSI
The `DriverRoute` table has a Global Secondary Index named **`byDriver`** with partition key `driverId`.
This allows efficient querying of all scheduled routes for a specific driver.

---

### Lambda — dispatchRide Function
| Resource | Value |
|----------|-------|
| Function name | `dispatchRide-<stack-suffix>` |
| Runtime | Node.js |
| Trigger | Called by iOS app via AppSync |
| Environment variable | `AMPLIFY_DATA_GRAPHQL_ENDPOINT` = the AppSync URL above |

**What it does:** Server-side ride matching. Finds the nearest online driver to a pickup
location, creates a Ride record, and updates the RideRequest status to MATCHED.

**Find it:** AWS Console → Lambda → search `dispatchRide`

---

### CloudFormation — The Stack
Everything above was created by one CloudFormation stack. Find it by searching for
`rideshare` or `themagendrans` in:

AWS Console → CloudFormation → Stacks

Click the stack → **Resources** tab to see every AWS resource with direct links.

---

## 3. Backend Files (Amplify)

These TypeScript files **define** your AWS infrastructure. When you run
`npx ampx sandbox`, Amplify reads these files and creates/updates the real AWS resources.

---

### `amplify/backend.ts`
**The root of the backend.** Imports auth, data, and the Lambda and wires them together.

```
auth ──┐
data ──┼──► defineBackend() ──► CloudFormation stack
dispatchRide ──┘
```

Also does two critical things:
1. Grants the `dispatchRide` Lambda permission to call AppSync (query + mutate)
2. Injects the AppSync endpoint URL into the Lambda as an environment variable

Without this file, nothing is connected. It's the glue.

---

### `amplify/auth/resource.ts`
**Defines the Cognito User Pool.**

```typescript
loginWith: { email: true }       // users sign in with email, not username
groups: ['riders', 'drivers']    // two groups that gate authorization rules
```

These two groups matter a lot. When a driver is in the `drivers` group, AppSync
automatically allows them to read and update RideRequest records. Riders can't do that.
The groups are enforced at the database level, not in app code.

---

### `amplify/data/resource.ts`
**The most important backend file. Defines all 5 database tables and their rules.**

#### Enums
- `UserRole`: RIDER | DRIVER — stored on the User record
- `RequestStatus`: REQUESTED | MATCHED | CANCELLED — lifecycle of a RideRequest
- `RideStatus`: MATCHED | DRIVER_EN_ROUTE | IN_PROGRESS | COMPLETED — lifecycle of a Ride

#### Models (each becomes a DynamoDB table + AppSync CRUD operations)

**User**
```
id, email, name, role, phone
```
- Owner (the user themselves) can read/write their own record
- Any authenticated user can read (needed to show rider info to driver and vice versa)
- Created once during onboarding after role selection

**DriverProfile**
```
id, userId, isOnline, vehicleMake, vehicleModel, vehiclePlate, rating, totalRides
```
- Owner (the driver) can read/write
- Any authenticated user can read (riders need driver details when matched)
- `isOnline` is the flag the dispatch system queries

**RideRequest**
```
id, riderId, originLat, originLng, originAddress, destLat, destLng, destAddress, status
```
- Owner (rider) has full control
- `drivers` GROUP can read and update (drivers read REQUESTED ones, update to MATCHED)
- This is the pre-match state of a ride

**Ride**
```
id, rideRequestId, driverId, riderId, status, driverETA, startedAt, completedAt, fareEstimate
```
- Both `riderId` AND `driverId` are owners — both have full CRUD
- This is the active ride after a driver is matched
- Status machine: MATCHED → DRIVER_EN_ROUTE → IN_PROGRESS → COMPLETED

**DriverLocation**
```
id, driverId, lat, lng, heading
```
- Owner (driver) writes to this every 5 seconds
- Any authenticated user can read (riders watch this for live driver tracking)
- This table gets written to the most frequently

---

### `amplify/functions/dispatchRide/resource.ts`
Registers the Lambda function with Amplify. Points to `handler.ts` as the entry point.
This is just the declaration — the actual logic is in `handler.ts`.

---

### `amplify/functions/dispatchRide/handler.ts`
**The real dispatch logic.** This is a Node.js Lambda function that runs in AWS (not on the phone).

Step by step what it does when invoked:
1. Receives `{ rideRequestId, originLat, originLng }` as input
2. Calls AppSync to fetch the RideRequest record (verifies it exists and is REQUESTED)
3. Calls AppSync to list all DriverProfiles where `isOnline = true``
4. For each online driver, fetches their latest DriverLocation record
5. Calculates the straight-line distance (Haversine formula) from pickup to each driver
6. Sorts drivers by distance, picks the nearest one
7. Creates a new Ride record in DynamoDB linking the rider and driver
8. Updates the RideRequest status from REQUESTED → MATCHED
9. Returns `{ matched: true, rideId, driverId }` back to the caller

All AppSync calls use **IAM auth** (the Lambda's execution role), not a user token.
This is why `backend.ts` has to explicitly grant the Lambda query+mutation permissions.

---

### `amplify_outputs.json`
**Generated automatically by `npx ampx sandbox`.** The iOS app reads this file at startup.

It contains:
- The Cognito User Pool ID and Client ID (so the app knows where to send sign-in requests)
- The AppSync GraphQL endpoint URL (so the app knows where to send data queries)
- The Identity Pool ID (so logged-in users get temporary AWS credentials)
- The full data schema (used for type-safe queries)

Without this file, `Amplify.configure()` fails and the app has no connection to AWS.

---

## 4. iOS App Files — Every File Explained

---

### `RideShareApp.swift`
**The app's entry point.** The `@main` attribute means iOS starts here.

What it does on launch:
1. Calls `configureAmplify()` — loads `amplify_outputs.json` and initializes the SDK
2. Adds `AWSCognitoAuthPlugin` — handles all Cognito operations
3. Adds `AWSAPIPlugin` — handles all AppSync GraphQL operations
4. Presents `RootView` as the first screen

If `amplify_outputs.json` is missing, the app prints a warning and runs in mock mode.

---

### `App/AppCoordinator.swift`
**The navigation brain of the app.** An `@Observable` class that holds one property: `route`.

```swift
enum AppRoute {
    case splash          // loading screen
    case auth            // not logged in → show Login
    case roleSelection   // logged in but no User record yet
    case rider(user)     // logged in as rider → show RiderMapView
    case driver(user)    // logged in as driver → show DriverMapView
}
```

On app startup, `start()` is called. It checks if there's an active Cognito session.
If yes → fetches the User record → routes to rider or driver map.
If no → routes to auth (Login screen).

All screens that need to navigate call methods on this coordinator:
- `didSignIn(user)` — after successful login
- `needsRoleSelection(...)` — after sign-up (no role yet)
- `didSignOut()` — back to login

---

### `App/RootView.swift`
**The top-level router view.** A simple `switch` on `coordinator.route`.

```
route == .splash        → SplashView (car icon + spinner)
route == .auth          → LoginView
route == .roleSelection → RoleSelectionView
route == .rider(user)   → RiderMapView
route == .driver(user)  → DriverMapView
```

When `route` changes, SwiftUI automatically swaps the visible screen.
The `.task` modifier calls `coordinator.start()` once on appear.

---

### `Models/AppModels.swift`
**Swift representations of your DynamoDB tables.** Every struct here mirrors a
DynamoDB table exactly. Field names must match the GraphQL schema field names
because `Codable` uses them for JSON decoding.

| Swift Struct | DynamoDB Table | Key fields |
|-------------|---------------|-----------|
| `AppUser` | `User-...-NONE` | id, email, name, role |
| `DriverProfile` | `DriverProfile-...-NONE` | userId, isOnline, vehicle info |
| `RideRequest` | `RideRequest-...-NONE` | riderId, origin/dest coords, status |
| `Ride` | `Ride-...-NONE` | driverId, riderId, status, ETA |
| `DriverLocation` | `DriverLocation-...-NONE` | driverId, lat, lng, heading |
| `DriverRoute` | `DriverRoute` | driverId, startTime, endTime, start/dest coords, timeFreedomMinutes, status |

Also defines the enums:
- `UserRole` (.rider / .driver) with raw values "RIDER" / "DRIVER" matching the backend
- `RequestStatus` (.requested / .matched / .cancelled)
- `RideStatus` (.matched / .driverEnRoute / .inProgress / .completed / .cancelled)
- `DriverRouteStatus` (.scheduled / .active / .completed / .cancelled)

The `RideStatus.next` computed property encodes the state machine:
```
matched → driverEnRoute → inProgress → completed (then nil, terminal)
```

`DriverRoute` has two computed properties:
- `startCoordinate` — `CLLocationCoordinate2D` from `startLat`/`startLng`
- `destCoordinate` — `CLLocationCoordinate2D` from `destLat`/`destLng`

---

### `Services/AuthService.swift`
**All Cognito operations.** A singleton (`AuthService.shared`).

Every method is `async throws` — it calls Amplify's auth SDK which calls Cognito over HTTPS.

| Method | What it calls on AWS | Returns |
|--------|---------------------|---------|
| `signUp(email:password:name:)` | `POST /signup` on Cognito | Bool — true if email confirmation needed |
| `confirmSignUp(email:code:)` | `POST /confirm_signup` on Cognito | void |
| `signIn(email:password:)` | `POST /initiate_auth` on Cognito | void (stores JWT tokens locally) |
| `signOut()` | Clears local JWT tokens | void |
| `currentUserId()` | Reads cached JWT, returns the Cognito `sub` field | String (UUID) |

After a successful `signIn`, Amplify stores the JWT tokens in the iOS Keychain.
Every subsequent AppSync call automatically includes the `Authorization: Bearer <token>` header.

---

### `Services/UserService.swift`
**CRUD for the User DynamoDB table via AppSync GraphQL.**

When a user signs up and selects a role, `createUser()` is called. This sends:

```graphql
mutation CreateUser($input: CreateUserInput!) {
    createUser(input: $input) {
        id email name role phone
    }
}
```

To the AppSync endpoint: `https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql`

AppSync receives the mutation, runs its resolver, and writes the item to DynamoDB table
`User-eedcseipjbekpm7hzavlxcs6ve-NONE`.

The private `query()` and `mutate()` helpers at the bottom handle the
`Amplify.API.query/mutate` calls and unwrap the `Result<T, Error>` automatically.

---

### `Services/RideService.swift`
**The most complex service. Handles RideRequest, Ride, DriverLocation CRUD AND subscriptions.**

#### Mutations (writes to DynamoDB via AppSync)
- `createRideRequest(...)` — rider requests a ride → writes to `RideRequest` table
- `updateRideRequestStatus(...)` — changes status (REQUESTED → MATCHED → CANCELLED)
- `createRide(...)` — called when a driver is matched → writes to `Ride` table
- `updateRideStatus(...)` — driver advances the ride state machine
- `upsertDriverLocation(...)` — driver's phone writes GPS every 5 seconds

#### Queries (reads from DynamoDB via AppSync)
- `listOpenRideRequests()` — drivers fetch all REQUESTED rides to display
- `getRide(id:)` — fetches a specific ride record
- `listOnlineDriverLocations()` — fetches all driver GPS positions

#### Subscriptions (WebSocket connections to AppSync)
These are real-time. AppSync keeps a WebSocket open and pushes updates to the app.

| Method | Listens for | Used by |
|--------|------------|---------|
| `subscribeToRideUpdates(riderId:)` | Any Ride where riderId matches | Rider's phone |
| `subscribeToDriverRideUpdates(driverId:)` | Any Ride where driverId matches | Driver's phone |
| `subscribeToNewRideRequests()` | Any new RideRequest created | Driver's phone |
| `subscribeToDriverLocation(driverId:)` | DriverLocation updates for a specific driver | Rider's phone |

Subscriptions return `AsyncThrowingStream<T, Error>` — the ViewModel iterates this
stream with `for try await` in a background Task.

---

### `Services/DispatchService.swift`
**The protocol that decouples dispatch strategy from the rest of the app.**

```swift
protocol DispatchService {
    func dispatch(request: RideRequest) async throws -> Ride
}
```

Three implementations:

**MockDispatchService**:
- Waits 1.5 seconds (simulates network delay)
- Returns a fake `Ride` with `driverId = "mock-driver-001"` and ETA = 4 min
- Does NOT talk to AWS at all

**RouteMatchDispatchService** (currently active — the default in `RideRequestViewModel`):
- Calls `DriverRouteService.listScheduledRoutes()` to fetch all SCHEDULED driver routes
- Passes them to `MatchingService.match(request:against:)` to find compatible routes
- Takes the best match (closest detour), calculates ETA and fare estimate
- Calls `RideService.createRide(...)` to create the Ride record in DynamoDB
- Throws `DispatchError.noDriverAvailable` if no routes match

**AmplifyDispatchService** (stub, not active):
- Would call the `dispatchRide` Lambda via AppSync
- Not yet configured

---

### `Services/DriverRouteService.swift` *(new)*
**GraphQL CRUD for the `DriverRoute` DynamoDB table.**

| Method | Operation | Description |
|--------|-----------|-------------|
| `createRoute(...)` | `createDriverRoute` mutation | Driver saves a new scheduled route |
| `listScheduledRoutes()` | `listDriverRoutes` query filtered by status=SCHEDULED | Rider dispatch fetches all active routes |
| `listRoutesForDriver(driverId:)` | `listDriverRoutes` filtered by driverId + status | Driver loads their own upcoming routes |
| `updateRouteStatus(id:status:)` | `updateDriverRoute` mutation | Mark route as active/completed/cancelled |

All calls go to the `DriverRoute` DynamoDB table via AppSync resolvers that were manually configured.

---

### `Services/MatchingService.swift` *(new)*
**Pure Swift matching algorithm — no AWS calls.**

`match(request:against:at:)` takes a `RideRequest` and a list of `DriverRoute` objects and returns the routes that match, sorted by detour distance (best first).

Two checks per route:

**Spatial check** — is the rider's pickup within 2 km of the driver's planned path?
- Treats the driver's route as a straight line from start to destination
- Calculates perpendicular distance from the pickup point to that line segment
- Threshold: `maxDetourKm = 2.0`

**Temporal check** — will the driver be near the pickup at the right time?
- Estimates fraction of the route completed at the pickup point based on distance
- Calculates ETA at pickup: `startTime + (routeDuration × fraction)`
- Checks if the request time falls within `etaAtPickup ± timeFreedomMinutes`

Helper methods:
- `distanceToSegment(point:segStart:segEnd:)` — perpendicular km distance to a line segment
- `haversineKm(from:to:)` — wraps `CLLocation.distance(from:)` and converts to km

---

### `Services/LocationService.swift`
**Wraps CoreLocation to give the driver's phone GPS coordinates.**

When a driver goes online:
1. `requestPermission()` → iOS shows "Allow location access?" dialog
2. `startUpdating()` → CoreLocation starts delivering GPS updates
3. `startPublishingLocation(driverId:)` → starts a background `Task` that:
   - Every 5 seconds: reads `currentLocation`
   - Calls `RideService.upsertDriverLocation(...)` which writes lat/lng to the
     `DriverLocation-...-NONE` DynamoDB table via AppSync

Any rider who has a matched ride receives these updates in real-time via subscription.

The driver marker on the rider's map moves because:
```
Driver's phone GPS → LocationService → RideService.upsertDriverLocation
→ AppSync mutation → DynamoDB write → AppSync subscription fires
→ RideViewModel.driverLocation updates → RideMapView re-renders marker
```

---

### `ViewModels/AuthViewModel.swift`
**Drives the Login/SignUp/RoleSelection screens.**

Holds the form field values (`email`, `password`, `name`, etc.) as `@Observable` state.
Views bind to these properties — when the user types, the ViewModel updates automatically.

Key flows:
- `signIn()` → calls `AuthService.signIn` → on success calls `UserService.getUser`
  → if no DynamoDB record found, sets `needsOnboarding = true` instead of showing an error
  → returns `AppUser` to the view → view calls `coordinator.didSignIn(user)`
- `signUp()` → calls `AuthService.signUp` → if confirmation needed, sets
  `needsConfirmation = true` → SignUpView shows the code entry field
- `confirmSignUp()` → calls `AuthService.confirmSignUp` with the code
- `createUserRecord(role:)` → called from RoleSelectionView → calls
  `AuthService.signIn` + `UserService.createUser` → writes first record to
  `User-...-NONE` DynamoDB table

**`needsOnboarding` flag**: If a user exists in Cognito but has no User record in DynamoDB
(e.g. after a backend redeploy wipes the tables), `signIn()` sets `needsOnboarding = true`
instead of crashing. `LoginView` then routes them to `RoleSelectionView` to recreate their profile.

---

### `ViewModels/RideRequestViewModel.swift`
**Drives the entire rider request flow.**

State it holds:
- `originAddress`, `destAddress`, `originCoordinate`, `destCoordinate` — form input
- `currentRequest: RideRequest?` — the record created in DynamoDB
- `activeRide: Ride?` — set when a driver is matched

`requestRide(riderId:)` is the main action. Step by step:
1. Validates origin + destination are set
2. Calls `RideService.createRideRequest(...)` → writes to `RideRequest` DynamoDB table
3. Calls `dispatchService.dispatch(request:)` → `RouteMatchDispatchService` (real matching)
   - Fetches all SCHEDULED `DriverRoute` records from DynamoDB
   - Runs `MatchingService.match(...)` to find spatially + temporally compatible routes
   - Creates a `Ride` record with the best matched driver
4. Sets `activeRide` with the returned Ride
5. Calls `RideService.updateRideRequestStatus(id, status: .matched)`
6. Starts a subscription: `RideService.subscribeToRideUpdates(riderId:)`
   → any time the Ride record changes in DynamoDB, `activeRide` is updated
   → the UI re-renders automatically

---

### `ViewModels/DriverViewModel.swift`
**Drives the driver's entire flow.**

State additions:
- `scheduledRoutes: [DriverRoute]` — the driver's upcoming scheduled routes (expired ones are auto-removed)

`loadScheduledRoutes(driverId:)`:
- Called on view appear
- Fetches all routes for the driver from DynamoDB, partitions into active vs expired in one pass
- Sets `scheduledRoutes` — used to filter incoming ride requests and show route list in the UI
- Marks expired routes as `.completed` concurrently via `withTaskGroup`

`goOnline(driverId:)`:
1. Sets `isOnline = true`
2. Starts LocationService (GPS updates + publishing to DynamoDB)
3. Calls `RideService.subscribeToNewRideRequests()`
   → opens WebSocket to AppSync
   → incoming REQUESTED RideRequests are filtered through `MatchingService.match`
     against `scheduledRoutes` — only matching requests surface as `pendingRequest`

`acceptRide(driverId:)`:
1. Calls `RideService.createRide(...)` → creates Ride record in DynamoDB
2. Calls `RideService.updateRideRequestStatus(id, .matched)`
3. Starts subscribing to updates on that specific Ride

`advanceRideStatus()`:
1. Gets the next state from `ride.status.next` (the state machine)
2. Calls `RideService.updateRideStatus(id, status: next)`
3. AppSync writes to DynamoDB → subscription fires on rider's phone
4. Both phones update their UI simultaneously

---

### `ViewModels/RideViewModel.swift`
**Shared observer for an active ride.** Used by the rider side to track ride + driver location.

`observeAsRider(riderId:)`:
- Opens subscription on Ride table filtered by riderId
- When ride status changes to .matched or .driverEnRoute, also opens
  a subscription on DriverLocation filtered by driverId
- Any GPS update from the driver's phone flows here → `driverLocation` property updates
  → `RiderMapView` moves the blue car marker on the map

---

### `ViewModels/ScheduleRouteViewModel.swift` *(new)*
**Drives the `ScheduleRouteView` form.**

State: `startAddress`, `destAddress`, `startCoordinate`, `destCoordinate`, `startTime`, `endTime`, `timeFreedomMinutes`

`canSchedule` — true only when both coordinates are set and `endTime > startTime`. Gates the submit button.

`schedule(driverId:)` — calls `DriverRouteService.createRoute(...)` which writes to the `DriverRoute` DynamoDB table. Returns the created `DriverRoute` on success.

---

### `Features/Auth/LoginView.swift`
Simple form: email + password + Sign In button.

Tapping Sign In:
1. Creates a `Task` (async work)
2. Calls `vm.signIn()` on `AuthViewModel`
3. If it returns an `AppUser` → calls `coordinator.didSignIn(user)`
4. If `vm.needsOnboarding == true` → fetches name from Cognito attributes via `AuthService.fetchName()`
   → calls `coordinator.needsRoleSelection(...)` to recreate missing DynamoDB profile
5. `AppCoordinator.route` changes to `.rider(user)` or `.driver(user)`
6. `RootView`'s switch statement activates → map screen slides in

Error handling: if sign-in fails, `vm.errorMessage` is set → red text appears below fields.

---

### `Features/Auth/SignUpView.swift`
Two-phase form:

**Phase 1:** name + email + password + confirm password → tap "Sign Up"
- Calls `vm.signUp()`
- Cognito creates an unconfirmed user and sends a code to the email

**Phase 2** (if `vm.needsConfirmation == true`): confirmation code field appears
- User enters the 6-digit code from email
- Calls `vm.confirmSignUp()`
- On success → calls `coordinator.needsRoleSelection(email:password:name:)`
- `AppCoordinator.route` changes to `.roleSelection` → RoleSelectionView appears

---

### `Features/Auth/RoleSelectionView.swift`
Shown once after account creation OR when an existing user has no DynamoDB record.
Two tappable cards: **Ride** and **Drive**. Role can be changed later from the map screens.

Tapping "Continue":
1. Calls `vm.createUserRecord(role:)` on `AuthViewModel`
2. Signs the user in (using the stored email+password from sign-up)
3. Calls `UserService.createUser(id:email:name:role:)` → AppSync mutation
4. Writes the first record to `User-...-NONE` DynamoDB table
5. The user's Cognito ID (`sub` field) is used as the record's `id`
6. Returns the created `AppUser`
7. Calls `coordinator.didSignIn(user)` → routes to rider or driver map

---

### `Features/Map/RideMapView.swift`
**The shared MapKit component.** All map rendering lives here. Takes these inputs:

```swift
var pickup: CLLocationCoordinate2D?      // green pin
var dropoff: CLLocationCoordinate2D?     // red pin
var driverAnnotation: DriverAnnotation?  // blue car icon
var route: MKRoute?                      // blue polyline
```

It renders nothing about business logic — just draws what it's given.
The `coordKey()` helper converts coordinates to strings for `onChange` tracking
(required because `CLLocationCoordinate2D` has strict concurrency requirements in iOS 26).

`fitAnnotations()` automatically zooms the camera to fit both pickup and dropoff pins.

---

### `Features/Rider/RiderMapView.swift`
**The rider's home screen.** Combines `RideMapView` + `RideRequestViewModel` + `RideViewModel`.

Layout:
```
┌─────────────────────┐
│ Switch to Driver    │  ← topBarLeading toolbar button
│              SignOut│  ← topBarTrailing toolbar button
│    RideMapView      │  ← map fills screen
│  (pins + route)     │
│                     │
├─────────────────────┤
│  "Where to?" btn    │  ← when no active ride
│  OR                 │
│  ActiveTripView     │  ← when ride is matched/in-progress
└─────────────────────┘
```

Tapping "Where to?" opens `RideRequestSheet` as a bottom sheet.
After a ride is requested, `requestVM.activeRide` becomes non-nil → `ActiveTripView` slides up.

`fetchRoute()` uses `MKDirections` to draw the route polyline between pickup and dropoff.
This calls Apple's Maps routing service (not AWS) — it's a free MapKit call.

**"Switch to Driver" button** — calls `UserService.updateRole(userId:role:.driver)` then re-routes via coordinator. Role is persisted in the DynamoDB `User` record.

---

### `Features/Rider/RideRequestSheet.swift`
**The bottom sheet where a rider enters pickup + destination.**

Two text fields with live search powered by `MKLocalSearch` (naturalLanguageQuery).
As the user types, results (`[MKMapItem]`) come back with coordinates already included.
Tapping a result sets both the address string and coordinate directly — no second lookup needed.

**"Use Current Location" button** — uses `RiderLocationFetcher` to get GPS fix + reverse geocode,
fills the pickup field automatically.

Once both coordinates are set, the "Request Ride" button enables.
Tapping it calls the `onConfirm` closure → `RideRequestViewModel.requestRide(riderId:)`.

---

### `Features/Driver/DriverMapView.swift`
**The driver's home screen.**

Layout:
```
┌─────────────────────┐
│ Switch to Rider     │  ← topBarLeading toolbar button
│              SignOut│  ← topBarTrailing toolbar button
│    RideMapView      │
│  (driver sees map)  │
│                     │
├─────────────────────┤
│  No route:          │  ← "Schedule a Route" button
│    Schedule Route   │
│  Route scheduled:   │  ← shows route summary + online toggle
│    start/dest/times │
│  OR IncomingRideCard│  ← when matching request arrives
│  OR Trip panel      │  ← when ride is active
└─────────────────────┘
```

On appear: calls `vm.loadScheduledRoute(driverId:)` to fetch any upcoming scheduled route.

The online toggle only appears when a route is scheduled.
When online, incoming ride requests are filtered against the scheduled route by `MatchingService`.

**"Switch to Rider" button** — calls `UserService.updateRole(userId:role:.rider)` then re-routes via coordinator.

**"Schedule Route" button** — opens `ScheduleRouteView` as a sheet. On completion calls `vm.addScheduledRoute(route)`.

---

### `Features/Driver/ScheduleRouteView.swift` *(new)*
**Sheet where a driver schedules their planned route.**

Fields:
- Start location (text search + "Use Current Location" button)
- Destination (text search)
- Depart after (DatePicker)
- Arrive by (DatePicker)
- Time flexibility ±N min (Stepper, 5–60 min range)

Search uses `MKLocalSearch` with `naturalLanguageQuery` — same approach as `RideRequestSheet`.
The "Schedule Route" button is disabled until both coordinates are set and `endTime > startTime`.

On submit → calls `ScheduleRouteViewModel.schedule(driverId:)` → AppSync `createDriverRoute` mutation → DynamoDB write → returns `DriverRoute` → `DriverMapView` calls `vm.addScheduledRoute(route)`.

---

### `Features/Driver/IncomingRideCard.swift`
**Shown when a new REQUESTED ride appears via subscription.**

Displays:
- Pickup address
- Dropoff address
- Straight-line distance (Haversine formula, display only)
- Accept / Decline buttons

Accept → `DriverViewModel.acceptRide(driverId:)` → creates Ride in DynamoDB
Decline → clears `pendingRequest` → waits for next request

---

### `Features/Ride/ActiveTripView.swift`
**Shown on the rider's screen once a driver is matched.**

Displays:
- Current status with icon (clock / car / arrow / checkmark)
- A 4-step progress bar (Matched → En Route → In Progress → Completed)
- ETA countdown (when driver is en route)
- Fare estimate
- Cancel button (only visible when status is .matched)

Updates automatically because `activeRide` in `RideRequestViewModel` is updated
by the real-time subscription every time the driver advances the ride state.

---

## 5. How Everything Connects

```
iOS App (Swift)
     │
     │  import Amplify
     │
     ▼
amplify_outputs.json ──► Amplify.configure()
     │                         │
     │                    ┌────┴────┐
     │                    │        │
     ▼                    ▼        ▼
AWSCognitoAuthPlugin   AWSAPIPlugin
     │                    │
     ▼                    ▼
Cognito                AppSync GraphQL
us-east-1_r10oPQX7k    eedcseipjbekpm7hzavlxcs6ve
     │                    │
     │                    ├──► DynamoDB (5 Amplify tables + DriverRoute)
     │                    │
     │                    ├──► Lambda (dispatchRide, not yet active)
     │                    │
     │                    └──► WebSocket (subscriptions)
     │
     └──► JWT tokens stored in iOS Keychain
          (auto-attached to every AppSync request)
```

---

## 6. Complete User Journey Walkthrough

### Journey A: Rider Signs Up and Requests a Ride

---

**Step 1: App Launch**

`RideShareApp.init()` runs:
```
amplify_outputs.json is read from app bundle
↓
Amplify.add(AWSCognitoAuthPlugin)    ← registers Cognito handler
Amplify.add(AWSAPIPlugin)            ← registers AppSync handler
Amplify.configure(with: .amplifyOutputs)   ← SDK is ready
↓
RootView appears → calls coordinator.start()
↓
Amplify.Auth.getCurrentUser() is called
↓
No active session → route = .auth
↓
LoginView appears
```

---

**Step 2: Rider taps "Don't have an account? Sign Up"**

```
LoginView.showSignUp = true
↓
SignUpView is pushed onto the NavigationStack
```

---

**Step 3: Rider fills in name, email, password, taps "Sign Up"**

```
SignUpView button action:
  Task { let done = await vm.signUp() }
  ↓
  AuthViewModel.signUp() runs:
    AuthService.signUp(email: "rider@email.com", password: "...", name: "Aasheer")
    ↓
    Amplify.Auth.signUp() is called
    ↓
    HTTPS POST to Cognito: us-east-1_aiTnF9Rqz
    "Create user with this email"
    ↓
    Cognito sends a 6-digit code to rider@email.com
    ↓
    Returns .confirmUser (not .done) → needsConfirmation = true
  ↓
  SignUpView sees vm.needsConfirmation == true
  → confirmation code field appears
```

**What happened in AWS:**
- Cognito: new user created with status UNCONFIRMED
- An email was sent by Cognito's built-in email service

---

**Step 4: Rider enters confirmation code, taps "Verify & Continue"**

```
vm.confirmSignUp() runs:
  AuthService.confirmSignUp(email: "rider@email.com", code: "123456")
  ↓
  Amplify.Auth.confirmSignUp()
  ↓
  HTTPS POST to Cognito: confirms the user
  ↓
  Cognito user status: UNCONFIRMED → CONFIRMED
↓
coordinator.needsRoleSelection(email:password:name:)
↓
AppCoordinator.route = .roleSelection(...)
↓
RoleSelectionView appears
```

**What happened in AWS:**
- Cognito user status changed from UNCONFIRMED to CONFIRMED

---

**Step 5: Rider taps "Ride" card, then "Continue"**

```
vm.createUserRecord(role: .rider) runs:
  ↓
  AuthService.signIn(email:password:) is called
  ↓
  Amplify.Auth.signIn()
  ↓
  Cognito: validates credentials, returns JWT tokens
  (Access Token, ID Token, Refresh Token)
  → stored in iOS Keychain
  ↓
  AuthService.currentUserId() called
  → reads the `sub` field from the JWT
  → returns "a1b2c3d4-e5f6-..." (UUID, this is the user's permanent Cognito ID)
  ↓
  UserService.createUser(id: "a1b2c3d4...", email: "rider@email.com", name: "Aasheer", role: .rider)
  ↓
  Amplify.API.mutate(GraphQLRequest) called
  ↓
  HTTPS POST to AppSync: chfd7pp3czfhlgumala4b5v5ke.appsync-api.us-east-1.amazonaws.com/graphql
  Authorization header: Bearer <JWT ID Token>
  Body: { "query": "mutation CreateUser($input: ...) { createUser(input: $input) { id ... } }", ... }
  ↓
  AppSync validates the JWT with Cognito
  AppSync resolver runs → writes item to DynamoDB:
  Table: User-eedcseipjbekpm7hzavlxcs6ve-NONE
  Item: { id: "a1b2c3d4...", email: "rider@email.com", name: "Aasheer", role: "RIDER", owner: "a1b2c3d4..." }
  ↓
  AppSync returns { id: "a1b2c3d4...", email: ..., name: ..., role: "RIDER" }
  ↓
  Decoded into AppUser struct
↓
coordinator.didSignIn(user: AppUser(id: "a1b2c3d4...", role: .rider))
↓
AppCoordinator.route = .rider(user)
↓
RiderMapView appears
```

**What happened in AWS:**
- Cognito: user is now signed in, JWT stored on device
- DynamoDB `User` table: 1 new item written

---

**Step 6: Rider taps "Where to?"**

```
RiderMapView.showRequestSheet = true
↓
RideRequestSheet appears as bottom sheet
```

---

**Step 7: Rider types pickup address**

```
RideRequestSheet.vm.originAddress changes
↓
search(query:isOrigin:true) is called
↓
MKLocalSearchCompleter.queryFragment = "Cupertino Apple"
↓
Apple Maps autocomplete runs (local, no AWS)
↓
Results appear in list below the text field
```

---

**Step 8: Rider taps an autocomplete result**

```
selectCompletion(completion, isOrigin: true) runs:
  ↓
  MKLocalSearch.Request(completion: completion) created
  ↓
  MKLocalSearch.start() → Apple Maps geocodes the address
  ↓
  Returns MKMapItem with coordinate and address
  ↓
  vm.originAddress = "Apple Park, Cupertino"
  vm.originCoordinate = CLLocationCoordinate2D(lat: 37.334, lng: -122.009)
↓
onChange fires on RiderMapView
↓
fetchRoute() is called (if both coords are set)
↓
MKDirections.Request with source + destination
↓
Apple Maps calculates route (no AWS)
↓
route polyline is drawn on the map
```

---

**Step 9: Rider taps "Request Ride"**

```
RideRequestSheet.onConfirm() called:
  showRequestSheet = false
  Task { await requestVM.requestRide(riderId: "a1b2c3d4...") }
  ↓
  RideRequestViewModel.requestRide() runs:

  [1] RideService.createRideRequest(...) called
      ↓
      Amplify.API.mutate → AppSync → DynamoDB write:
      Table: RideRequest-chfd7pp3czfhlgumala4b5v5ke-NONE
      Item: {
        id: "req-uuid-1234",
        riderId: "a1b2c3d4...",
        originLat: 37.334, originLng: -122.009,
        originAddress: "Apple Park, Cupertino",
        destLat: 37.388, destLng: -122.081,
        destAddress: "Stanford University",
        status: "REQUESTED",
        owner: "a1b2c3d4..."
      }
      ↓
      Returns RideRequest struct

  [2] dispatchService.dispatch(request:) called
      (currently MockDispatchService)
      ↓
      Task.sleep(1.5 seconds) → simulates network
      ↓
      Returns fake Ride {
        id: "ride-uuid-5678",
        rideRequestId: "req-uuid-1234",
        driverId: "mock-driver-001",
        riderId: "a1b2c3d4...",
        status: .matched,
        driverETA: 4,
        fareEstimate: 12.50
      }
      (NOTE: with real dispatch, this would write to DynamoDB)

  [3] activeRide = the Ride struct above
      ↓
      RiderMapView switches from "Where to?" panel → ActiveTripView

  [4] RideService.updateRideRequestStatus("req-uuid-1234", .matched)
      ↓
      AppSync mutation → DynamoDB update:
      Table: RideRequest-...-NONE
      Item: { id: "req-uuid-1234", status: "REQUESTED" → "MATCHED" }

  [5] startRideSubscription(riderId: "a1b2c3d4...") called:
      ↓
      Amplify.API.subscribe(GraphQLRequest) called
      ↓
      WebSocket connection opened to AppSync
      Subscription: "notify me when any Ride with riderId = 'a1b2c3d4...' is updated"
      ↓
      Background Task is now running, waiting for updates
```

**What happened in AWS:**
- DynamoDB `RideRequest` table: 1 new item
- DynamoDB `RideRequest` table: status updated to MATCHED
- AppSync: WebSocket subscription open (rider is now "listening")

---

**Step 10: Rider sees ActiveTripView**

```
requestVM.activeRide != nil → ActiveTripView shows
Displays:
  - "Driver Matched" with orange clock icon
  - 4-step progress bar: [●][ ][ ][ ] (first step filled)
  - "ETA ~4 min"
  - "$12.50 estimated fare"
  - "Cancel Ride" button
```

---

### Journey B: Driver Goes Online and Accepts the Ride

---

**Step 1: Driver logs in (same sign-up flow, chose "Drive")**

Their User record in DynamoDB: `{ role: "DRIVER" }`
AppCoordinator routes to: `DriverMapView`

---

**Step 2: Driver toggles "Online"**

```
Toggle isOn → true
↓
DriverViewModel.goOnline(driverId: "driver-uuid-9999") called:
  ↓
  isOnline = true
  ↓
  LocationService.requestPermission()
  → iOS shows "Allow RideShare to use your location?" dialog
  ↓
  (User taps Allow)
  ↓
  LocationService.startUpdating()
  → CoreLocation starts firing delegate callbacks with GPS coords
  ↓
  LocationService.startPublishingLocation(driverId: "driver-uuid-9999")
  → Background Task starts:
    Every 5 seconds:
      lat = currentLocation.coordinate.latitude   (e.g. 37.350)
      lng = currentLocation.coordinate.longitude  (e.g. -122.020)
      ↓
      RideService.upsertDriverLocation(driverId: "driver-uuid-9999", lat: 37.350, lng: -122.020)
      ↓
      AppSync mutation → DynamoDB write:
      Table: DriverLocation-chfd7pp3czfhlgumala4b5v5ke-NONE
      Item: { id: "loc-uuid", driverId: "driver-uuid-9999", lat: 37.350, lng: -122.020, heading: 270.0 }
  ↓
  RideService.subscribeToNewRideRequests() called:
  → WebSocket to AppSync opened
  → "Notify me whenever ANY new RideRequest is created"
```

**What happens in AWS every 5 seconds:**
- DynamoDB `DriverLocation` table: item written/updated

---

**Step 3: Rider's request fires the driver's subscription**

When the rider tapped "Request Ride" in Step 9 above, a `createRideRequest`
mutation was sent to AppSync. AppSync processes the mutation AND checks:
"Does any active WebSocket subscription care about this?"

```
AppSync processes createRideRequest mutation
↓
Checks all active subscriptions on onCreateRideRequest
↓
Finds the driver's WebSocket connection
↓
Pushes the new RideRequest data over WebSocket to driver's phone
↓
Driver's phone receives it in the background Task:
  for try await request in stream {
    if request.status == .requested {
      pendingRequest = request   ← this fires the UI update
    }
  }
↓
DriverViewModel.pendingRequest is set
↓
DriverMapView re-renders: IncomingRideCard appears
```

---

**Step 4: Driver taps "Accept"**

```
IncomingRideCard.onAccept()
↓
Task { await vm.acceptRide(driverId: "driver-uuid-9999") }
↓
DriverViewModel.acceptRide() runs:

  [1] RideService.createRide(
        rideRequestId: "req-uuid-1234",
        driverId: "driver-uuid-9999",
        riderId: "a1b2c3d4...",
        driverETA: 4,
        fareEstimate: 12.50
      )
      ↓
      AppSync mutation → DynamoDB write:
      Table: Ride-chfd7pp3czfhlgumala4b5v5ke-NONE
      Item: {
        id: "ride-uuid-REAL",
        rideRequestId: "req-uuid-1234",
        driverId: "driver-uuid-9999",
        riderId: "a1b2c3d4...",
        status: "MATCHED",
        driverETA: 4,
        fareEstimate: 12.50
      }
      ↓
      AppSync checks subscriptions:
      Rider has an open subscription: "onUpdateRide where riderId = a1b2c3d4..."
      ↓
      AppSync pushes the new Ride to rider's phone via WebSocket
      ↓
      Rider's phone: requestVM.activeRide updated (though it was already set from mock)

  [2] activeRide = the new real Ride struct
      pendingRequest = nil
      ↓
      IncomingRideCard disappears
      ActiveTripDriverPanel appears

  [3] RideService.updateRideRequestStatus("req-uuid-1234", .matched)

  [4] listenForRideUpdates(driverId: "driver-uuid-9999")
      → Driver's phone opens WebSocket subscription:
        "Notify me when any Ride with driverId = driver-uuid-9999 changes"
```

**What happened in AWS:**
- DynamoDB `Ride` table: 1 new item written
- Both phones now have WebSocket subscriptions watching this Ride record

---

**Step 5: Driver taps "I've Arrived at Pickup"**

```
ActiveTripDriverPanel advance button tapped
↓
vm.advanceRideStatus() called:
  ↓
  ride.status = .matched
  ride.status.next = .driverEnRoute
  ↓
  RideService.updateRideStatus("ride-uuid-REAL", .driverEnRoute)
  ↓
  AppSync mutation → DynamoDB update:
  Table: Ride-...-NONE
  Item: { id: "ride-uuid-REAL", status: "MATCHED" → "DRIVER_EN_ROUTE" }
  ↓
  AppSync checks subscriptions:
  Both rider AND driver have open subscriptions watching this Ride
  ↓
  AppSync pushes update to BOTH phones simultaneously
  ↓
  Rider's phone:
    requestVM.activeRide.status = .driverEnRoute
    ActiveTripView re-renders:
      - "Driver En Route" with blue car icon
      - Progress bar: [●][●][ ][ ]
  ↓
  Driver's phone:
    vm.activeRide.status = .driverEnRoute
    Button changes to "Start Trip"
```

---

**Step 6: Driver taps "Start Trip" → "Complete Trip"**

Same pattern repeats:
- "Start Trip" → status DRIVER_EN_ROUTE → IN_PROGRESS
  - Both phones update instantly
  - Rider sees "Trip In Progress" with green arrow icon
- "Complete Trip" → status IN_PROGRESS → COMPLETED
  - Both phones update
  - Rider sees "Completed" with green checkmark
  - `finishRide()` called on driver side → `activeRide = nil` → back to idle

**What happened in AWS for each tap:**
- DynamoDB `Ride` table: one field updated (`status`)
- AppSync: mutation processed, subscriptions fired, WebSocket push to both phones

---

## 7. Data Flow Diagrams

### Sign In Flow
```
[Phone] → HTTPS → [Cognito us-east-1_aiTnF9Rqz]
         email+password         ↓
                        validates credentials
                                ↓
                        returns JWT tokens
[Phone] ← JWT ←─────────────────┘
  ↓
Store in iOS Keychain
```

### GraphQL Query Flow
```
[Phone]
  ↓
Amplify.API.query(GraphQLRequest)
  ↓ HTTPS POST
[AppSync chfd7pp3czfhlgumala4b5v5ke]
  ↓ validates JWT with Cognito
  ↓ checks authorization rules
  ↓
[DynamoDB User-...-NONE]
  ↓ returns item
[AppSync]
  ↓ JSON response
[Phone] → decoded into Swift struct
```

### Real-Time Subscription Flow
```
[Phone A - Rider]                    [Phone B - Driver]
Amplify.API.subscribe()              calls RideService.updateRideStatus()
  ↓                                    ↓
WebSocket → [AppSync]              HTTPS POST → [AppSync]
             ↓                           ↓
             waiting...           DynamoDB write
                                         ↓
                                  AppSync detects subscription match
                                         ↓
                         WebSocket push → [Phone A - Rider]
                                         ↓
                                  activeRide updates
                                         ↓
                                  SwiftUI re-renders UI
```

### Driver Location Flow (every 5 seconds)
```
[CoreLocation] → GPS coords → [LocationService]
                                    ↓
                              RideService.upsertDriverLocation()
                                    ↓ AppSync mutation
                              [DynamoDB DriverLocation-...-NONE]
                                    ↓ AppSync subscription fires
                              [Rider's Phone WebSocket]
                                    ↓
                              rideVM.driverLocation updated
                                    ↓
                              RideMapView driver marker moves
```

---

## Summary Table — What Happens Where

| User Action | Swift Code | AWS Service | DynamoDB Table |
|-------------|------------|-------------|----------------|
| Sign Up | `AuthService.signUp()` | Cognito | — |
| Confirm Email | `AuthService.confirmSignUp()` | Cognito | — |
| Sign In | `AuthService.signIn()` | Cognito | — |
| Choose Role | `UserService.createUser()` | AppSync | User |
| Request Ride | `RideService.createRideRequest()` | AppSync | RideRequest |
| Dispatch (mock) | `MockDispatchService` | none | none |
| Go Online | `LocationService.startPublishing()` | AppSync (every 5s) | DriverLocation |
| Accept Ride | `RideService.createRide()` | AppSync | Ride |
| Advance Status | `RideService.updateRideStatus()` | AppSync | Ride |
| Real-time updates | `RideService.subscribe*()` | AppSync WebSocket | — (read) |
