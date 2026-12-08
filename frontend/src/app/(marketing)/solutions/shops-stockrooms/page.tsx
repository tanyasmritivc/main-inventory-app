import {BusinessSolution} from '@/components/marketing-dark/business-solution';
import {marketingMetadata} from '@/lib/marketing-social';

export const metadata = marketingMetadata("Shops & stockrooms", "Check which items are on the floor, what’s in the back room and how many are left before you reorder.", '/solutions/shops-stockrooms');
const examples = [
  {
    "item": "Natural canvas totes",
    "quantity": 18,
    "location": "Back room · Bin B2"
  },
  {
    "item": "Linen napkin sets",
    "quantity": 15,
    "location": "Sales floor · Display 1"
  },
  {
    "item": "Ceramic mugs",
    "quantity": 40,
    "location": "Back room · Shelf A1"
  }
];

export default function Page() {
  return <BusinessSolution audience="Shops & stockrooms" headline="Know what’s on the shelf and what’s in back."
    intro="When a customer asks for the last tote, check the back room before you leave the counter. Give each shelf or bin a Space, then ask FindEZ AI for the recorded quantity and location."
    examples={examples}/>;
}
