# Monolithic SPA E-commerce App Implementation Plan

**Created:** 2026-01-05 13:59
**Status:** Planning
**Target Directory:** `monolithic-SPA-Express/`

## Project Overview

Build monolithic SPA e-commerce application with:
- **Frontend:** React (SPA)
- **Backend:** Express.js (Node.js)
- **Database:** MongoDB
- **Features:** Product CRUD, list view with auto-refresh
- **Config:** Separate `.env` files per service

## Architecture

```
monolithic-SPA-Express/
├── frontend/              # React SPA
│   ├── src/
│   ├── .env              # Frontend env vars
│   └── package.json
├── backend/              # Express API
│   ├── src/
│   ├── .env              # Backend env vars
│   └── package.json
└── docker-compose.yml    # Optional: MongoDB container
```

## Implementation Phases

### Phase 01: Project Setup & Structure
**Status:** Planned
**File:** [phase-01-project-setup.md](phase-01-project-setup.md)
**Tasks:**
- Create directory structure
- Initialize frontend (React + Vite/CRA)
- Initialize backend (Express + TypeScript)
- Setup MongoDB connection
- Configure environment variables

### Phase 02: Backend API Implementation
**Status:** Planned
**File:** [phase-02-backend-api.md](phase-02-backend-api.md)
**Tasks:**
- Create Product model (Mongoose schema)
- Implement CRUD endpoints
- Add input validation
- Setup error handling
- Configure CORS for frontend

### Phase 03: Frontend Implementation
**Status:** Planned
**File:** [phase-03-frontend-implementation.md](phase-03-frontend-implementation.md)
**Tasks:**
- Create product form component
- Implement product list component
- Setup API service layer
- Add form validation
- Implement auto-refresh on save

### Phase 04: Integration & Testing
**Status:** Planned
**File:** [phase-04-integration-testing.md](phase-04-integration-testing.md)
**Tasks:**
- End-to-end integration testing
- Manual testing scenarios
- Fix bugs and issues
- Performance optimization

### Phase 05: Documentation & Deployment
**Status:** Planned
**File:** [phase-05-documentation-deployment.md](phase-05-documentation-deployment.md)
**Tasks:**
- Create README with setup instructions
- Document API endpoints
- Add environment variable templates
- Optional: Docker setup

## Tech Stack

| Layer | Technology | Version |
|-------|-----------|---------|
| Frontend | React | 18.x |
| Frontend Build | Vite | 5.x |
| Backend | Express.js | 4.x |
| Runtime | Node.js | 20.x LTS |
| Database | MongoDB | 7.x |
| ODM | Mongoose | 8.x |
| Language | TypeScript | 5.x |

## Key Features

1. **Product Management**
   - Fields: name (string), quantity (number)
   - Create new products via form
   - Save to MongoDB
   - Auto-refresh list after save

2. **Product List**
   - Display all products from database
   - Show name and quantity
   - Real-time updates after creation

3. **Environment Configuration**
   - Frontend: API base URL
   - Backend: MongoDB URI, port, CORS origin
   - Separate `.env` files

## Success Criteria

- ✅ User can fill product form (name, quantity)
- ✅ Clicking save stores product to MongoDB
- ✅ Page refreshes and shows updated product list
- ✅ Environment variables properly separated
- ✅ Clean project structure in `monolithic-SPA-Express/`
- ✅ No errors in console or terminal
- ✅ Code follows YAGNI, KISS, DRY principles

## Dependencies

**Frontend:**
- React, React DOM
- Axios (HTTP client)
- Optional: React Hook Form, Zod (validation)

**Backend:**
- Express
- Mongoose (MongoDB ODM)
- Cors, dotenv, body-parser
- Optional: express-validator

## Next Steps

1. Review this plan
2. Approve to proceed with Phase 01
3. Execute phases sequentially
4. Test after each phase completion

## Timeline Estimate

- Phase 01: Project setup - 30 min
- Phase 02: Backend API - 45 min
- Phase 03: Frontend - 60 min
- Phase 04: Testing - 30 min
- Phase 05: Documentation - 20 min

**Total:** ~3 hours for complete implementation
