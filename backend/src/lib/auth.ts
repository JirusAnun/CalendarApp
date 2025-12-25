import { NextAuthOptions } from 'next-auth';
import GoogleProvider from 'next-auth/providers/google';
import { prisma } from './db';

export const authOptions: NextAuthOptions = {
  // Using JWT strategy for mobile app compatibility
  providers: [
    GoogleProvider({
      clientId: process.env.GOOGLE_CLIENT_ID!,
      clientSecret: process.env.GOOGLE_CLIENT_SECRET!,
    }),
  ],
  session: {
    strategy: 'jwt',
    maxAge: 30 * 24 * 60 * 60, // 30 days
  },
  callbacks: {
    async redirect({ url, baseUrl }) {
      // Check if there's a callbackUrl parameter (from mobile app)
      try {
        const urlObj = new URL(url);
        const callbackUrl = urlObj.searchParams.get('callbackUrl');
        if (callbackUrl) {
          // Extract redirect parameter from callbackUrl
          const callbackUrlObj = new URL(callbackUrl);
          const redirectParam = callbackUrlObj.searchParams.get('redirect');
          if (redirectParam) {
            // Redirect to our callback endpoint with the redirect parameter
            return `${baseUrl}/api/auth/callback?redirect=${encodeURIComponent(redirectParam)}`;
          }
          return callbackUrl;
        }
      } catch (e) {
        // URL parsing failed, continue with default
      }
      
      // Allow redirect to callback endpoint for mobile app
      if (url.startsWith('/api/auth/callback')) {
        return url;
      }
      // Default redirect behavior
      if (url.startsWith(baseUrl)) return url;
      if (url.startsWith('/')) return new URL(url, baseUrl).toString();
      return baseUrl;
    },
    async signIn({ user, account, profile }) {
      // Create or find user in database
      if (user.email) {
        const dbUser = await prisma.user.upsert({
          where: { email: user.email },
          update: {
            name: user.name || undefined,
            image: user.image || undefined,
          },
          create: {
            email: user.email,
            name: user.name || null,
            image: user.image || null,
            timezone: 'UTC', // Will be updated from client
          },
        });
        // Store database user ID in the user object
        user.id = dbUser.id;
      }
      return true;
    },
    async jwt({ token, user, account }) {
      // Initial sign in
      if (user) {
        token.id = user.id;
        token.email = user.email;
      }
      // If user ID is not in token, fetch from database
      if (!token.id && token.email) {
        const dbUser = await prisma.user.findUnique({
          where: { email: token.email as string },
        });
        if (dbUser) {
          token.id = dbUser.id;
        }
      }
      return token;
    },
    async session({ session, token }) {
      if (session.user) {
        session.user.id = token.id as string;
        session.user.email = token.email as string;
      }
      return session;
    },
  },
  // Using default NextAuth pages (no custom pages needed)
  // pages: {
  //   signIn: '/auth/signin',
  //   error: '/auth/error',
  // },
};

