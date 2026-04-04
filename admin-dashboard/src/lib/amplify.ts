import { Amplify } from 'aws-amplify';

const amplifyConfig = {
  Auth: {
    Cognito: {
      userPoolId: 'us-east-1_r10oPQX7k',
      userPoolClientId: '2lbkh0uqbqfbhikhattsollp41',
      identityPoolId: 'us-east-1:723a557d-9be5-4f47-9de9-0d3a902c1c3e',
    },
  },
  API: {
    GraphQL: {
      endpoint: 'https://eedcseipjbekpm7hzavlxcs6ve.appsync-api.us-east-1.amazonaws.com/graphql',
      region: 'us-east-1',
      defaultAuthMode: 'userPool' as const,
    },
  },
};

export function configureAmplify() {
  Amplify.configure(amplifyConfig);
}
