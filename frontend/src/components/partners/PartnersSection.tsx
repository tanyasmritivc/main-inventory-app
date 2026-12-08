import Link from 'next/link';
import styles from './home-proof.module.css';

export function PartnersSection() {
  return <section className={styles.band} aria-labelledby="partners-heading">
    <div className={styles.inner}>
      <h2 id="partners-heading">Who runs on FindEZ</h2>
      <div className={styles.stories}>
        <article><h3>Superpowered Jalapeños</h3><p>The FTC team imported 300 fasteners from Excel. At the bench, anyone can ask which bin holds the M4 screws or what’s running low.</p><Link href="/partners#spj">Read the team’s story →</Link></article>
        <article><h3>ARES by Atlas CNB</h3><p>Atlas CNB built FindEZ AI into its ARES platform so teammates can look up parts, quantities and tools in the same place they work.</p><Link href="/partners#ares">See how ARES uses FindEZ →</Link></article>
      </div>
    </div>
  </section>;
}
