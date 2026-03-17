# Phase 01: Project Setup & Structure

**Status:** Planned
**Priority:** High (Prerequisite for all phases)

## Context Links

- [Main Plan](plan.md)
- [Backend API Phase](phase-02-backend-api.md)

## Overview

Initialize project structure with frontend (React), backend (Express), and MongoDB connection. Setup environment variables and development tooling.

## Key Insights

- Use Vite for faster React development (vs CRA)
- TypeScript for type safety on both frontend/backend
- Separate `.env` files prevent config leakage
- Mongoose provides schema validation for MongoDB

## Requirements

### Functional
- Create `monolithic-SPA-Express/` directory
- Initialize React frontend with Vite
- Initialize Express backend with TypeScript
- Setup MongoDB connection via Mongoose
- Configure environment variables

### Non-Functional
- Development servers should hot-reload
- Environment variables must not be committed
- Clear separation between frontend/backend code

## Architecture

```
monolithic-SPA-Express/
├── frontend/
│   ├── src/
│   │   ├── components/
│   │   ├── services/
│   │   ├── App.tsx
│   │   └── main.tsx
│   ├── .env.example
│   ├── .env
│   ├── .gitignore
│   ├── package.json
│   ├── tsconfig.json
│   └── vite.config.ts
├── backend/
│   ├── src/
│   │   ├── models/
│   │   ├── routes/
│   │   ├── config/
│   │   ├── app.ts
│   │   └── server.ts
│   ├── .env.example
│   ├── .env
│   ├── .gitignore
│   ├── package.json
│   └── tsconfig.json
├── .gitignore
└── README.md
```

## Related Code Files

### To Create

**Root:**
- `monolithic-SPA-Express/README.md`
- `monolithic-SPA-Express/.gitignore`

**Frontend:**
- `frontend/package.json`
- `frontend/tsconfig.json`
- `frontend/vite.config.ts`
- `frontend/.env.example`
- `frontend/.gitignore`
- `frontend/src/main.tsx`
- `frontend/src/App.tsx`
- `frontend/src/vite-env.d.ts`
- `frontend/index.html`

**Backend:**
- `backend/package.json`
- `backend/tsconfig.json`
- `backend/.env.example`
- `backend/.gitignore`
- `backend/src/server.ts`
- `backend/src/app.ts`
- `backend/src/config/database.ts`

## Implementation Steps

### 1. Create Root Directory Structure
```bash
mkdir -p monolithic-SPA-Express/{frontend,backend}
cd monolithic-SPA-Express
```

### 2. Initialize Frontend (React + Vite + TypeScript)
```bash
cd frontend
npm create vite@latest . -- --template react-ts
npm install
npm install axios
```

### 3. Setup Frontend Environment
Create `frontend/.env.example`:
```env
VITE_API_BASE_URL=http://localhost:5000/api
```

Create `frontend/.gitignore`:
```
node_modules
dist
.env
.env.local
```

### 4. Initialize Backend (Express + TypeScript)
```bash
cd ../backend
npm init -y
npm install express mongoose cors dotenv
npm install -D typescript @types/node @types/express @types/cors ts-node nodemon
npx tsc --init
```

### 5. Configure Backend TypeScript
Update `backend/tsconfig.json`:
```json
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "outDir": "./dist",
    "rootDir": "./src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules"]
}
```

### 6. Setup Backend Environment
Create `backend/.env.example`:
```env
PORT=5000
MONGODB_URI=mongodb://localhost:27017/ecommerce
CORS_ORIGIN=http://localhost:5173
NODE_ENV=development
```

Create `backend/.gitignore`:
```
node_modules
dist
.env
.env.local
```

### 7. Create Backend Entry Point
Create `backend/src/server.ts`:
```typescript
import app from './app';
import { connectDatabase } from './config/database';

const PORT = process.env.PORT || 5000;

// Connect to MongoDB
connectDatabase();

// Start server
app.listen(PORT, () => {
  console.log(`Server running on http://localhost:${PORT}`);
});
```

### 8. Create Express App Configuration
Create `backend/src/app.ts`:
```typescript
import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';

dotenv.config();

const app = express();

// Middleware
app.use(cors({ origin: process.env.CORS_ORIGIN }));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'ok' });
});

export default app;
```

### 9. Create Database Configuration
Create `backend/src/config/database.ts`:
```typescript
import mongoose from 'mongoose';

export const connectDatabase = async () => {
  try {
    const mongoUri = process.env.MONGODB_URI || 'mongodb://localhost:27017/ecommerce';
    await mongoose.connect(mongoUri);
    console.log('MongoDB connected successfully');
  } catch (error) {
    console.error('MongoDB connection error:', error);
    process.exit(1);
  }
};
```

### 10. Add Development Scripts
Update `backend/package.json` scripts:
```json
{
  "scripts": {
    "dev": "nodemon --exec ts-node src/server.ts",
    "build": "tsc",
    "start": "node dist/server.js"
  }
}
```

### 11. Create Root README
Create `monolithic-SPA-Express/README.md` with setup instructions.

### 12. Create Root .gitignore
Create `monolithic-SPA-Express/.gitignore`:
```
node_modules
.env
.DS_Store
```

## Todo List

- [ ] Create root directory structure
- [ ] Initialize frontend with Vite + React + TypeScript
- [ ] Install frontend dependencies (axios)
- [ ] Setup frontend environment variables
- [ ] Initialize backend with Express + TypeScript
- [ ] Install backend dependencies (mongoose, cors, dotenv)
- [ ] Configure TypeScript for backend
- [ ] Setup backend environment variables
- [ ] Create backend entry point (server.ts)
- [ ] Create Express app configuration (app.ts)
- [ ] Create database connection module
- [ ] Add development scripts to package.json
- [ ] Create root README and .gitignore
- [ ] Test frontend dev server (`npm run dev`)
- [ ] Test backend dev server (`npm run dev`)
- [ ] Verify MongoDB connection

## Success Criteria

- ✅ Directory structure created in `monolithic-SPA-Express/`
- ✅ Frontend dev server runs on `http://localhost:5173`
- ✅ Backend dev server runs on `http://localhost:5000`
- ✅ MongoDB connects successfully (or shows clear error)
- ✅ Environment variables loaded correctly
- ✅ TypeScript compiles without errors
- ✅ Health check endpoint returns `{"status": "ok"}`
- ✅ `.env` files not tracked in git

## Risk Assessment

### Risks
1. **MongoDB not installed locally** - User may not have MongoDB running
2. **Port conflicts** - 5173/5000 may be in use
3. **Node version incompatibility** - Need Node 18+

### Mitigation
1. Provide MongoDB Atlas cloud option in README
2. Make ports configurable via environment variables
3. Check Node version in setup instructions

## Security Considerations

- Never commit `.env` files to git
- Use `.env.example` for templates
- Validate CORS origin in production
- Use environment-specific MongoDB URIs
- Sanitize MongoDB connection string logs

## Next Steps

After Phase 01 completion:
1. Proceed to [Phase 02: Backend API](phase-02-backend-api.md)
2. Create Product model and CRUD endpoints
3. Test endpoints with Postman/curl

## Unresolved Questions

- Should we include Docker Compose for MongoDB?
- Need ESLint/Prettier configuration?
- Should frontend use React Hook Form or plain state?
