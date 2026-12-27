import type { MetadataRoute } from "next";
import { siteUrl } from "@/lib/site";

/** Hanya halaman tetap; katalog komik milik sumber dan terus berubah. */
export default function sitemap(): MetadataRoute.Sitemap {
  const base = siteUrl();
  return ["/", "/komik", "/komunitas", "/tentang"].map((path) => ({ url: `${base}${path}` }));
}
