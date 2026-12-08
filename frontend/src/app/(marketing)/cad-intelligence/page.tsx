import {marketingMetadata} from '@/lib/marketing-social';
import {CadPublicPage} from '@/components/marketing-dark/cad-public';


export const metadata = marketingMetadata("CAD Intelligence", "Connect your Autodesk Fusion workspace to inventory to find parts and compare designs with recorded stock.", "/cad-intelligence");

export default function Page() {
  return <CadPublicPage/>;
}
