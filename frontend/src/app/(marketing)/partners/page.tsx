import {marketingMetadata} from '@/lib/marketing-social';
import { HeaderMarkup, FooterMarkup } from '@/components/marketing-dark/public-chrome';
import { PartnerDirectory } from '@/components/partners/PartnerDirectory';

export const metadata = marketingMetadata("Partners", "See how teams and platforms use FindEZ AI and how your company can become a partner.", "/partners");

export default function PartnersPage() {
  return <>
    <HeaderMarkup theme="light" currentPage="partners" reserveSpace />
    <PartnerDirectory />
    <FooterMarkup theme="light" />
  </>;
}
