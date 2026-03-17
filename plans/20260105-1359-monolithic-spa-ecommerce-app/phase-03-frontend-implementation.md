# Phase 03: Frontend Implementation

**Status:** Planned
**Priority:** High
**Dependencies:** Phase 01 (Setup), Phase 02 (Backend API)

## Context Links

- [Main Plan](plan.md)
- [Phase 02: Backend API](phase-02-backend-api.md)
- [Phase 04: Integration Testing](phase-04-integration-testing.md)

## Overview

Build React SPA with product form and list. Implement API service layer, form submission, and auto-refresh after save.

## Key Insights

- Axios centralizes HTTP logic
- Controlled components for form state
- useEffect for fetching products on mount
- Re-fetch after successful create (auto-refresh)
- Basic validation client-side, rely on server validation
- Simple state management (useState) sufficient for small app

## Requirements

### Functional
- Product form with name (text input) and quantity (number input)
- Save button submits form to backend
- Display success/error messages
- Product list displays all products from database
- Auto-refresh list after successful product creation
- Clear form after successful submission

### Non-Functional
- Responsive design (mobile-friendly)
- Loading states during API calls
- Error handling for network failures
- Accessible form labels
- Clean, simple UI

## Architecture

```
frontend/src/
├── components/
│   ├── ProductForm.tsx          # Form component
│   ├── ProductList.tsx          # List component
│   └── ProductItem.tsx          # Single product display
├── services/
│   └── api.ts                   # Axios API client
├── types/
│   └── product.types.ts         # TypeScript types
├── App.tsx                      # Main app component
├── App.css                      # Styling
└── main.tsx
```

## Related Code Files

### To Create
- `frontend/src/types/product.types.ts`
- `frontend/src/services/api.ts`
- `frontend/src/components/ProductForm.tsx`
- `frontend/src/components/ProductList.tsx`
- `frontend/src/components/ProductItem.tsx`
- `frontend/src/App.css`

### To Modify
- `frontend/src/App.tsx` - Add ProductForm and ProductList components
- `frontend/.env` - Add API base URL

## Implementation Steps

### 1. Setup Environment Variables
Create `frontend/.env`:
```env
VITE_API_BASE_URL=http://localhost:5000/api
```

### 2. Create TypeScript Types
Create `frontend/src/types/product.types.ts`:
```typescript
export interface Product {
  _id: string;
  name: string;
  quantity: number;
  createdAt: string;
  updatedAt: string;
}

export interface CreateProductDTO {
  name: string;
  quantity: number;
}

export interface ApiResponse<T> {
  success: boolean;
  data?: T;
  count?: number;
  message?: string;
  errors?: string[];
}
```

### 3. Create API Service
Create `frontend/src/services/api.ts`:
```typescript
import axios from 'axios';
import { Product, CreateProductDTO, ApiResponse } from '../types/product.types';

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:5000/api';

const apiClient = axios.create({
  baseURL: API_BASE_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

export const productApi = {
  // Get all products
  getAllProducts: async (): Promise<Product[]> => {
    const response = await apiClient.get<ApiResponse<Product[]>>('/products');
    return response.data.data || [];
  },

  // Create product
  createProduct: async (product: CreateProductDTO): Promise<Product> => {
    const response = await apiClient.post<ApiResponse<Product>>('/products', product);
    if (!response.data.data) {
      throw new Error('Failed to create product');
    }
    return response.data.data;
  },

  // Get single product (optional)
  getProduct: async (id: string): Promise<Product> => {
    const response = await apiClient.get<ApiResponse<Product>>(`/products/${id}`);
    if (!response.data.data) {
      throw new Error('Product not found');
    }
    return response.data.data;
  },

  // Update product (optional)
  updateProduct: async (id: string, updates: Partial<CreateProductDTO>): Promise<Product> => {
    const response = await apiClient.put<ApiResponse<Product>>(`/products/${id}`, updates);
    if (!response.data.data) {
      throw new Error('Failed to update product');
    }
    return response.data.data;
  },

  // Delete product (optional)
  deleteProduct: async (id: string): Promise<void> => {
    await apiClient.delete(`/products/${id}`);
  },
};
```

### 4. Create Product Form Component
Create `frontend/src/components/ProductForm.tsx`:
```typescript
import React, { useState, FormEvent } from 'react';
import { productApi } from '../services/api';
import { CreateProductDTO } from '../types/product.types';

interface ProductFormProps {
  onProductCreated: () => void;
}

export const ProductForm: React.FC<ProductFormProps> = ({ onProductCreated }) => {
  const [formData, setFormData] = useState<CreateProductDTO>({
    name: '',
    quantity: 0,
  });
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState(false);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setLoading(true);
    setError(null);
    setSuccess(false);

    try {
      await productApi.createProduct(formData);

      // Reset form
      setFormData({ name: '', quantity: 0 });
      setSuccess(true);

      // Trigger refresh of product list
      onProductCreated();

      // Clear success message after 3 seconds
      setTimeout(() => setSuccess(false), 3000);
    } catch (err: any) {
      const errorMessage = err.response?.data?.errors?.join(', ')
        || err.response?.data?.message
        || 'Failed to create product';
      setError(errorMessage);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="product-form-container">
      <h2>Add New Product</h2>

      {error && (
        <div className="alert alert-error">
          {error}
        </div>
      )}

      {success && (
        <div className="alert alert-success">
          Product created successfully!
        </div>
      )}

      <form onSubmit={handleSubmit} className="product-form">
        <div className="form-group">
          <label htmlFor="name">Product Name:</label>
          <input
            type="text"
            id="name"
            value={formData.name}
            onChange={(e) => setFormData({ ...formData, name: e.target.value })}
            placeholder="Enter product name"
            required
            disabled={loading}
          />
        </div>

        <div className="form-group">
          <label htmlFor="quantity">Quantity:</label>
          <input
            type="number"
            id="quantity"
            value={formData.quantity}
            onChange={(e) => setFormData({ ...formData, quantity: parseInt(e.target.value) || 0 })}
            placeholder="Enter quantity"
            min="0"
            required
            disabled={loading}
          />
        </div>

        <button type="submit" disabled={loading} className="btn-primary">
          {loading ? 'Saving...' : 'Save Product'}
        </button>
      </form>
    </div>
  );
};

export default ProductForm;
```

### 5. Create Product Item Component
Create `frontend/src/components/ProductItem.tsx`:
```typescript
import React from 'react';
import { Product } from '../types/product.types';

interface ProductItemProps {
  product: Product;
}

export const ProductItem: React.FC<ProductItemProps> = ({ product }) => {
  return (
    <div className="product-item">
      <div className="product-info">
        <h3>{product.name}</h3>
        <p className="product-quantity">Quantity: {product.quantity}</p>
      </div>
      <div className="product-meta">
        <small>Added: {new Date(product.createdAt).toLocaleDateString()}</small>
      </div>
    </div>
  );
};

export default ProductItem;
```

### 6. Create Product List Component
Create `frontend/src/components/ProductList.tsx`:
```typescript
import React, { useState, useEffect } from 'react';
import { productApi } from '../services/api';
import { Product } from '../types/product.types';
import ProductItem from './ProductItem';

interface ProductListProps {
  refreshTrigger: number;
}

export const ProductList: React.FC<ProductListProps> = ({ refreshTrigger }) => {
  const [products, setProducts] = useState<Product[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetchProducts();
  }, [refreshTrigger]);

  const fetchProducts = async () => {
    setLoading(true);
    setError(null);

    try {
      const data = await productApi.getAllProducts();
      setProducts(data);
    } catch (err: any) {
      const errorMessage = err.response?.data?.message || 'Failed to fetch products';
      setError(errorMessage);
    } finally {
      setLoading(false);
    }
  };

  if (loading) {
    return <div className="loading">Loading products...</div>;
  }

  if (error) {
    return (
      <div className="alert alert-error">
        {error}
        <button onClick={fetchProducts} className="btn-retry">Retry</button>
      </div>
    );
  }

  return (
    <div className="product-list-container">
      <h2>Product List ({products.length})</h2>

      {products.length === 0 ? (
        <p className="empty-message">No products yet. Add your first product above!</p>
      ) : (
        <div className="product-list">
          {products.map((product) => (
            <ProductItem key={product._id} product={product} />
          ))}
        </div>
      )}
    </div>
  );
};

export default ProductList;
```

### 7. Update App Component
Modify `frontend/src/App.tsx`:
```typescript
import { useState } from 'react';
import ProductForm from './components/ProductForm';
import ProductList from './components/ProductList';
import './App.css';

function App() {
  const [refreshTrigger, setRefreshTrigger] = useState(0);

  const handleProductCreated = () => {
    // Increment trigger to refresh product list
    setRefreshTrigger((prev) => prev + 1);
  };

  return (
    <div className="app">
      <header className="app-header">
        <h1>E-commerce Product Manager</h1>
      </header>

      <main className="app-main">
        <div className="container">
          <ProductForm onProductCreated={handleProductCreated} />
          <ProductList refreshTrigger={refreshTrigger} />
        </div>
      </main>
    </div>
  );
}

export default App;
```

### 8. Add Styling
Create `frontend/src/App.css`:
```css
* {
  box-sizing: border-box;
  margin: 0;
  padding: 0;
}

body {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', 'Oxygen',
    'Ubuntu', 'Cantarell', 'Fira Sans', 'Droid Sans', 'Helvetica Neue',
    sans-serif;
  background-color: #f5f5f5;
}

.app {
  min-height: 100vh;
}

.app-header {
  background-color: #282c34;
  padding: 2rem;
  color: white;
  text-align: center;
  box-shadow: 0 2px 4px rgba(0, 0, 0, 0.1);
}

.app-main {
  padding: 2rem 1rem;
}

.container {
  max-width: 800px;
  margin: 0 auto;
}

/* Product Form */
.product-form-container {
  background: white;
  padding: 2rem;
  border-radius: 8px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
  margin-bottom: 2rem;
}

.product-form-container h2 {
  margin-bottom: 1.5rem;
  color: #333;
}

.product-form {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.form-group {
  display: flex;
  flex-direction: column;
  gap: 0.5rem;
}

.form-group label {
  font-weight: 500;
  color: #555;
}

.form-group input {
  padding: 0.75rem;
  border: 1px solid #ddd;
  border-radius: 4px;
  font-size: 1rem;
}

.form-group input:focus {
  outline: none;
  border-color: #4CAF50;
}

.form-group input:disabled {
  background-color: #f5f5f5;
  cursor: not-allowed;
}

.btn-primary {
  padding: 0.75rem 1.5rem;
  background-color: #4CAF50;
  color: white;
  border: none;
  border-radius: 4px;
  font-size: 1rem;
  font-weight: 500;
  cursor: pointer;
  transition: background-color 0.3s;
}

.btn-primary:hover {
  background-color: #45a049;
}

.btn-primary:disabled {
  background-color: #cccccc;
  cursor: not-allowed;
}

/* Alerts */
.alert {
  padding: 1rem;
  border-radius: 4px;
  margin-bottom: 1rem;
}

.alert-success {
  background-color: #d4edda;
  color: #155724;
  border: 1px solid #c3e6cb;
}

.alert-error {
  background-color: #f8d7da;
  color: #721c24;
  border: 1px solid #f5c6cb;
}

/* Product List */
.product-list-container {
  background: white;
  padding: 2rem;
  border-radius: 8px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
}

.product-list-container h2 {
  margin-bottom: 1.5rem;
  color: #333;
}

.product-list {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.product-item {
  padding: 1rem;
  border: 1px solid #e0e0e0;
  border-radius: 4px;
  background-color: #fafafa;
}

.product-info h3 {
  color: #333;
  margin-bottom: 0.5rem;
}

.product-quantity {
  color: #666;
  font-size: 0.95rem;
}

.product-meta small {
  color: #999;
  font-size: 0.85rem;
}

.empty-message {
  text-align: center;
  color: #999;
  padding: 2rem;
}

.loading {
  text-align: center;
  padding: 2rem;
  color: #666;
}

.btn-retry {
  margin-left: 1rem;
  padding: 0.5rem 1rem;
  background-color: #007bff;
  color: white;
  border: none;
  border-radius: 4px;
  cursor: pointer;
}

.btn-retry:hover {
  background-color: #0056b3;
}

/* Responsive */
@media (max-width: 768px) {
  .app-header {
    padding: 1.5rem 1rem;
  }

  .app-main {
    padding: 1rem 0.5rem;
  }

  .product-form-container,
  .product-list-container {
    padding: 1.5rem;
  }
}
```

### 9. Test Frontend
```bash
cd frontend
npm run dev
```

Open browser to `http://localhost:5173` and test:
1. Fill product form
2. Click save
3. Verify product appears in list
4. Verify form clears after save
5. Verify success message shows

## Todo List

- [ ] Setup environment variables (.env)
- [ ] Create TypeScript types for Product
- [ ] Create API service with axios
- [ ] Create ProductForm component
- [ ] Create ProductItem component
- [ ] Create ProductList component
- [ ] Update App component to integrate form and list
- [ ] Add CSS styling
- [ ] Test form submission
- [ ] Test product list display
- [ ] Test auto-refresh after save
- [ ] Test error handling (backend off)
- [ ] Test validation errors display
- [ ] Test loading states
- [ ] Verify responsive design on mobile

## Success Criteria

- ✅ Product form displays name and quantity inputs
- ✅ Save button submits data to backend
- ✅ Success message shows after save
- ✅ Form clears after successful submission
- ✅ Product list displays all products from database
- ✅ List auto-refreshes after new product created
- ✅ Error messages display for failed requests
- ✅ Loading states show during API calls
- ✅ UI is responsive on mobile devices
- ✅ No console errors in browser

## Risk Assessment

### Risks
1. **CORS errors** - Backend not allowing frontend origin
2. **Environment variable not loaded** - API calls fail
3. **Type mismatches** - Backend returns different format
4. **Stale data** - List doesn't refresh after create

### Mitigation
1. Verify CORS_ORIGIN in backend .env
2. Check VITE_ prefix on env vars
3. Type API responses properly
4. Use refreshTrigger state to force re-fetch

## Security Considerations

- Never expose backend secrets in frontend code
- Use environment variables for API URL
- Validate inputs client-side (UX) and server-side (security)
- Handle API errors gracefully without exposing internals
- Sanitize user inputs before display (XSS prevention)

## Next Steps

After Phase 03 completion:
1. Proceed to [Phase 04: Integration Testing](phase-04-integration-testing.md)
2. Test full end-to-end workflow
3. Fix any integration bugs

## Unresolved Questions

- Should we add edit/delete buttons in product list?
- Need confirmation dialogs for destructive actions?
- Should we add search/filter functionality?
