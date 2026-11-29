import { APP_STORE_URL } from "@/lib/app-store";

// iOS handles the Universal Link before this web fallback when the app is installed.
export function GET() {
  return Response.redirect(APP_STORE_URL, 307);
}
