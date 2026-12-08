import type { Metadata } from 'next';
import { PUBLIC_SITE_DESCRIPTION, PUBLIC_SITE_TITLE, STOCK_MESSAGE } from './public-positioning';

export const shareTitle = PUBLIC_SITE_TITLE;
export const shareDescription = PUBLIC_SITE_DESCRIPTION;

export function marketingMetadata(page: string, summary: string, path: string): Metadata {
  const title = page ? `${page} | ${shareTitle}` : shareTitle;
  const description = `${STOCK_MESSAGE} ${summary}`;
  return { title: {absolute: title}, description, alternates: {canonical: path}, ...socialText(title, description, path) };
}

const image = "/brand/findez-petals-512.png";
export function socialText(title: string, description: string, url: string, inheritedGraph = true) {
  return {
    openGraph: {
      title, description, url,
      ...(inheritedGraph ? {siteName: "FindEZ AI", type: "website" as const, images: [{url: image, width: 512, height: 512, alt: "FindEZ"}]} : {}),
    },
    twitter: {card: "summary" as const, title, description, images: [image]},
  };
}
