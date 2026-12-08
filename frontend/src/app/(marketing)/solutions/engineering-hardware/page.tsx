import {BusinessSolution} from '@/components/marketing-dark/business-solution';
import {marketingMetadata} from '@/lib/marketing-social';

export const metadata = marketingMetadata("Engineering & hardware teams", "Find components and shared tools across prototypes, workbenches and storage cabinets.", '/solutions/engineering-hardware');
const examples = [
  {
    "item": "USB-C breakout boards",
    "quantity": 6,
    "location": "Hardware lab · Bin E4"
  },
  {
    "item": "Jumper wire sets",
    "quantity": 10,
    "location": "Assembly bench · Drawer 2"
  },
  {
    "item": "Digital calipers",
    "quantity": 2,
    "location": "Tool cabinet · Shelf 1"
  }
];

export default function Page() {
  return <BusinessSolution audience="Engineering & hardware teams" headline="See what’s already in the lab."
    intro="Import your component list or photograph the parts cabinet. When someone needs a board for a prototype, they can ask which bin it’s in and how many are recorded."
    examples={examples}/>;
}
