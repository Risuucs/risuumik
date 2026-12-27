import type { Metadata } from "next";
import { Baloo_2, Nunito_Sans } from "next/font/google";
import "./globals.css";

const head = Baloo_2({ subsets: ["latin"], variable: "--head" });
const body = Nunito_Sans({ subsets: ["latin"], variable: "--body" });

export const metadata: Metadata = {
  title: "RisuuMik: baca manga, manhwa, dan komik",
  description: "Baca komik langsung dari browser, tanpa iklan.",
};

export default function Layout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={`${head.variable} ${body.variable}`}>
      <body className="bg-bg font-body text-ink">{children}</body>
    </html>
  );
}
