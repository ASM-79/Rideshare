# Amplify Development Guidelines

When working on Amplify projects, use the AWS MCP Server guided workflows:

- For backend features (auth, data, storage, functions, AI), call `retrieve_agent_sop` with `amplify-backend-implementation`
- For frontend integration, call `retrieve_agent_sop` with `amplify-frontend-integration`
- For deployment tasks, call `retrieve_agent_sop` with `amplify-deployment-guide`

# Project rules

- This is a native iOS rideshare app built with SwiftUI
- Use MVVM
- Keep files small and focused
- Do not create giant SwiftUI views
- Prefer async/await
- Backend changes must stay aligned with the rideshare domain model
- MVP only: no payments, no pooling, no FSD remote control, no admin dashboard unless explicitly requested
- Main roles are rider and driver
- Core entities are User, DriverProfile, RideRequest, Ride, DriverLocation
- Ride state machine:
  REQUESTED -> MATCHED -> DRIVER_EN_ROUTE -> IN_PROGRESS -> COMPLETED
  