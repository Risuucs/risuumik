import type { MetadataRoute } from "next";
import { siteUrl } from "@/lib/site";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: { userAgent: "*", allow: ["/", "/api/img"], disallow: ["/api/", "/auth/", "/admin"] },
    sitemap: `${siteUrl()}/sitemap.xml`,
  };
}
