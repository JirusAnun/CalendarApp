'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';

export default function TokenPage() {
  const [token, setToken] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const router = useRouter();

  useEffect(() => {
    fetchToken();
  }, []);

  const fetchToken = async () => {
    try {
      const response = await fetch('/api/auth/token', {
        method: 'POST',
        credentials: 'include',
      });

      if (response.ok) {
        const data = await response.json();
        setToken(data.token);
        setError(null);
      } else {
        const errorData = await response.json();
        setError(errorData.error || 'Not signed in. Please sign in first.');
      }
    } catch (err) {
      setError('Failed to get token. Please sign in first.');
    } finally {
      setLoading(false);
    }
  };

  const copyToken = () => {
    if (token) {
      navigator.clipboard.writeText(token);
      alert('Token copied to clipboard!');
    }
  };

  if (loading) {
    return (
      <div style={{ 
        display: 'flex', 
        justifyContent: 'center', 
        alignItems: 'center', 
        height: '100vh',
        fontFamily: 'system-ui, sans-serif'
      }}>
        <div style={{ textAlign: 'center' }}>
          <p>Loading...</p>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div style={{ 
        display: 'flex', 
        justifyContent: 'center', 
        alignItems: 'center', 
        height: '100vh',
        fontFamily: 'system-ui, sans-serif',
        padding: '2rem'
      }}>
        <div style={{ textAlign: 'center', maxWidth: '500px' }}>
          <h1 style={{ color: '#dc2626' }}>Not Signed In</h1>
          <p style={{ marginBottom: '2rem' }}>{error}</p>
          <button
            onClick={() => router.push('/api/auth/signin/google')}
            style={{
              padding: '12px 24px',
              backgroundColor: '#4285f4',
              color: 'white',
              border: 'none',
              borderRadius: '8px',
              cursor: 'pointer',
              fontSize: '16px',
            }}
          >
            Sign in with Google
          </button>
        </div>
      </div>
    );
  }

  return (
    <div style={{ 
      display: 'flex', 
      justifyContent: 'center', 
      alignItems: 'center', 
      minHeight: '100vh',
      fontFamily: 'system-ui, sans-serif',
      padding: '2rem',
      backgroundColor: '#f5f5f5'
    }}>
      <div style={{ 
        backgroundColor: 'white', 
        padding: '2rem', 
        borderRadius: '12px',
        boxShadow: '0 4px 6px rgba(0,0,0,0.1)',
        maxWidth: '600px',
        width: '100%'
      }}>
        <h1 style={{ marginBottom: '1rem' }}>Your Auth Token</h1>
        <p style={{ color: '#666', marginBottom: '1.5rem' }}>
          Copy this token and paste it in the mobile app to sign in.
        </p>
        
        <div style={{
          backgroundColor: '#f9f9f9',
          padding: '1rem',
          borderRadius: '8px',
          marginBottom: '1.5rem',
          border: '1px solid #e0e0e0'
        }}>
          <code style={{
            wordBreak: 'break-all',
            fontSize: '12px',
            color: '#333',
            display: 'block',
            whiteSpace: 'pre-wrap'
          }}>
            {token}
          </code>
        </div>

        <button
          onClick={copyToken}
          style={{
            width: '100%',
            padding: '12px 24px',
            backgroundColor: '#4285f4',
            color: 'white',
            border: 'none',
            borderRadius: '8px',
            cursor: 'pointer',
            fontSize: '16px',
            fontWeight: 'bold',
            marginBottom: '1rem'
          }}
        >
          Copy Token
        </button>

        <div style={{ 
          marginTop: '1.5rem', 
          padding: '1rem', 
          backgroundColor: '#e3f2fd', 
          borderRadius: '8px',
          fontSize: '14px'
        }}>
          <strong>Next Steps:</strong>
          <ol style={{ marginTop: '0.5rem', paddingLeft: '1.5rem' }}>
            <li>Click "Copy Token" above</li>
            <li>Open the mobile app</li>
            <li>Click "Enter Token Manually"</li>
            <li>Paste the token and sign in</li>
          </ol>
        </div>
      </div>
    </div>
  );
}

