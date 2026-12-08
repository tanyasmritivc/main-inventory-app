import {BusinessSolution} from '@/components/marketing-dark/business-solution';
import {marketingMetadata} from '@/lib/marketing-social';

export const metadata = marketingMetadata("Product brands & online stores", "Track finished products alongside the bottles, cartons and labels you have at each location.", '/solutions/product-brands');
const examples = [
  {
    "item": "Cedar eau de parfum, 30 ml",
    "quantity": 24,
    "location": "Stockroom · Shelf B1"
  },
  {
    "item": "Empty amber bottles, 30 ml",
    "quantity": 48,
    "location": "Studio · Packing shelf"
  },
  {
    "item": "Single-bottle cartons",
    "quantity": 60,
    "location": "Fulfillment · Bin C2"
  }
];

export default function Page() {
  return <BusinessSolution audience="Product brands & online stores" headline="Track the product and what goes into its packaging."
    intro="Record finished goods, raw materials and packaging separately across your studio, stockroom and fulfillment location. Ask how many bottles are ready to sell or where the spare cartons are kept."
    examples={examples} shopify/>;
}
