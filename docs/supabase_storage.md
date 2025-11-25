# Supabase Storage Setup

1. Create buckets
   - `avatars` (Public)
   - `products` (Public)

2. Set policies (public read, authenticated write)

Example (in SQL Editor):
```sql
-- Avatars bucket policy (if required by SQL)
-- Usually managed in Dashboard > Storage > Policies
```

3. Upload files
   - Avatars: `avatars/{userId}.jpg`
   - Products: `products/{timestamp}_{rand}.jpg`

4. Save public URLs in database
   - profiles.profile_image
   - products.image_url
