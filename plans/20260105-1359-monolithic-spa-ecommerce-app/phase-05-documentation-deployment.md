# Phase 05: Documentation & Deployment

**Status:** Planned
**Priority:** Medium
**Dependencies:** Phase 01-04 (All previous phases)

## Context Links

- [Main Plan](plan.md)
- [Phase 04: Integration Testing](phase-04-integration-testing.md)

## Overview

Create comprehensive documentation for setup, usage, and deployment. Prepare application for production use with deployment guides.

## Key Insights

- Good documentation reduces onboarding time
- Environment variable templates prevent config errors
- API documentation helps frontend development
- Deployment guide prevents production issues
- README is first touchpoint for new developers

## Requirements

### Functional
- README with setup instructions
- API endpoint documentation
- Environment variable templates
- Development workflow guide
- Optional: Docker deployment guide

### Non-Functional
- Clear, concise writing
- Code examples for common tasks
- Troubleshooting section
- Architecture diagrams (text-based)
- Link to related resources

## Architecture

Documentation structure:
```
monolithic-SPA-Express/
├── README.md                    # Main documentation
├── docs/
│   ├── API.md                   # API endpoint reference
│   ├── DEPLOYMENT.md            # Deployment guide
│   └── DEVELOPMENT.md           # Development guide
├── frontend/.env.example        # Frontend env template
├── backend/.env.example         # Backend env template
└── docker-compose.yml           # Optional Docker setup
```

## Related Code Files

### To Create
- `monolithic-SPA-Express/README.md`
- `monolithic-SPA-Express/docs/API.md`
- `monolithic-SPA-Express/docs/DEPLOYMENT.md`
- `monolithic-SPA-Express/docs/DEVELOPMENT.md`
- `monolithic-SPA-Express/docker-compose.yml` (optional)
- `monolithic-SPA-Express/.env.example` (root level, optional)

### To Verify
- `frontend/.env.example` exists and complete
- `backend/.env.example` exists and complete

## Implementation Steps

### 1. Create Main README

Create `monolithic-SPA-Express/README.md`:
```markdown
# E-commerce Product Manager

Monolithic SPA application for managing e-commerce products. Built with React (frontend) and Express (backend) with MongoDB database.

## Features

- ✅ Create products with name and quantity
- ✅ View all products in real-time
- ✅ Auto-refresh after product creation
- ✅ Form validation (client and server-side)
- ✅ Error handling and loading states
- ✅ Responsive design (mobile-friendly)

## Tech Stack

**Frontend:**
- React 18.x
- TypeScript
- Vite
- Axios

**Backend:**
- Node.js 20.x
- Express 4.x
- TypeScript
- Mongoose (MongoDB ODM)

**Database:**
- MongoDB 7.x

## Prerequisites

- Node.js 20+ and npm
- MongoDB 7+ (local or Atlas cloud)
- Git

## Quick Start

### 1. Clone Repository

\`\`\`bash
git clone <repository-url>
cd monolithic-SPA-Express
\`\`\`

### 2. Setup Backend

\`\`\`bash
cd backend
npm install
cp .env.example .env
# Edit .env with your MongoDB URI
npm run dev
\`\`\`

Backend runs on http://localhost:5000

### 3. Setup Frontend

\`\`\`bash
cd frontend
npm install
cp .env.example .env
# Edit .env if needed (default: http://localhost:5000/api)
npm run dev
\`\`\`

Frontend runs on http://localhost:5173

### 4. Open Application

Navigate to http://localhost:5173 in your browser.

## Project Structure

\`\`\`
monolithic-SPA-Express/
├── frontend/              # React SPA
│   ├── src/
│   │   ├── components/   # React components
│   │   ├── services/     # API client
│   │   ├── types/        # TypeScript types
│   │   ├── App.tsx       # Main app component
│   │   └── main.tsx      # Entry point
│   ├── .env              # Frontend environment variables
│   └── package.json
├── backend/              # Express API
│   ├── src/
│   │   ├── models/       # Mongoose schemas
│   │   ├── controllers/  # Route controllers
│   │   ├── routes/       # Express routes
│   │   ├── validators/   # Input validation
│   │   ├── middleware/   # Error handling
│   │   ├── config/       # Database config
│   │   ├── app.ts        # Express app
│   │   └── server.ts     # Server entry point
│   ├── .env              # Backend environment variables
│   └── package.json
└── docs/                 # Documentation
    ├── API.md
    ├── DEPLOYMENT.md
    └── DEVELOPMENT.md
\`\`\`

## Environment Variables

### Frontend (.env)

\`\`\`env
VITE_API_BASE_URL=http://localhost:5000/api
\`\`\`

### Backend (.env)

\`\`\`env
PORT=5000
MONGODB_URI=mongodb://localhost:27017/ecommerce
CORS_ORIGIN=http://localhost:5173
NODE_ENV=development
\`\`\`

## Development

See [DEVELOPMENT.md](docs/DEVELOPMENT.md) for detailed development guide.

\`\`\`bash
# Backend development (with hot reload)
cd backend
npm run dev

# Frontend development (with hot reload)
cd frontend
npm run dev

# Build for production
cd frontend
npm run build

cd backend
npm run build
\`\`\`

## API Documentation

See [API.md](docs/API.md) for complete API reference.

**Endpoints:**
- POST /api/products - Create product
- GET /api/products - List all products
- GET /api/products/:id - Get single product
- PUT /api/products/:id - Update product
- DELETE /api/products/:id - Delete product

## Deployment

See [DEPLOYMENT.md](docs/DEPLOYMENT.md) for deployment guide.

## Troubleshooting

### MongoDB Connection Error

**Error:** `MongoServerError: connect ECONNREFUSED`

**Solution:**
1. Verify MongoDB is running: `mongosh --eval "db.version()"`
2. Check MONGODB_URI in backend/.env
3. For cloud MongoDB Atlas, whitelist your IP

### CORS Error

**Error:** `Access to XMLHttpRequest blocked by CORS policy`

**Solution:**
1. Verify backend CORS_ORIGIN matches frontend URL
2. Check backend/.env: `CORS_ORIGIN=http://localhost:5173`
3. Restart backend server after .env changes

### Port Already in Use

**Error:** `EADDRINUSE: address already in use :::5000`

**Solution:**
1. Change PORT in backend/.env
2. Or kill process using port: `lsof -ti:5000 | xargs kill -9`

### Environment Variables Not Loading

**Error:** API calls fail with undefined URL

**Solution:**
1. Verify .env file exists (not .env.example)
2. For Vite, ensure variables start with `VITE_`
3. Restart dev server after .env changes

## License

MIT

## Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Open pull request
\`\`\`

### 2. Create API Documentation

Create `monolithic-SPA-Express/docs/API.md`:
```markdown
# API Documentation

Base URL: `http://localhost:5000/api`

## Endpoints

### Create Product

**POST** `/products`

Create a new product.

**Request Body:**
\`\`\`json
{
  "name": "Laptop",
  "quantity": 10
}
\`\`\`

**Response (201 Created):**
\`\`\`json
{
  "success": true,
  "data": {
    "_id": "507f1f77bcf86cd799439011",
    "name": "Laptop",
    "quantity": 10,
    "createdAt": "2026-01-05T14:00:00.000Z",
    "updatedAt": "2026-01-05T14:00:00.000Z"
  }
}
\`\`\`

**Error Response (400 Bad Request):**
\`\`\`json
{
  "success": false,
  "errors": [
    "Name is required and must be a string",
    "Quantity must be a positive integer"
  ]
}
\`\`\`

**Validation Rules:**
- `name`: Required, string, 1-100 characters
- `quantity`: Required, integer, >= 0

---

### Get All Products

**GET** `/products`

Retrieve all products, sorted by creation date (newest first).

**Response (200 OK):**
\`\`\`json
{
  "success": true,
  "count": 2,
  "data": [
    {
      "_id": "507f1f77bcf86cd799439011",
      "name": "Laptop",
      "quantity": 10,
      "createdAt": "2026-01-05T14:00:00.000Z",
      "updatedAt": "2026-01-05T14:00:00.000Z"
    },
    {
      "_id": "507f1f77bcf86cd799439012",
      "name": "Mouse",
      "quantity": 50,
      "createdAt": "2026-01-05T13:00:00.000Z",
      "updatedAt": "2026-01-05T13:00:00.000Z"
    }
  ]
}
\`\`\`

---

### Get Single Product

**GET** `/products/:id`

Retrieve a specific product by ID.

**Parameters:**
- `id` (path): MongoDB ObjectId

**Response (200 OK):**
\`\`\`json
{
  "success": true,
  "data": {
    "_id": "507f1f77bcf86cd799439011",
    "name": "Laptop",
    "quantity": 10,
    "createdAt": "2026-01-05T14:00:00.000Z",
    "updatedAt": "2026-01-05T14:00:00.000Z"
  }
}
\`\`\`

**Error Response (404 Not Found):**
\`\`\`json
{
  "success": false,
  "message": "Product not found"
}
\`\`\`

---

### Update Product

**PUT** `/products/:id`

Update an existing product.

**Parameters:**
- `id` (path): MongoDB ObjectId

**Request Body:**
\`\`\`json
{
  "name": "Gaming Laptop",
  "quantity": 15
}
\`\`\`

**Response (200 OK):**
\`\`\`json
{
  "success": true,
  "data": {
    "_id": "507f1f77bcf86cd799439011",
    "name": "Gaming Laptop",
    "quantity": 15,
    "createdAt": "2026-01-05T14:00:00.000Z",
    "updatedAt": "2026-01-05T14:30:00.000Z"
  }
}
\`\`\`

---

### Delete Product

**DELETE** `/products/:id`

Delete a product by ID.

**Parameters:**
- `id` (path): MongoDB ObjectId

**Response (200 OK):**
\`\`\`json
{
  "success": true,
  "message": "Product deleted successfully"
}
\`\`\`

**Error Response (404 Not Found):**
\`\`\`json
{
  "success": false,
  "message": "Product not found"
}
\`\`\`

---

## Error Codes

- `200` - Success
- `201` - Created
- `400` - Bad Request (validation error)
- `404` - Not Found
- `500` - Internal Server Error

## Common Errors

### Validation Error (400)

\`\`\`json
{
  "success": false,
  "errors": [
    "Name is required and must be a string"
  ]
}
\`\`\`

### Invalid ID (400)

\`\`\`json
{
  "success": false,
  "message": "Invalid ID format"
}
\`\`\`

### Server Error (500)

\`\`\`json
{
  "success": false,
  "message": "Internal server error"
}
\`\`\`
\`\`\`

### 3. Create Development Guide

Create `monolithic-SPA-Express/docs/DEVELOPMENT.md`:
```markdown
# Development Guide

## Getting Started

### Initial Setup

1. **Install Dependencies**

\`\`\`bash
# Backend
cd backend
npm install

# Frontend
cd frontend
npm install
\`\`\`

2. **Setup Environment Variables**

\`\`\`bash
# Backend
cd backend
cp .env.example .env
# Edit .env with your settings

# Frontend
cd frontend
cp .env.example .env
# Edit .env if needed
\`\`\`

3. **Start MongoDB**

\`\`\`bash
# Local MongoDB
mongod

# Or use MongoDB Atlas (cloud)
# Update MONGODB_URI in backend/.env
\`\`\`

### Development Workflow

**Terminal 1 - Backend:**
\`\`\`bash
cd backend
npm run dev
# Server runs on http://localhost:5000
\`\`\`

**Terminal 2 - Frontend:**
\`\`\`bash
cd frontend
npm run dev
# App runs on http://localhost:5173
\`\`\`

## Code Structure

### Frontend Architecture

\`\`\`
frontend/src/
├── components/          # React components
│   ├── ProductForm.tsx # Form for creating products
│   ├── ProductList.tsx # List of all products
│   └── ProductItem.tsx # Single product display
├── services/           # API services
│   └── api.ts         # Axios client + product API
├── types/             # TypeScript types
│   └── product.types.ts
├── App.tsx            # Main app component
├── App.css            # Global styles
└── main.tsx           # Entry point
\`\`\`

### Backend Architecture

\`\`\`
backend/src/
├── models/              # Mongoose schemas
│   └── product.model.ts
├── controllers/         # Route controllers
│   └── product.controller.ts
├── routes/             # Express routes
│   └── product.routes.ts
├── validators/         # Input validation
│   └── product.validator.ts
├── middleware/         # Middleware functions
│   └── error.middleware.ts
├── config/            # Configuration
│   └── database.ts   # MongoDB connection
├── types/            # TypeScript types
│   └── product.types.ts
├── app.ts           # Express app setup
└── server.ts        # Server entry point
\`\`\`

## Development Scripts

### Backend

\`\`\`bash
npm run dev      # Start dev server with hot reload
npm run build    # Build TypeScript to JavaScript
npm start        # Run production build
\`\`\`

### Frontend

\`\`\`bash
npm run dev      # Start dev server with hot reload
npm run build    # Build for production
npm run preview  # Preview production build
npm run lint     # Run ESLint
\`\`\`

## Adding New Features

### Adding a New API Endpoint

1. **Create/Update Model** (`backend/src/models/`)
2. **Create Controller** (`backend/src/controllers/`)
3. **Create Validator** (`backend/src/validators/`)
4. **Create Route** (`backend/src/routes/`)
5. **Register Route** in `app.ts`
6. **Test with curl/Postman**

### Adding a New Frontend Component

1. **Create Component** (`frontend/src/components/`)
2. **Define TypeScript Types** (`frontend/src/types/`)
3. **Add API Methods** (`frontend/src/services/api.ts`)
4. **Integrate in App** (`App.tsx`)
5. **Add Styles** (`App.css` or component-specific)
6. **Test in Browser**

## Testing

### Manual Testing

**Backend API:**
\`\`\`bash
# Create product
curl -X POST http://localhost:5000/api/products \\
  -H "Content-Type: application/json" \\
  -d '{"name":"Test Product","quantity":5}'

# Get all products
curl http://localhost:5000/api/products
\`\`\`

**Frontend:**
1. Open http://localhost:5173
2. Fill form and submit
3. Verify product appears in list
4. Check browser console for errors

### Database Inspection

\`\`\`bash
# Connect to MongoDB
mongosh ecommerce

# View all products
db.products.find().pretty()

# Count products
db.products.countDocuments()

# Clear all products
db.products.deleteMany({})
\`\`\`

## Common Development Tasks

### Resetting Database

\`\`\`bash
mongosh ecommerce --eval "db.products.deleteMany({})"
\`\`\`

### Changing Port

**Backend:**
Edit `backend/.env`:
\`\`\`env
PORT=3000
\`\`\`

**Frontend:**
Edit `vite.config.ts`:
\`\`\`typescript
server: {
  port: 3001
}
\`\`\`

### Adding npm Packages

**Backend:**
\`\`\`bash
cd backend
npm install <package-name>
npm install -D <dev-package-name>
\`\`\`

**Frontend:**
\`\`\`bash
cd frontend
npm install <package-name>
npm install -D <dev-package-name>
\`\`\`

## Debugging

### Backend Debugging

**VS Code Launch Config** (`.vscode/launch.json`):
\`\`\`json
{
  "version": "0.2.0",
  "configurations": [
    {
      "type": "node",
      "request": "launch",
      "name": "Debug Backend",
      "runtimeExecutable": "npm",
      "runtimeArgs": ["run", "dev"],
      "cwd": "${workspaceFolder}/backend",
      "console": "integratedTerminal"
    }
  ]
}
\`\`\`

**Console Debugging:**
- Add `console.log()` in controllers/routes
- View output in terminal running `npm run dev`

### Frontend Debugging

- Use browser DevTools (F12)
- Console tab for errors
- Network tab for API calls
- React DevTools extension

## Code Quality

### TypeScript

- Run type checking: `npx tsc --noEmit`
- Fix errors before committing
- Use strict types (no `any`)

### Linting

\`\`\`bash
cd frontend
npm run lint
\`\`\`

### Code Formatting

Install Prettier and format on save in VS Code.

## Git Workflow

\`\`\`bash
# Create feature branch
git checkout -b feature/my-feature

# Make changes and commit
git add .
git commit -m "feat: add my feature"

# Push and create PR
git push origin feature/my-feature
\`\`\`

## Troubleshooting

See main [README.md](../README.md#troubleshooting) for common issues.
\`\`\`

### 4. Create Deployment Guide

Create `monolithic-SPA-Express/docs/DEPLOYMENT.md` with production deployment instructions.

### 5. Create Docker Compose (Optional)

Create `monolithic-SPA-Express/docker-compose.yml`:
```yaml
version: '3.8'

services:
  mongodb:
    image: mongo:7
    container_name: ecommerce-mongodb
    ports:
      - "27017:27017"
    volumes:
      - mongodb_data:/data/db
    environment:
      MONGO_INITDB_DATABASE: ecommerce

  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: ecommerce-backend
    ports:
      - "5000:5000"
    depends_on:
      - mongodb
    environment:
      - MONGODB_URI=mongodb://mongodb:27017/ecommerce
      - PORT=5000
      - NODE_ENV=production
      - CORS_ORIGIN=http://localhost:5173
    volumes:
      - ./backend/src:/app/src

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: ecommerce-frontend
    ports:
      - "5173:5173"
    depends_on:
      - backend
    environment:
      - VITE_API_BASE_URL=http://localhost:5000/api

volumes:
  mongodb_data:
```

### 6. Verify Environment Templates

Ensure `.env.example` files exist and are complete:

**Backend `.env.example`:**
```env
PORT=5000
MONGODB_URI=mongodb://localhost:27017/ecommerce
CORS_ORIGIN=http://localhost:5173
NODE_ENV=development
```

**Frontend `.env.example`:**
```env
VITE_API_BASE_URL=http://localhost:5000/api
```

## Todo List

- [ ] Create main README.md with setup instructions
- [ ] Create API.md with endpoint documentation
- [ ] Create DEVELOPMENT.md with development guide
- [ ] Create DEPLOYMENT.md with deployment guide
- [ ] Create docker-compose.yml (optional)
- [ ] Verify backend .env.example complete
- [ ] Verify frontend .env.example complete
- [ ] Add troubleshooting section to README
- [ ] Add architecture diagrams (text-based)
- [ ] Add license information
- [ ] Add contributing guidelines
- [ ] Test documentation by following setup steps
- [ ] Fix any documentation errors
- [ ] Add screenshots (optional)

## Success Criteria

- ✅ README.md provides clear setup instructions
- ✅ New developer can setup project from README alone
- ✅ API documentation covers all endpoints
- ✅ Environment variable templates complete
- ✅ Development guide covers common tasks
- ✅ Troubleshooting section addresses common issues
- ✅ Documentation uses clear, concise language
- ✅ Code examples are accurate and tested
- ✅ Links between documents work correctly

## Risk Assessment

### Risks
1. **Outdated documentation** - Code changes, docs don't
2. **Missing steps** - Docs skip important setup
3. **Wrong examples** - Code examples have errors
4. **Unclear instructions** - Confusing for beginners

### Mitigation
1. Test docs by following them exactly
2. Have someone else follow setup instructions
3. Verify all code examples run correctly
4. Use simple language, avoid jargon

## Security Considerations

- Document secure MongoDB connection strings
- Warn against committing .env files
- Recommend HTTPS in production
- Document rate limiting setup
- Mention security headers for production

## Next Steps

After Phase 05 completion:
1. Project is fully documented
2. Ready for handoff or deployment
3. Consider: CI/CD pipeline, monitoring, logging

## Unresolved Questions

- Should we include Docker deployment by default?
- Need CI/CD pipeline documentation?
- Should we add API testing guide (Postman collection)?
