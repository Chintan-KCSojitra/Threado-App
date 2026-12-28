# Threado Mobile App API Documentation (New & Updated Endpoints)

**Base URL:** `https://api.threadoapp.com`  
**Audience:** Mobile App Developers (Android / iOS / Flutter / React Native) and AI Coding Assistants (Antigravity, Claude, Cursor, etc.)  
**Purpose:** Complete, exact API contract for all **new** and **updated** mobile endpoints deployed to production. Hand this file directly to an AI assistant to implement the mobile networking, models, and UI changes without guessing any endpoint path, parameter, or JSON key.

---

## 1. Quick Index — What to Give Mobile Developers

| Area | Status | Method & Full Endpoint | What Changed / Why Update Mobile App |
| :--- | :--- | :--- | :--- |
| **Events (WA Share & Screenshot)** | **[CHANGED]** | `POST https://api.threadoapp.com/api/v1/user/events` | `product_id` is now **optional**; added `company_id` and `screen` fields so screenshots & WhatsApp shares on company/shade-card screens log properly instead of failing with `422`. Works with or without trailing slash. |
| **Company Shade Cards (Grouped)** | **[NEW]** | `GET https://api.threadoapp.com/api/v1/user/companies/{company_id}/shade-cards` | Returns shade cards separated into **Method 1 (`full_palette_cards`)** and **Method 2 (`single_palette_groups` + `ungrouped_single_cards`)**, including auto-detected `hex_code`, `color_family`, and matched `color`. |
| **Company Profile / List** | **[CHANGED]** | `GET https://api.threadoapp.com/api/v1/user/companies`<br>`GET https://api.threadoapp.com/api/v1/user/companies/{company_id}` | `CompanyOut` now includes `shade_card_groups[]` alongside `shade_cards[]`, with `upload_method`, `group_id`, `hex_code`, `color_family`, and `color` on each card. |
| **Products (Separate Media + WebP Thumbnails)** | **[CHANGED]** | `GET https://api.threadoapp.com/api/v1/user/products`<br>`GET https://api.threadoapp.com/api/v1/user/products/{product_id}`<br>`GET https://api.threadoapp.com/api/v1/user/products/search`<br>`GET https://api.threadoapp.com/api/v1/user/companies/{company_id}/products` | `ProductOut` now splits `media` into separate `images[]` and `videos[]` arrays. Each item in `images`, `videos`, and `media` includes `thumbnail_url` (fast WebP thumbnail/video poster) + `url` (full media). |
| **Thread Image Search** | **[CHANGED]** | `POST https://api.threadoapp.com/api/v1/user/images/match-thread` | Upgraded to thread-only color isolation (`u2netp` + CIEDE2000 + CLIP). Added optional query params `category_id`, `company_id`, and `include_scores=true` (returns ranked `matches` + `detected_color` + `products`). |
| **Mobile OTP Auth** | **[ACTIVE REF]** | `POST https://api.threadoapp.com/api/v1/user/auth/otp/request`<br>`POST https://api.threadoapp.com/api/v1/user/auth/otp/resend`<br>`POST https://api.threadoapp.com/api/v1/user/auth/otp/verify` | Phone OTP request, 60s-cooldown resend, and verify returning Bearer JWT (`TokenResponse`). |

---

## 2. Global API Conventions (Read Before Implementing)

1. **Headers:**
   - JSON requests: `Content-Type: application/json`
   - Multipart file uploads (`match-thread`): `Content-Type: multipart/form-data`
   - Authenticated requests: `Authorization: Bearer <access_token>`
2. **Standard Envelopes:**
   - **Single object (`SingleResponse`):**
     ```json
     {
       "success": true,
       "message": "...",
       "data": { }
     }
     ```
   - **List (`ListResponse`):**
     ```json
     {
       "success": true,
       "message": "...",
       "data": [ ]
     }
     ```
   - **Paginated list (`PaginatedResponse`):**
     ```json
     {
       "success": true,
       "message": "...",
       "data": [ ],
       "pagination": {
         "page": 1,
         "per_page": 20,
         "total": 216,
         "total_pages": 11,
         "has_next": true,
         "has_prev": false
       }
     }
     ```
   - **Errors (FastAPI HTTPException):**
     ```json
     {
       "detail": "Human-readable error message"
     }
     ```
3. **Rule for Media Rendering (Performance):**
   - For product grids/cards/carousels/video posters: always render `item.thumbnail_url ?? item.url`.
   - On full-screen zoom or video playback: use `item.url`.

---

## 3. Detailed Endpoint Specifications

### 3.1 Event Tracking — WhatsApp Share & Screenshot Detection **[CHANGED]**

Previously, calling `POST /api/v1/user/events` without `product_id` (for example on a company profile or shade card screenshot) failed with HTTP `422`. Now `product_id` is **optional**, `company_id` and `screen` are supported, and both trailing-slash and no-trailing-slash URLs work directly (`201 Created`).

- **URL:** `POST https://api.threadoapp.com/api/v1/user/events` (also accepts `/api/v1/user/events/`)
- **Auth:** Optional (`Authorization: Bearer <token>` recommended when user is logged in so `user_id`, `user_name`, `user_phone` appear in the admin panel; anonymous calls store `user_id: null`).
- **Request Body (`ProductEventCreate`):**
  - `event_type` (`string`, **required**): Recommended values:
    - `"whatsapp_share"` (or `"share"` with `"platform": "whatsapp"`)
    - `"screenshot"`
    - `"view"`, `"click"`, `"call_click"`, etc.
  - `product_id` (`UUID | null`, optional): Product ID when event happens on a product.
  - `company_id` (`UUID | null`, optional): Company ID when event happens on a company or shade card screen (if `product_id` is passed and `company_id` is omitted, backend auto-fills `company_id` from the product).
  - `screen` (`string | null`, optional): e.g. `"product_detail"`, `"shade_card"`, `"company_profile"`, `"match_thread"`.
  - `platform` (`string | null`, optional): e.g. `"whatsapp"`, `"android"`, `"ios"`, `"instagram"`, `"copy_link"`. *(If `event_type` is `"whatsapp_share"`, backend auto-sets `platform = "whatsapp"` if omitted.)*
  - `referrer` (`string | null`, optional): Deep link or previous route.
  - `meta` (`object | string | null`, optional): Any extra JSON metadata.

#### Example 1 — Product WhatsApp Share
```json
POST /api/v1/user/events
{
  "event_type": "whatsapp_share",
  "product_id": "3c67671b-dcc7-4597-a645-d4deccbb0117",
  "platform": "whatsapp",
  "screen": "product_detail",
  "meta": {
    "source": "whatsapp_fab"
  }
}
```

#### Example 2 — Product Screenshot Detected
```json
POST /api/v1/user/events
{
  "event_type": "screenshot",
  "product_id": "3c67671b-dcc7-4597-a645-d4deccbb0117",
  "platform": "android",
  "screen": "product_detail"
}
```

#### Example 3 — Non-Product Screenshot (Shade Card / Company Screen)
```json
POST /api/v1/user/events
{
  "event_type": "screenshot",
  "product_id": null,
  "company_id": "a1b2c3d4-1111-2222-3333-444455556666",
  "platform": "ios",
  "screen": "shade_card",
  "meta": {
    "group_name": "Pastel Shades"
  }
}
```

#### Success Response (`201 Created`)
```json
{
  "success": true,
  "message": "Event recorded successfully.",
  "data": {
    "id": "e1f2a3b4-0000-4000-8000-123456789abc",
    "event_type": "whatsapp_share",
    "product_id": "3c67671b-dcc7-4597-a645-d4deccbb0117",
    "company_id": "a1b2c3d4-1111-2222-3333-444455556666",
    "user_id": "f9e8d7c6-0000-4000-8000-abcdef123456",
    "platform": "whatsapp",
    "screen": "product_detail",
    "referrer": null,
    "ip_address": "1.2.3.4",
    "user_agent": "ThreadoApp/1.0",
    "meta": "{\"source\": \"whatsapp_fab\"}",
    "meta_json": { "source": "whatsapp_fab" },
    "product_name": "Polyester Gold 150D",
    "company_name": "Demo Threads",
    "user_name": "Rahul",
    "user_phone": "9876543210",
    "created_at": "2026-12-16T21:00:00Z"
  }
}
```

---

### 3.2 Company Shade Cards — Two Upload Methods (Full Palette & Grouped Single Palette) **[NEW + CHANGED]**

Admin now supports two shade card workflows:
1. **`full_palette`**: Traditional full shade card sheets (`full_palette_cards[]`).
2. **`single_palette`**: Individual shade swatches organized into named groups (`single_palette_groups[]`), plus any ungrouped cards (`ungrouped_single_cards[]`). Each card may also contain auto-detected thread color info (`hex_code`, `color_family`, and `color`).

#### 3.2.1 Dedicated Organized Shade Cards Endpoint **[NEW]**
- **URL:** `GET https://api.threadoapp.com/api/v1/user/companies/{company_id}/shade-cards`
- **Auth:** None required.
- **Success Response (`200 OK`):**
```json
{
  "success": true,
  "message": "Company shade cards fetched successfully.",
  "data": {
    "company_id": "a1b2c3d4-1111-2222-3333-444455556666",
    "company_name": "Demo Threads",
    "shade_card_enabled": true,
    "full_palette_cards": [
      {
        "id": "11111111-1111-1111-1111-111111111111",
        "company_id": "a1b2c3d4-1111-2222-3333-444455556666",
        "group_id": null,
        "image_url": "https://api.threadoapp.com/uploads/shade-cards/full.jpg",
        "name": "Catalog Sheet 1",
        "upload_method": "full_palette",
        "color_id": null,
        "hex_code": null,
        "color_family": null,
        "sort_order": 0,
        "color": null,
        "created_at": "2026-12-16T20:00:00Z"
      }
    ],
    "single_palette_groups": [
      {
        "id": "22222222-2222-2222-2222-222222222222",
        "company_id": "a1b2c3d4-1111-2222-3333-444455556666",
        "name": "Pastel Shades",
        "description": "Summer 2026 single swatches",
        "upload_method": "single_palette",
        "sort_order": 0,
        "is_active": true,
        "cards": [
          {
            "id": "33333333-3333-3333-3333-333333333333",
            "company_id": "a1b2c3d4-1111-2222-3333-444455556666",
            "group_id": "22222222-2222-2222-2222-222222222222",
            "image_url": "https://api.threadoapp.com/uploads/shade-cards/shade_101.jpg",
            "name": "Shade #101",
            "upload_method": "single_palette",
            "color_id": "9149ac3d-eeb1-4bf8-8c79-e709bccf4459",
            "hex_code": "#F3D371",
            "color_family": "yellow",
            "sort_order": 0,
            "color": {
              "id": "9149ac3d-eeb1-4bf8-8c79-e709bccf4459",
              "name": "YELLOW",
              "hex_code": "#F3D371",
              "is_active": true
            },
            "created_at": "2026-12-16T20:10:00Z"
          }
        ],
        "created_at": "2026-12-16T20:05:00Z"
      }
    ],
    "ungrouped_single_cards": []
  }
}
```

#### 3.2.2 Company List & Detail Endpoints **[CHANGED]**
- `GET https://api.threadoapp.com/api/v1/user/companies?page=1&per_page=20&q=...` (also accepts trailing slash `/`)
- `GET https://api.threadoapp.com/api/v1/user/companies/{company_id}`
- Both now include `shade_card_groups: CompanyShadeCardGroupOut[]` in `CompanyOut`, and every item in `shade_cards[]` includes `group_id`, `upload_method`, `color_id`, `hex_code`, `color_family`, `sort_order`, and `color`.

**Mobile UI Implementation Hint for AI:**  
Inside a company's Shade Cards tab (when `shade_card_enabled == true`):
- If `full_palette_cards.length > 0` and `single_palette_groups.length > 0` (or `ungrouped_single_cards.length > 0`), show two sub-tabs or sections: **Full Palette** and **Shades by Group**.
- Render each `single_palette_groups[i]` as a section/carousel/grid titled `group.name`.
- Render a color dot badge with `card.hex_code` + `card.color?.name ?? card.color_family` when non-null.

---

### 3.3 Products — Separate `images` & `videos` + `thumbnail_url` **[CHANGED]**

Product payloads now expose images and videos separately while keeping `media` for backward compatibility:
- `GET https://api.threadoapp.com/api/v1/user/products?page=1&per_page=20&company_id=...&category_id=...&color_id=...&material_id=...&q=...`
- `GET https://api.threadoapp.com/api/v1/user/products/{product_id}`
- `GET https://api.threadoapp.com/api/v1/user/products/search?q=...&page=1&per_page=20`
- `GET https://api.threadoapp.com/api/v1/user/companies/{company_id}/products?page=1&per_page=20`

#### `ProductMediaOut` Item Shape (inside `images[]`, `videos[]`, and `media[]`)
```json
{
  "id": "2e229d37-9891-4087-9547-e93cc4fc1c3f",
  "media_type": "image",
  "url": "https://api.threadoapp.com/uploads/products/images/78a9091c.jpg",
  "thumbnail_url": "https://api.threadoapp.com/uploads/products/images/78a9091c_thumb.webp",
  "title": null,
  "is_primary": true,
  "sort_order": 0
}
```
And for a video item inside `videos[]`:
```json
{
  "id": "7b9a2210-1234-4abc-9999-111122223333",
  "media_type": "video",
  "url": "https://api.threadoapp.com/uploads/products/videos/demo.mp4",
  "thumbnail_url": "https://api.threadoapp.com/uploads/products/thumbnails/abc123.webp",
  "title": null,
  "is_primary": false,
  "sort_order": 1
}
```

#### Relevant `ProductOut` Fields
```json
{
  "id": "3c67671b-dcc7-4597-a645-d4deccbb0117",
  "name": "Polyester Gold 150D",
  "description": "...",
  "price": null,
  "stock": 100,
  "is_active": true,
  "company_id": "...",
  "category_id": "...",
  "category": { "id": "...", "name": "...", "image_url": "..." },
  "company": { "id": "...", "name": "..." },
  "images": [ ],
  "videos": [ ],
  "media": [ ],
  "colors": [ { "id": "...", "name": "YELLOW", "hex_code": "#F3D371", "is_active": true } ],
  "materials": [ ],
  "denier": "150D",
  "meter": 5000.0,
  "packing": "Box",
  "pis": "12",
  "gross_weight": 1.2,
  "net_weight": 1.0,
  "tube_size": "Standard",
  "min_quantity": 10.0,
  "stock_details": "Ready stock",
  "manufacturing_time": "2 days",
  "created_at": "2026-12-16T18:00:00Z"
}
```

**Mobile UI Implementation Hint for AI:**  
- Use `product.images` for the photo carousel (`product.images[i].thumbnail_url ?? product.images[i].url` for thumbnails, `.url` on full-screen zoom).
- Use `product.videos` for the dedicated video player / video tab (`video.thumbnail_url` as poster image, `video.url` for streaming).

---

### 3.4 Hybrid Thread Image Search (`match-thread`) **[CHANGED]**

Matching now isolates ONLY the thread region (`u2netp` + border/glare/cap filtering) and scores all images per product using CIEDE2000 ΔE + texture/fineness + foreground CLIP similarity.

- **URL:** `POST https://api.threadoapp.com/api/v1/user/images/match-thread`
- **Content-Type:** `multipart/form-data`
- **Form Field:**
  - `file` (**required**): Image file (`jpg`, `jpeg`, `png`, `webp`)
- **Optional Query Parameters:**
  - `category_id` (`UUID`, optional): Restrict matches to a category
  - `company_id` (`UUID`, optional): Restrict matches to a company
  - `include_scores` (`boolean`, optional, default `false`):
    - **`false` (backward-compatible default):** returns `{ success, message, data: ProductOut[] }`
    - **`true` (recommended for new UI):** returns `{ success, message, data: { products, matches, detected_color } }`

#### Response Example with `include_scores=true` (`200 OK`)
```json
POST /api/v1/user/images/match-thread?include_scores=true
{
  "success": true,
  "message": "Matching products found.",
  "data": {
    "products": [
      {
        "id": "3c67671b-dcc7-4597-a645-d4deccbb0117",
        "name": "Polyester Gold 150D",
        "images": [
          {
            "id": "...",
            "media_type": "image",
            "url": "https://api.threadoapp.com/uploads/products/images/78a9091c.jpg",
            "thumbnail_url": "https://api.threadoapp.com/uploads/products/images/78a9091c_thumb.webp",
            "title": null,
            "is_primary": true,
            "sort_order": 0
          }
        ],
        "videos": []
      }
    ],
    "matches": [
      {
        "product_id": "3c67671b-dcc7-4597-a645-d4deccbb0117",
        "score": 0.0,
        "confidence_pct": 100.0
      }
    ],
    "detected_color": {
      "colors": [
        {
          "hex": "#F3D371",
          "rgb": [243, 211, 113],
          "lab": [85.5, -1.18, 52.27],
          "weight": 1.0,
          "color_family": "yellow"
        }
      ],
      "primary_hex": "#F3D371",
      "primary_lab": [85.5, -1.18, 52.27],
      "color_family": "yellow",
      "is_multicolor": false
    }
  }
}
```

#### No-Match Case (`200 OK`)
- With `include_scores=false`: `{"success": true, "message": "No matching products found.", "data": []}`
- With `include_scores=true`: `{"success": true, "message": "No matching products found.", "data": {"products": [], "matches": [], "detected_color": null}}`

---

### 3.5 Mobile OTP Auth (Reference)

- **`POST /api/v1/user/auth/otp/request`**  
  Body: `{ "phone": "9876543210" }` -> `200 OK`: `{ "success": true, "message": "OTP sent successfully.", "data": "OTP sent." }`
- **`POST /api/v1/user/auth/otp/resend`**  
  Body: `{ "phone": "9876543210" }` -> `200 OK` (enforces 60s cooldown; returns `429` if requested earlier).
- **`POST /api/v1/user/auth/otp/verify`**  
  Body: `{ "phone": "9876543210", "otp": "123456" }` -> `200 OK`:
  ```json
  {
    "success": true,
    "message": "Logged in successfully.",
    "data": {
      "access_token": "<jwt>",
      "token_type": "bearer",
      "user_id": "...",
      "role": "user",
      "phone": "9876543210"
    }
  }
  ```

---

## 4. Reference Data Models (For AI Code Generation)

```ts
export interface ProductMedia {
  id: string;
  media_type: 'image' | 'video' | string;
  url: string;
  thumbnail_url?: string | null;
  title?: string | null;
  is_primary: boolean;
  sort_order: number;
}

export interface ShadeCardColor {
  id: string;
  name: string;
  hex_code?: string | null;
  is_active: boolean;
}

export interface CompanyShadeCard {
  id: string;
  company_id: string;
  group_id?: string | null;
  image_url: string;
  name?: string | null;
  upload_method: 'full_palette' | 'single_palette' | string;
  color_id?: string | null;
  hex_code?: string | null;
  color_family?: string | null;
  sort_order: number;
  color?: ShadeCardColor | null;
  created_at: string;
}

export interface CompanyShadeCardGroup {
  id: string;
  company_id: string;
  name: string;
  description?: string | null;
  upload_method: string;
  sort_order: number;
  is_active: boolean;
  cards: CompanyShadeCard[];
  created_at: string;
}

export interface CompanyShadeCardsResponse {
  company_id: string;
  company_name: string;
  shade_card_enabled: boolean;
  full_palette_cards: CompanyShadeCard[];
  single_palette_groups: CompanyShadeCardGroup[];
  ungrouped_single_cards: CompanyShadeCard[];
}

export interface TrackEventRequest {
  event_type: string; // "whatsapp_share" | "screenshot" | "share" | "view" | "click"
  product_id?: string | null;
  company_id?: string | null;
  screen?: string | null;
  platform?: string | null; // "whatsapp" | "android" | "ios"
  referrer?: string | null;
  meta?: Record<string, any> | string | null;
}

export interface ThreadMatchWithScoresResponse {
  products: any[]; // ProductOut[]
  matches: Array<{
    product_id: string;
    score: number;
    confidence_pct: number;
  }>;
  detected_color: {
    colors: Array<{
      hex: string;
      rgb: number[];
      lab: number[];
      weight: number;
      color_family: string;
    }>;
    primary_hex?: string | null;
    primary_lab?: number[] | null;
    color_family: string;
    is_multicolor: boolean;
  } | null;
}
```

---

## 5. AI Implementation Checklist

When feeding this document to an AI coding assistant for the mobile app:
1. Update the **Event Logger** service so `product_id` is optional and pass `company_id`, `screen`, and `platform` on every WhatsApp click (`event_type: "whatsapp_share"`) and OS screenshot listener callback (`event_type: "screenshot"`).
2. Update the **Product Detail & Product Card** widgets to read `product.images` and `product.videos` separately, using `thumbnail_url ?? url` for list thumbnails/video posters and `url` for full viewer/video player.
3. Update the **Company Shade Card Screen** to call `GET /api/v1/user/companies/{company_id}/shade-cards` and render **Full Palette (`full_palette_cards`)** vs **Grouped Single Palette (`single_palette_groups`)** + color badges (`hex_code`, `color?.name`).
4. Update the **Pick Thread / Visual Search Screen** to call `POST /api/v1/user/images/match-thread?include_scores=true` (with optional `category_id` / `company_id`), display the detected thread color chip (`detected_color.primary_hex` / `color_family`), and optionally show match confidence (`confidence_pct%`).
