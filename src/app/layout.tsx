import type { Metadata, Viewport } from 'next'
import { Rubik } from 'next/font/google'
import Script from 'next/script'
import { BROJ_PITANJA, OBLASTI } from '@/lib/oblasti'
import './globals.css'

// Rubik za naslove, kao na librum.club i librum.rs.
// Imena promenljivih ostaju (--font-archivo/--font-grotesk) da strane ne traže prepravku.
// „block”: tekst sačeka Rubik umesto da prvo blesne sistemskim slovima pa poskoči.
const display = Rubik({
  subsets: ['latin', 'latin-ext'],
  weight: ['600', '800'],
  variable: '--font-archivo',
  display: 'block',
})

// Slalom (tekst na librum.club) je licenciran, a ovaj repo je javan, pa tekst ide Rubikom.
const sans = Rubik({
  subsets: ['latin', 'latin-ext'],
  weight: ['400', '500', '700'],
  variable: '--font-grotesk',
  display: 'block',
})

const SITE_URL = 'https://kviz.librum.club'
const SITE_NAME = 'Librum igre'
const DEFAULT_TITLE = 'Kviz, igre i mozgalice na srpskom | Librum igre'
const DEFAULT_DESC = `Besplatan kviz sa preko ${BROJ_PITANJA} pitanja i preko 30 igara na srpskom: mozgalice, igre reči i društvene igre. Solo ili sa društvom, na telefonu.`

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: DEFAULT_TITLE,
    template: '%s | Librum igre',
  },
  description: DEFAULT_DESC,
  applicationName: SITE_NAME,
  authors: [{ name: 'Librum', url: 'https://www.librum.club' }],
  publisher: 'Librum',
  alternates: { canonical: '/' },
  verification: {
    google: '50PGHmNccA_FvcvkxDlb57G1FrqBAlbZtnHSV7CnUc4',
  },
  // Bez naslova i opisa: Next ih uzima iz strane, pa podstrane ne dele tekst početne.
  openGraph: {
    siteName: SITE_NAME,
    images: [{ url: '/og-share.jpg?v=7', width: 1200, height: 628, alt: 'Librum igre', type: 'image/jpeg' }],
    locale: 'sr_RS',
    type: 'website',
  },
  twitter: {
    card: 'summary_large_image',
    images: ['/og-share.jpg?v=7'],
  },
  robots: {
    index: true,
    follow: true,
    googleBot: {
      index: true,
      follow: true,
      'max-image-preview': 'large',
      'max-snippet': -1,
      'max-video-preview': -1,
    },
  },
  // Pravilo: sajt se nikad ne prevodi u pregledaču.
  other: { google: 'notranslate' },
  appleWebApp: {
    capable: true,
    title: 'Librum igre',
    statusBarStyle: 'default',
  },
}

export const viewport: Viewport = {
  themeColor: '#FFFFFF',
}

const APP_STORE = 'https://apps.apple.com/rs/app/librum-kviz/id6830091653'
const GOOGLE_PLAY = 'https://play.google.com/store/apps/details?id=club.librum.kviz'

// GEO/AEO: pretraživači i AI odgovori dobijaju aplikaciju kao entitet sa prodavnicama.
const appSchema = {
  '@context': 'https://schema.org',
  '@type': 'MobileApplication',
  name: SITE_NAME,
  url: SITE_URL,
  description: DEFAULT_DESC,
  inLanguage: 'sr-Latn',
  operatingSystem: 'iOS, Android',
  applicationCategory: 'GameApplication',
  genre: ['Party', 'Trivia', 'Word', 'Puzzle', 'Board'],
  featureList: [`Preko ${BROJ_PITANJA} pitanja na srpskom`, 'Preko 30 igara', '400 nivoa mozgalica', ...OBLASTI.map(o => `Kviz: ${o.ime}`)],
  offers: { '@type': 'Offer', price: '0', priceCurrency: 'RSD' },
  installUrl: [APP_STORE, GOOGLE_PLAY],
  sameAs: [APP_STORE, GOOGLE_PLAY],
  publisher: { '@type': 'Organization', name: 'Librum', url: 'https://www.librum.club' },
}

const websiteSchema = {
  '@context': 'https://schema.org',
  '@type': 'WebSite',
  name: SITE_NAME,
  url: SITE_URL,
  description: DEFAULT_DESC,
  inLanguage: 'sr-Latn',
  publisher: {
    '@type': 'Organization',
    name: 'Librum',
    url: 'https://www.librum.club',
  },
}

const organizationSchema = {
  '@context': 'https://schema.org',
  '@type': 'Organization',
  name: 'Librum',
  url: 'https://www.librum.club',
  logo: `${SITE_URL}/apple-icon.png`,
  email: 'info@librum.club',
  sameAs: ['https://www.librum.club', 'https://librum.rs', 'https://librum.house', APP_STORE, GOOGLE_PLAY],
}

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="sr-Latn" translate="no" className={`${display.variable} ${sans.variable} h-full`}>
      <body className="min-h-full antialiased font-sans">
        {children}
        <script id="ld-website" type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(websiteSchema) }} />
        <script id="ld-app" type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(appSchema) }} />
        <script id="ld-organization" type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(organizationSchema) }} />
        <Script
          src="https://www.googletagmanager.com/gtag/js?id=G-LS594VEPZ3"
          strategy="afterInteractive"
        />
        <Script id="google-analytics" strategy="afterInteractive">
          {`
            window.dataLayer = window.dataLayer || [];
            function gtag(){dataLayer.push(arguments);}
            gtag('js', new Date());
            gtag('config', 'G-LS594VEPZ3');
          `}
        </Script>
      </body>
    </html>
  )
}
