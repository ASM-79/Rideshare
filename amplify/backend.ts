import { defineBackend } from '@aws-amplify/backend';
import { Function } from 'aws-cdk-lib/aws-lambda';
import { auth } from './auth/resource';
import { data } from './data/resource';
import { dispatchRide } from './functions/dispatchRide/resource';

/**
 * RideShare backend — Amplify Gen 2
 *
 * Resources:
 *   auth         — Cognito user pool (email sign-in, riders/drivers groups)
 *   data         — AppSync GraphQL API (5 models + real-time subscriptions)
 *   dispatchRide — Lambda for server-side ride matching
 */
const backend = defineBackend({
  auth,
  data,
  dispatchRide,
});

// Grant the Lambda both query AND mutation access to the AppSync API.
// This allows dispatchRide to read DriverProfile/DriverLocation and
// write Ride + update RideRequest atomically.
backend.data.resources.graphqlApi.grantMutation(
  backend.dispatchRide.resources.lambda
);
backend.data.resources.graphqlApi.grantQuery(
  backend.dispatchRide.resources.lambda
);

// Inject the AppSync endpoint so the Lambda can call it at runtime.
// Cast to CDK's concrete Function type — IFunction doesn't expose addEnvironment.
(backend.dispatchRide.resources.lambda as Function).addEnvironment(
  'AMPLIFY_DATA_GRAPHQL_ENDPOINT',
  backend.data.graphqlUrl
);
