export function getServerUrl() {
  return process.env.NEXTAUTH_URL || process.env.API_BASE_URL || 'http://localhost:3000';
}

