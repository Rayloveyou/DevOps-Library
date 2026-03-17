# Phase 02: Backend API Implementation

**Status:** Planned
**Priority:** High
**Dependencies:** Phase 01 (Project Setup)

## Context Links

- [Main Plan](plan.md)
- [Phase 01: Project Setup](phase-01-project-setup.md)
- [Phase 03: Frontend Implementation](phase-03-frontend-implementation.md)

## Overview

Implement RESTful API with Express for product CRUD operations. Create Mongoose schema, routes, controllers, and input validation.

## Key Insights

- Mongoose schema enforces data structure at DB level
- Express validator prevents invalid data
- RESTful conventions: POST create, GET read, PUT update, DELETE delete
- Centralized error handling improves maintainability
- CORS must allow frontend origin

## Requirements

### Functional
- Product model: name (string, required), quantity (number, required, min: 0)
- POST `/api/products` - Create product
- GET `/api/products` - List all products
- GET `/api/products/:id` - Get single product (optional)
- PUT `/api/products/:id` - Update product (optional)
- DELETE `/api/products/:id` - Delete product (optional)
- Input validation on all endpoints
- Proper error responses

### Non-Functional
- Response time < 200ms for list/create
- Validate all inputs server-side
- Return consistent JSON responses
- Handle MongoDB connection errors gracefully

## Architecture

```
backend/src/
├── models/
│   └── product.model.ts         # Mongoose schema
├── routes/
│   └── product.routes.ts        # Express routes
├── controllers/
│   └── product.controller.ts    # Business logic
├── middleware/
│   └── error.middleware.ts      # Error handling
├── validators/
│   └── product.validator.ts     # Input validation
├── types/
│   └── product.types.ts         # TypeScript types
├── app.ts                       # Updated with routes
└── server.ts
```

## Related Code Files

### To Create
- `backend/src/models/product.model.ts`
- `backend/src/controllers/product.controller.ts`
- `backend/src/routes/product.routes.ts`
- `backend/src/validators/product.validator.ts`
- `backend/src/middleware/error.middleware.ts`
- `backend/src/types/product.types.ts`

### To Modify
- `backend/src/app.ts` - Add product routes

## Implementation Steps

### 1. Create Product TypeScript Types
Create `backend/src/types/product.types.ts`:
```typescript
export interface IProduct {
  name: string;
  quantity: number;
  createdAt?: Date;
  updatedAt?: Date;
}

export interface CreateProductDTO {
  name: string;
  quantity: number;
}

export interface UpdateProductDTO {
  name?: string;
  quantity?: number;
}
```

### 2. Create Product Mongoose Model
Create `backend/src/models/product.model.ts`:
```typescript
import mongoose, { Schema, Document } from 'mongoose';
import { IProduct } from '../types/product.types';

export interface IProductDocument extends IProduct, Document {}

const productSchema = new Schema<IProductDocument>(
  {
    name: {
      type: String,
      required: [true, 'Product name is required'],
      trim: true,
      minlength: [1, 'Product name cannot be empty'],
      maxlength: [100, 'Product name too long'],
    },
    quantity: {
      type: Number,
      required: [true, 'Quantity is required'],
      min: [0, 'Quantity cannot be negative'],
      validate: {
        validator: Number.isInteger,
        message: 'Quantity must be an integer',
      },
    },
  },
  {
    timestamps: true,
  }
);

export const Product = mongoose.model<IProductDocument>('Product', productSchema);
```

### 3. Create Product Controller
Create `backend/src/controllers/product.controller.ts`:
```typescript
import { Request, Response, NextFunction } from 'express';
import { Product } from '../models/product.model';
import { CreateProductDTO } from '../types/product.types';

export class ProductController {
  // Create product
  static async createProduct(req: Request, res: Response, next: NextFunction) {
    try {
      const { name, quantity }: CreateProductDTO = req.body;

      const product = await Product.create({ name, quantity });

      res.status(201).json({
        success: true,
        data: product,
      });
    } catch (error) {
      next(error);
    }
  }

  // Get all products
  static async getAllProducts(req: Request, res: Response, next: NextFunction) {
    try {
      const products = await Product.find().sort({ createdAt: -1 });

      res.status(200).json({
        success: true,
        count: products.length,
        data: products,
      });
    } catch (error) {
      next(error);
    }
  }

  // Get single product
  static async getProduct(req: Request, res: Response, next: NextFunction) {
    try {
      const product = await Product.findById(req.params.id);

      if (!product) {
        return res.status(404).json({
          success: false,
          message: 'Product not found',
        });
      }

      res.status(200).json({
        success: true,
        data: product,
      });
    } catch (error) {
      next(error);
    }
  }

  // Update product
  static async updateProduct(req: Request, res: Response, next: NextFunction) {
    try {
      const product = await Product.findByIdAndUpdate(
        req.params.id,
        req.body,
        { new: true, runValidators: true }
      );

      if (!product) {
        return res.status(404).json({
          success: false,
          message: 'Product not found',
        });
      }

      res.status(200).json({
        success: true,
        data: product,
      });
    } catch (error) {
      next(error);
    }
  }

  // Delete product
  static async deleteProduct(req: Request, res: Response, next: NextFunction) {
    try {
      const product = await Product.findByIdAndDelete(req.params.id);

      if (!product) {
        return res.status(404).json({
          success: false,
          message: 'Product not found',
        });
      }

      res.status(200).json({
        success: true,
        message: 'Product deleted successfully',
      });
    } catch (error) {
      next(error);
    }
  }
}
```

### 4. Create Input Validators
Create `backend/src/validators/product.validator.ts`:
```typescript
import { Request, Response, NextFunction } from 'express';

export class ProductValidator {
  static validateCreateProduct(req: Request, res: Response, next: NextFunction) {
    const { name, quantity } = req.body;
    const errors: string[] = [];

    // Validate name
    if (!name || typeof name !== 'string') {
      errors.push('Name is required and must be a string');
    } else if (name.trim().length === 0) {
      errors.push('Name cannot be empty');
    } else if (name.length > 100) {
      errors.push('Name is too long (max 100 characters)');
    }

    // Validate quantity
    if (quantity === undefined || quantity === null) {
      errors.push('Quantity is required');
    } else if (typeof quantity !== 'number') {
      errors.push('Quantity must be a number');
    } else if (!Number.isInteger(quantity)) {
      errors.push('Quantity must be an integer');
    } else if (quantity < 0) {
      errors.push('Quantity cannot be negative');
    }

    if (errors.length > 0) {
      return res.status(400).json({
        success: false,
        errors,
      });
    }

    next();
  }

  static validateUpdateProduct(req: Request, res: Response, next: NextFunction) {
    const { name, quantity } = req.body;
    const errors: string[] = [];

    // Validate name if provided
    if (name !== undefined) {
      if (typeof name !== 'string') {
        errors.push('Name must be a string');
      } else if (name.trim().length === 0) {
        errors.push('Name cannot be empty');
      } else if (name.length > 100) {
        errors.push('Name is too long (max 100 characters)');
      }
    }

    // Validate quantity if provided
    if (quantity !== undefined) {
      if (typeof quantity !== 'number') {
        errors.push('Quantity must be a number');
      } else if (!Number.isInteger(quantity)) {
        errors.push('Quantity must be an integer');
      } else if (quantity < 0) {
        errors.push('Quantity cannot be negative');
      }
    }

    if (errors.length > 0) {
      return res.status(400).json({
        success: false,
        errors,
      });
    }

    next();
  }
}
```

### 5. Create Error Middleware
Create `backend/src/middleware/error.middleware.ts`:
```typescript
import { Request, Response, NextFunction } from 'express';

export const errorHandler = (
  error: any,
  req: Request,
  res: Response,
  next: NextFunction
) => {
  console.error('Error:', error);

  // Mongoose validation error
  if (error.name === 'ValidationError') {
    const errors = Object.values(error.errors).map((err: any) => err.message);
    return res.status(400).json({
      success: false,
      errors,
    });
  }

  // Mongoose cast error (invalid ObjectId)
  if (error.name === 'CastError') {
    return res.status(400).json({
      success: false,
      message: 'Invalid ID format',
    });
  }

  // Mongoose duplicate key error
  if (error.code === 11000) {
    return res.status(400).json({
      success: false,
      message: 'Duplicate entry',
    });
  }

  // Default error
  res.status(error.statusCode || 500).json({
    success: false,
    message: error.message || 'Internal server error',
  });
};
```

### 6. Create Product Routes
Create `backend/src/routes/product.routes.ts`:
```typescript
import { Router } from 'express';
import { ProductController } from '../controllers/product.controller';
import { ProductValidator } from '../validators/product.validator';

const router = Router();

router.post(
  '/',
  ProductValidator.validateCreateProduct,
  ProductController.createProduct
);

router.get('/', ProductController.getAllProducts);

router.get('/:id', ProductController.getProduct);

router.put(
  '/:id',
  ProductValidator.validateUpdateProduct,
  ProductController.updateProduct
);

router.delete('/:id', ProductController.deleteProduct);

export default router;
```

### 7. Update Express App
Modify `backend/src/app.ts` to add routes and error handler:
```typescript
import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import productRoutes from './routes/product.routes';
import { errorHandler } from './middleware/error.middleware';

dotenv.config();

const app = express();

// Middleware
app.use(cors({ origin: process.env.CORS_ORIGIN }));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Routes
app.get('/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.use('/api/products', productRoutes);

// Error handler (must be last)
app.use(errorHandler);

export default app;
```

### 8. Test API Endpoints
Test with curl or Postman:
```bash
# Create product
curl -X POST http://localhost:5000/api/products \
  -H "Content-Type: application/json" \
  -d '{"name":"Laptop","quantity":10}'

# Get all products
curl http://localhost:5000/api/products

# Get single product
curl http://localhost:5000/api/products/{id}

# Update product
curl -X PUT http://localhost:5000/api/products/{id} \
  -H "Content-Type: application/json" \
  -d '{"quantity":15}'

# Delete product
curl -X DELETE http://localhost:5000/api/products/{id}
```

## Todo List

- [ ] Create TypeScript types for Product
- [ ] Create Mongoose Product model with validation
- [ ] Create ProductController with CRUD methods
- [ ] Create input validators
- [ ] Create error handling middleware
- [ ] Create product routes
- [ ] Update app.ts with routes and error handler
- [ ] Test POST /api/products (create)
- [ ] Test GET /api/products (list all)
- [ ] Test GET /api/products/:id (get one)
- [ ] Test PUT /api/products/:id (update)
- [ ] Test DELETE /api/products/:id (delete)
- [ ] Verify validation errors return 400
- [ ] Verify invalid IDs return proper errors
- [ ] Check MongoDB documents are created correctly

## Success Criteria

- ✅ POST `/api/products` creates product and returns 201
- ✅ GET `/api/products` returns array of all products
- ✅ Product model validates name and quantity
- ✅ Invalid data returns 400 with error messages
- ✅ Invalid ObjectId returns 400
- ✅ MongoDB documents saved with timestamps
- ✅ CORS allows frontend origin
- ✅ All TypeScript types compile without errors
- ✅ Error responses follow consistent format

## Risk Assessment

### Risks
1. **MongoDB validation vs Express validation** - Duplication of effort
2. **Missing ObjectId validation** - Invalid IDs crash server
3. **CORS misconfiguration** - Frontend blocked

### Mitigation
1. Use both: Express catches early, Mongoose enforces at DB
2. CastError handling in error middleware
3. Test CORS with frontend origin explicitly

## Security Considerations

- Validate all inputs server-side (never trust client)
- Sanitize strings to prevent NoSQL injection
- Use Mongoose built-in sanitization
- Limit request body size (express.json limit)
- Add rate limiting in production
- Don't expose stack traces in production errors

## Next Steps

After Phase 02 completion:
1. Proceed to [Phase 03: Frontend Implementation](phase-03-frontend-implementation.md)
2. Create React components for product form and list
3. Connect frontend to backend API

## Unresolved Questions

- Should we add pagination for product list?
- Need rate limiting middleware now or later?
- Should we add product search/filter endpoints?
