-- RentLens Supabase schema
-- Run this file in Supabase SQL Editor (Dashboard > SQL > New query)

create extension if not exists "uuid-ossp";

-- 1) Profiles table (1:1 to auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  role text not null check (role in ('Peminjam','Pemilik')),
  bio text,
  profile_image text,
  join_date timestamptz not null default now(),
  is_verified boolean not null default true
);

-- 2) Products table (n:1 to profiles)
create table if not exists public.products (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  image_url text,
  price_per_day numeric not null,
  rating numeric not null default 0,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  owner_username text not null,
  description text,
  category text,
  is_booked boolean not null default false,
  created_at timestamptz not null default now()
);

-- 3) Reviews table (n:1 to products, n:1 to profiles)
create table if not exists public.reviews (
  id uuid primary key default uuid_generate_v4(),
  product_id uuid not null references public.products(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  username text not null,
  user_profile_image text,
  rating numeric not null check (rating >= 1 and rating <= 5),
  comment text not null,
  created_at timestamptz not null default now(),
  -- One review per user per product
  unique(product_id, user_id)
);

-- 4) User reviews table (reviews for users/peminjam by pemilik)
create table if not exists public.user_reviews (
  id uuid primary key default uuid_generate_v4(),
  reviewed_user_id uuid not null references public.profiles(id) on delete cascade,
  reviewed_username text not null,
  reviewed_user_profile_image text,
  reviewer_id uuid not null references public.profiles(id) on delete cascade,
  reviewer_username text not null,
  reviewer_profile_image text,
  rating numeric not null check (rating >= 1 and rating <= 5),
  comment text not null,
  created_at timestamptz not null default now(),
  -- One review per reviewer per reviewed user
  unique(reviewed_user_id, reviewer_id)
);

-- 5) Product availability table (for calendar)
create table if not exists public.product_availability (
  id uuid primary key default uuid_generate_v4(),
  product_id uuid not null references public.products(id) on delete cascade,
  date date not null,
  is_available boolean not null default true,
  reason text, -- 'booked', 'maintenance', 'owner_blocked'
  booking_id text, -- reference to booking if blocked due to booking
  created_at timestamptz not null default now(),
  unique(product_id, date)
);

-- 6) Blackout dates table (owner-defined unavailable periods)
create table if not exists public.blackout_dates (
  id uuid primary key default uuid_generate_v4(),
  product_id uuid not null references public.products(id) on delete cascade,
  start_date date not null,
  end_date date not null,
  reason text not null,
  created_at timestamptz not null default now()
);

-- 7) Conversations table (chat between two users)
create table if not exists public.conversations (
  id uuid primary key default uuid_generate_v4(),
  participant_1_id uuid not null references public.profiles(id) on delete cascade,
  participant_2_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  booking_id text, -- optional reference to booking
  last_message text,
  last_message_time timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 8) Messages table (individual messages in conversations)
create table if not exists public.messages (
  id uuid primary key default uuid_generate_v4(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  message_type text not null default 'text', -- 'text', 'image', 'document'
  attachment_url text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- Create indexes for performance
create index if not exists idx_product_availability_product_date on public.product_availability(product_id, date);
create index if not exists idx_blackout_dates_product on public.blackout_dates(product_id);
create index if not exists idx_conversations_participants on public.conversations(participant_1_id, participant_2_id);
create index if not exists idx_messages_conversation on public.messages(conversation_id, created_at desc);
create index if not exists idx_messages_unread on public.messages(conversation_id, is_read) where is_read = false;

-- Enable RLS
alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.reviews enable row level security;
alter table public.user_reviews enable row level security;
alter table public.product_availability enable row level security;
alter table public.blackout_dates enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;

-- RLS policies
drop policy if exists "read profiles" on public.profiles;
create policy "read profiles" on public.profiles
  for select using (true);

drop policy if exists "insert own profile" on public.profiles;
create policy "insert own profile" on public.profiles
  for insert to authenticated
  with check (auth.uid() = id);

drop policy if exists "update own profile" on public.profiles;
create policy "update own profile" on public.profiles
  for update to authenticated
  using (auth.uid() = id);

drop policy if exists "read products" on public.products;
create policy "read products" on public.products
  for select using (true);

drop policy if exists "insert own product" on public.products;
create policy "insert own product" on public.products
  for insert to authenticated
  with check (auth.uid() = owner_id);

drop policy if exists "update own product" on public.products;
create policy "update own product" on public.products
  for update to authenticated
  using (auth.uid() = owner_id);

drop policy if exists "delete own product" on public.products;
create policy "delete own product" on public.products
  for delete to authenticated
  using (auth.uid() = owner_id);

-- RLS policies for reviews
drop policy if exists "read reviews" on public.reviews;
create policy "read reviews" on public.reviews
  for select using (true);

drop policy if exists "insert own review" on public.reviews;
create policy "insert own review" on public.reviews
  for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "update own review" on public.reviews;
create policy "update own review" on public.reviews
  for update to authenticated
  using (auth.uid() = user_id);

drop policy if exists "delete own review" on public.reviews;
create policy "delete own review" on public.reviews
  for delete to authenticated
  using (auth.uid() = user_id);

-- RLS policies for user reviews
drop policy if exists "read user reviews" on public.user_reviews;
create policy "read user reviews" on public.user_reviews
  for select using (true);

drop policy if exists "insert own user review" on public.user_reviews;
create policy "insert own user review" on public.user_reviews
  for insert to authenticated
  with check (auth.uid() = reviewer_id);

drop policy if exists "update own user review" on public.user_reviews;
create policy "update own user review" on public.user_reviews
  for update to authenticated
  using (auth.uid() = reviewer_id);

drop policy if exists "delete own user review" on public.user_reviews;
create policy "delete own user review" on public.user_reviews
  for delete to authenticated
  using (auth.uid() = reviewer_id);

-- RLS policies for product availability
drop policy if exists "read product availability" on public.product_availability;
create policy "read product availability" on public.product_availability
  for select using (true);

drop policy if exists "manage product availability" on public.product_availability;
create policy "manage product availability" on public.product_availability
  for all to authenticated
  using (true)
  with check (true);

-- RLS policies for blackout dates
drop policy if exists "read blackout dates" on public.blackout_dates;
create policy "read blackout dates" on public.blackout_dates
  for select using (true);

drop policy if exists "manage own blackout dates" on public.blackout_dates;
create policy "manage own blackout dates" on public.blackout_dates
  for all to authenticated
  using (
    exists (
      select 1 from public.products
      where products.id = blackout_dates.product_id
      and products.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.products
      where products.id = blackout_dates.product_id
      and products.owner_id = auth.uid()
    )
  );

-- RLS policies for conversations
drop policy if exists "read own conversations" on public.conversations;
create policy "read own conversations" on public.conversations
  for select to authenticated
  using (auth.uid() = participant_1_id or auth.uid() = participant_2_id);

drop policy if exists "create conversations" on public.conversations;
create policy "create conversations" on public.conversations
  for insert to authenticated
  with check (auth.uid() = participant_1_id or auth.uid() = participant_2_id);

drop policy if exists "update own conversations" on public.conversations;
create policy "update own conversations" on public.conversations
  for update to authenticated
  using (auth.uid() = participant_1_id or auth.uid() = participant_2_id);

-- RLS policies for messages
drop policy if exists "read own messages" on public.messages;
create policy "read own messages" on public.messages
  for select to authenticated
  using (
    exists (
      select 1 from public.conversations
      where conversations.id = messages.conversation_id
      and (conversations.participant_1_id = auth.uid() or conversations.participant_2_id = auth.uid())
    )
  );

drop policy if exists "send messages" on public.messages;
create policy "send messages" on public.messages
  for insert to authenticated
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.conversations
      where conversations.id = messages.conversation_id
      and (conversations.participant_1_id = auth.uid() or conversations.participant_2_id = auth.uid())
    )
  );

drop policy if exists "update own messages" on public.messages;
create policy "update own messages" on public.messages
  for update to authenticated
  using (
    exists (
      select 1 from public.conversations
      where conversations.id = messages.conversation_id
      and (conversations.participant_1_id = auth.uid() or conversations.participant_2_id = auth.uid())
    )
  );
