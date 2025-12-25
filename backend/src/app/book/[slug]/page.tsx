import { Metadata } from 'next';
import BookingPageClient from './booking-page-client';

export async function generateMetadata({ params }: { params: { slug: string } }): Promise<Metadata> {
  return {
    title: 'Book a Time',
    description: 'Book a time slot',
  };
}

export default function BookingPage({ params }: { params: { slug: string } }) {
  return <BookingPageClient slug={params.slug} />;
}

