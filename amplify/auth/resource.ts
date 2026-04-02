import { defineAuth } from '@aws-amplify/backend';

/**
 * Two Cognito user pool groups gate authorization rules throughout the schema.
 * Every signed-up user is assigned to exactly one group (riders or drivers)
 * by the post-confirmation flow or manually during onboarding.
 */
export const auth = defineAuth({
  loginWith: {
    email: true,
  },
  groups: ['riders', 'drivers'],
});
