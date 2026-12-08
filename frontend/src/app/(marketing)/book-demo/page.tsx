import {marketingMetadata} from '@/lib/marketing-social';
import { HeaderMarkup, FooterMarkup } from '@/components/marketing-dark/public-chrome';
import { DemoExperience } from '@/components/demo-booking';
import styles from './demo.module.css';

export const metadata = marketingMetadata("Book a demo", "Book a walkthrough of photo capture, stock locations and inventory questions for your business.", "/book-demo");
export const dynamic = 'force-dynamic';

export default function BookDemo() {
  return <>
    <HeaderMarkup theme="light" reserveSpace currentPage="book-demo" />
    <main className={styles.page} id="main">
      <DemoExperience />
    </main>
    <FooterMarkup theme="light" />
  </>;
}
