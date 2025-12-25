#!/bin/bash

# Reset database script
# This will drop all tables and recreate them

echo "Resetting database..."

cd "$(dirname "$0")"

# Load environment variables
if [ -f .env.local ]; then
  export $(cat .env.local | grep -v '^#' | xargs)
elif [ -f .env ]; then
  export $(cat .env | grep -v '^#' | xargs)
fi

# Reset the database
npx prisma migrate reset --force

echo "Database reset complete!"

