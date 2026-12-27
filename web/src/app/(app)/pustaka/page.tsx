import { Suspense } from "react";
import { Library } from "@/components/library/Library";
import { LibrarySkeleton } from "@/components/library/Skeleton";
import { providers } from "@/lib/sources/registry";

export const metadata = { title: "Pustaka - RisuuMik" };
// Daftar sumber bergantung pada env saat berjalan.
export const dynamic = "force-dynamic";

/** Isinya diambil di peramban (dengan sesi pengguna, RLS berlaku) agar pindah tab instan. */
export default function Page() {
  return (
    <>
      <h1 className="mb-3 font-head text-2xl font-extrabold">Pustaka</h1>
      <Suspense fallback={<LibrarySkeleton />}>
        <Library sources={providers.map((p) => p.id)} />
      </Suspense>
    </>
  );
}
