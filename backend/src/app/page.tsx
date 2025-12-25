export default function Home() {
  return (
    <div style={{ padding: '2rem', fontFamily: 'system-ui, sans-serif' }}>
      <h1>Calendar App API</h1>
      <p>Backend API is running successfully!</p>
      
      <h2>Available API Endpoints:</h2>
      <ul>
        <li><code>GET /api/users</code> - Get current user</li>
        <li><code>PUT /api/users</code> - Update user</li>
        <li><code>GET /api/contexts</code> - List contexts</li>
        <li><code>POST /api/contexts</code> - Create context</li>
        <li><code>GET /api/contexts/[id]</code> - Get context</li>
        <li><code>PUT /api/contexts/[id]</code> - Update context</li>
        <li><code>DELETE /api/contexts/[id]</code> - Delete context</li>
        <li><code>GET /api/events</code> - List events</li>
        <li><code>POST /api/events</code> - Create event</li>
        <li><code>GET /api/events/[id]</code> - Get event</li>
        <li><code>PUT /api/events/[id]</code> - Update event</li>
        <li><code>DELETE /api/events/[id]</code> - Delete event</li>
        <li><code>GET /api/booking-links</code> - List booking links</li>
        <li><code>POST /api/booking-links</code> - Create booking link</li>
        <li><code>GET /api/booking-links/[slug]</code> - Get public booking link</li>
        <li><code>POST /api/booking-links/[slug]/book</code> - Book event</li>
        <li><code>GET /api/availability</code> - Get available time slots</li>
        <li><code>POST /api/ai/context</code> - Generate context suggestion</li>
        <li><code>GET /api/auth/session</code> - Get session</li>
        <li><code>POST /api/auth/token</code> - Get JWT token</li>
      </ul>

      <h2>Health Check:</h2>
      <p>✅ API Server: Running</p>
      <p>Check <code><a href="/api/health">/api/health</a></code> to verify database connection</p>
      <p>Check <code><a href="/api/auth/session">/api/auth/session</a></code> to verify authentication setup</p>
      
      <h2>Quick Links:</h2>
      <ul>
        <li><a href="/api/auth/signin/google">Sign in with Google</a></li>
        <li><a href="/token">Get Auth Token (for mobile app)</a></li>
      </ul>
    </div>
  );
}

