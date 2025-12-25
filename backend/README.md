# Backend API

Next.js API backend for Calendar App.

## Setup

1. Install dependencies: `npm install`
2. Set up PostgreSQL database
3. Configure `.env.local` with your database URL and API keys
4. Run migrations: `npm run db:migrate`
5. Start dev server: `npm run dev`

## API Routes

All routes are under `/api/`:

- `/auth/[...nextauth]` - NextAuth.js authentication
- `/users` - User management
- `/contexts` - Context CRUD
- `/events` - Event management
- `/booking-links` - Booking link management
- `/availability` - Availability calculation
- `/ai/context` - AI context generation

## Database

Uses Prisma ORM with PostgreSQL. Run migrations with:

```bash
npm run db:migrate
```

Generate Prisma client:

```bash
npm run db:generate
```

## Environment Variables

See `.env.local.example` for required variables.

