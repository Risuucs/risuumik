import Link from "next/link";
import { notFound } from "next/navigation";
import { Placeholder } from "@/components/shell/Placeholder";
import { getProvider } from "@/lib/sources/registry";
import { parseComicKey } from "@/lib/sources/types";

export const metadata = { title: "Detail komik - RisuuMik" };

export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const key = parseComicKey(decodeURIComponent((await params).id));
  if (!key || !getProvider(key.sourceId)) notFound();
  return (
    <Placeholder title="Detail komik" text="Sinopsis dan daftar chapter hadir di tahap berikutnya.">
      <Link href="/komik" className="btn">Ke Daftar Komik</Link>
    </Placeholder>
  );
}
