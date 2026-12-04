import type { Metadata } from 'next';
import { HeaderMarkup, FooterMarkup } from '@/components/marketing-dark/public-chrome';
import { PartnerDirectory } from '@/components/partners/PartnerDirectory';

export const metadata: Metadata = {
  title: { absolute: 'Partners | FindEZ AI' },
  description: 'Meet the robotics teams and platforms that run on FindEZ AI.',
  alternates: { canonical: '/partners' },
};

export default function PartnersPage() {
  return <>
    <HeaderMarkup currentPage="partners" reserveSpace />
    <PartnerDirectory />
    <FooterMarkup />
  </>;
}
