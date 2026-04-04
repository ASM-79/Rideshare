import { fetchAuthSession } from 'aws-amplify/auth';

const APPSYNC_URL =
  'https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql';

async function gqlRequest(
  query: string,
  variables?: Record<string, unknown>
): Promise<{ data?: Record<string, unknown>; errors?: { message: string }[] }> {
  const session = await fetchAuthSession();
  const token = session.tokens?.idToken?.toString();

  const res = await fetch(APPSYNC_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: token ?? '',
    },
    body: JSON.stringify({ query, variables }),
  });

  return res.json();
}

// ─── Types ────────────────────────────────────────────────────────────────────

export interface Ride {
  id: string;
  status: string;
  riderId: string;
  driverId?: string;
  originAddress?: string;
  destAddress?: string;
  createdAt?: string;
  updatedAt?: string;
}

export interface RideRequest {
  id: string;
  status: string;
  riderId: string;
  originAddress?: string;
  destAddress?: string;
  createdAt?: string;
  updatedAt?: string;
}

export interface User {
  id: string;
  name?: string;
  email?: string;
  role: string;
  createdAt?: string;
}

export interface DriverRoute {
  id: string;
  driverId: string;
  startAddress?: string;
  destAddress?: string;
  startTime?: string;
  endTime?: string;
  timeFreedomMinutes?: number;
  createdAt?: string;
}

// ─── Queries ──────────────────────────────────────────────────────────────────

const LIST_RIDES = /* GraphQL */ `
  query ListRides($limit: Int, $nextToken: String) {
    listRides(limit: $limit, nextToken: $nextToken) {
      items {
        id
        status
        riderId
        driverId
        originAddress
        destAddress
        createdAt
        updatedAt
      }
      nextToken
    }
  }
`;

const LIST_RIDE_REQUESTS = /* GraphQL */ `
  query ListRideRequests($limit: Int, $nextToken: String) {
    listRideRequests(limit: $limit, nextToken: $nextToken) {
      items {
        id
        status
        riderId
        originAddress
        destAddress
        createdAt
        updatedAt
      }
      nextToken
    }
  }
`;

const LIST_RIDERS = /* GraphQL */ `
  query ListUsers($filter: ModelUserFilterInput, $limit: Int, $nextToken: String) {
    listUsers(filter: $filter, limit: $limit, nextToken: $nextToken) {
      items {
        id
        name
        email
        role
        createdAt
      }
      nextToken
    }
  }
`;

const LIST_DRIVER_ROUTES = /* GraphQL */ `
  query ListDriverRoutes($limit: Int, $nextToken: String) {
    listDriverRoutes(limit: $limit, nextToken: $nextToken) {
      items {
        id
        driverId
        startAddress
        destAddress
        startTime
        endTime
        timeFreedomMinutes
        createdAt
      }
      nextToken
    }
  }
`;

// ─── Mutations ────────────────────────────────────────────────────────────────

const CREATE_USER = /* GraphQL */ `
  mutation CreateUser($input: CreateUserInput!) {
    createUser(input: $input) {
      id
      name
      email
      role
      createdAt
    }
  }
`;

const CREATE_RIDE_REQUEST = /* GraphQL */ `
  mutation CreateRideRequest($input: CreateRideRequestInput!) {
    createRideRequest(input: $input) {
      id
      status
      riderId
      originAddress
      destAddress
      createdAt
    }
  }
`;

const CREATE_DRIVER_ROUTE = /* GraphQL */ `
  mutation CreateDriverRoute($input: CreateDriverRouteInput!) {
    createDriverRoute(input: $input) {
      id
      driverId
      startAddress
      destAddress
      startTime
      endTime
      timeFreedomMinutes
    }
  }
`;

// ─── API functions ────────────────────────────────────────────────────────────

async function fetchAllPages<T>(
  query: string,
  dataKey: string,
  variables: Record<string, unknown> = {}
): Promise<T[]> {
  const items: T[] = [];
  let nextToken: string | null = null;

  do {
    const vars: Record<string, unknown> = { limit: 100, ...variables };
    if (nextToken) vars.nextToken = nextToken;

    const result = await gqlRequest(query, vars);
    const page = result.data?.[dataKey] as
      | { items: T[]; nextToken?: string }
      | undefined;

    if (page?.items) items.push(...page.items);
    nextToken = page?.nextToken ?? null;
  } while (nextToken);

  return items;
}

export async function listRides(): Promise<Ride[]> {
  return fetchAllPages<Ride>(LIST_RIDES, 'listRides');
}

export async function listRideRequests(): Promise<RideRequest[]> {
  return fetchAllPages<RideRequest>(LIST_RIDE_REQUESTS, 'listRideRequests');
}

export async function listRiders(): Promise<User[]> {
  return fetchAllPages<User>(LIST_RIDERS, 'listUsers', {
    filter: { role: { eq: 'RIDER' } },
  });
}

export async function listDrivers(): Promise<User[]> {
  return fetchAllPages<User>(LIST_RIDERS, 'listUsers', {
    filter: { role: { eq: 'DRIVER' } },
  });
}

export async function listDriverRoutes(): Promise<DriverRoute[]> {
  return fetchAllPages<DriverRoute>(LIST_DRIVER_ROUTES, 'listDriverRoutes');
}

export async function createUser(input: {
  id: string;
  name: string;
  email: string;
  role: string;
}): Promise<User> {
  const result = await gqlRequest(CREATE_USER, { input });
  const user = result.data?.createUser as User | undefined;
  if (!user) throw new Error(result.errors?.[0]?.message ?? 'createUser failed');
  return user;
}

export async function createRideRequest(input: {
  riderId: string;
  originLat: number;
  originLng: number;
  originAddress: string;
  destLat: number;
  destLng: number;
  destAddress: string;
  status: string;
}): Promise<RideRequest> {
  const result = await gqlRequest(CREATE_RIDE_REQUEST, { input });
  const req = result.data?.createRideRequest as RideRequest | undefined;
  if (!req) throw new Error(result.errors?.[0]?.message ?? 'createRideRequest failed');
  return req;
}

export async function createDriverRoute(input: {
  driverId: string;
  startLat: number;
  startLng: number;
  startAddress: string;
  destLat: number;
  destLng: number;
  destAddress: string;
  startTime: string;
  endTime: string;
  timeFreedomMinutes: number;
  status: string;
}): Promise<DriverRoute> {
  const result = await gqlRequest(CREATE_DRIVER_ROUTE, { input });
  const route = result.data?.createDriverRoute as DriverRoute | undefined;
  if (!route) throw new Error(result.errors?.[0]?.message ?? 'createDriverRoute failed');
  return route;
}

const DELETE_USER = /* GraphQL */ `
  mutation DeleteUser($input: DeleteUserInput!) {
    deleteUser(input: $input) { id }
  }
`;

const DELETE_RIDE_REQUEST = /* GraphQL */ `
  mutation DeleteRideRequest($input: DeleteRideRequestInput!) {
    deleteRideRequest(input: $input) { id }
  }
`;

const DELETE_DRIVER_ROUTE = /* GraphQL */ `
  mutation DeleteDriverRoute($input: DeleteDriverRouteInput!) {
    deleteDriverRoute(input: $input) { id }
  }
`;

export async function deleteUser(id: string): Promise<void> {
  await gqlRequest(DELETE_USER, { input: { id } });
}

export async function deleteRideRequest(id: string): Promise<void> {
  await gqlRequest(DELETE_RIDE_REQUEST, { input: { id } });
}

export async function deleteDriverRoute(id: string): Promise<void> {
  await gqlRequest(DELETE_DRIVER_ROUTE, { input: { id } });
}

// ─── Overview stats ───────────────────────────────────────────────────────────

export interface OverviewStats {
  activeRides: number;
  onlineDrivers: number;
  pendingRequests: number;
  scheduledRoutes: number;
}

export async function fetchOverviewStats(): Promise<OverviewStats> {
  const [rides, requests, drivers, routes] = await Promise.all([
    listRides(),
    listRideRequests(),
    listDrivers(),
    listDriverRoutes(),
  ]);

  const activeStatuses = new Set(['MATCHED', 'DRIVER_EN_ROUTE', 'IN_PROGRESS']);
  const activeRides = rides.filter((r) => activeStatuses.has(r.status)).length;
  const pendingRequests = requests.filter((r) => r.status === 'REQUESTED').length;

  return {
    activeRides,
    onlineDrivers: drivers.length,
    pendingRequests,
    scheduledRoutes: routes.length,
  };
}
