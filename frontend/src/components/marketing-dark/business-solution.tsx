import Link from 'next/link';
import {HeaderMarkup, FooterMarkup} from './public-chrome';
import styles from './business-solution.module.css';

type StockExample = { item: string; quantity: number; location: string };
type Props = { audience: string; headline: string; intro: string; examples: StockExample[]; shopify?: boolean };

export function BusinessSolution({audience, headline, intro, examples, shopify}: Props) {
  return <><HeaderMarkup theme="light" currentPage="solutions" reserveSpace/>
    <main className={styles.page}><div className={styles.inner}>
      <nav aria-label="Breadcrumb"><Link href="/solutions">Solutions</Link> / {audience}</nav>
      <h1>{headline}</h1><p className={styles.intro}>{intro}</p>
      <section aria-labelledby="sample-heading"><h2 id="sample-heading">Example inventory</h2>
        <table><thead><tr><th>Item</th><th>Qty</th><th>Location</th></tr></thead><tbody>
          {examples.map(row=><tr key={row.item}><th scope="row">{row.item}</th><td>{row.quantity}</td><td>{row.location}</td></tr>)}
        </tbody></table>
      </section>
      {shopify && <p>Shopify integration is coming soon. Today, you can import a spreadsheet or add stock from a photo.</p>}
      <Link className={styles.cta} href="/signup">Get free Founders Access</Link>
    </div></main><FooterMarkup theme="light"/></>;
}
