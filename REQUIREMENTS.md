# Requirements

## iOS App

| Requirement | Version |
|---|---|
| Xcode | 16.0+ |
| iOS Deployment Target | 17.0+ |
| Swift | 5.10+ |
| macOS (for development) | 14.0+ (Sonoma) |

**Swift Packages** (resolved automatically by Xcode via SPM):
- `aws-amplify/amplify-swift` — Amplify iOS SDK v2
- `aws/aws-sdk-swift` — AWS SDK (pulled in by Amplify)

---

## Admin Dashboard

| Requirement | Version |
|---|---|
| Node.js | 18.0+ |
| npm | 9.0+ |
| Next.js | 14.x |

Install dependencies:
```bash
cd admin-dashboard
npm install
```

Run locally:
```bash
npm run dev        # http://localhost:3000
```

Build & export static files:
```bash
npm run build      # outputs to admin-dashboard/out/
```

---

## AWS / Amplify Backend

| Requirement | Version/Detail |
|---|---|
| AWS Account | Required |
| AWS CLI | v2+ configured with credentials |
| Amplify CLI | `npm install -g @aws-amplify/cli` |
| Region | `us-east-1` |

**AWS services used:**
- Amazon Cognito — user auth (User Pool + Identity Pool)
- AWS AppSync — GraphQL API
- Amazon DynamoDB — database tables (`User`, `RideRequest`, `Ride`, `DriverLocation`, `DriverRoute`)
- AWS Amplify Hosting — admin dashboard hosting

### Backend setup (first time)

1. Install the Amplify CLI:
```bash
npm install -g @aws-amplify/backend-cli
```

2. From the repo root, deploy the sandbox:
```bash
npx ampx sandbox
```

This generates `RideShare/amplify_outputs.json` which the iOS app reads at runtime.

3. The `DriverRoute` table and its AppSync resolvers are provisioned manually — see `CODEBASE.md` for the full schema and resolver code.

---

## Running the iOS App

1. Open `RideShare.xcodeproj` in Xcode
2. Ensure `RideShare/amplify_outputs.json` is present (from the sandbox step above)
3. Select your target device or simulator (iPhone 17 Pro recommended)
4. Build & Run (`⌘R`)

> **Note:** SwiftUI Previews work without Amplify — the app skips Amplify initialization when `XCODE_RUNNING_FOR_PREVIEWS=1` is set by Xcode.
