import type { Metadata, Viewport } from "next";
import { Baloo_2, Nunito_Sans } from "next/font/google";
import { NavProgress } from "@/components/shell/NavProgress";
import { siteUrl } from "@/lib/site";
import "./globals.css";

const head = Baloo_2({ subsets: ["latin"], variable: "--head" });
const body = Nunito_Sans({ subsets: ["latin"], variable: "--body" });

const title = "RisuuMik: baca manga, manhwa, dan komik";
const description = "Baca komik langsung dari browser, tanpa iklan.";
const image = { url: "/images/risuumik-logo.jpg", width: 640, height: 640, alt: "Logo RisuuMik" };

// openGraph tanpa title: tiap halaman memakai judulnya sendiri.
export const metadata: Metadata = {
  metadataBase: new URL(siteUrl()),
  title,
  description,
  applicationName: "RisuuMik",
  openGraph: { type: "website", siteName: "RisuuMik", locale: "id_ID", images: [image] },
  twitter: { card: "summary", images: [image.url] },
  appleWebApp: { capable: true, title: "RisuuMik", statusBarStyle: "black" },
};

export const viewport: Viewport = { themeColor: "#0B0F17", colorScheme: "dark" };

export default function Layout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={`${head.variable} ${body.variable}`}>
      <body className="bg-bg font-body text-ink"><NavProgress />{children}</body>
    </html>
  );
}
