/** Header keamanan untuk semua halaman. HSTS sudah dipasang Vercel. */
const common = [
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  { key: "Permissions-Policy", value: "camera=(), microphone=(), geolocation=(), payment=(), usb=()" },
];

/** @type {import("next").NextConfig} */
const config = {
  poweredByHeader: false,
  async headers() {
    return [
      { source: "/:path*", headers: common },
      // /api/img memasang CSP sendiri yang lebih ketat, jadi dikecualikan.
      {
        source: "/((?!api/img).*)",
        headers: [{ key: "Content-Security-Policy", value: "frame-ancestors 'none'; base-uri 'self'; object-src 'none'" }],
      },
    ];
  },
};

export default config;
