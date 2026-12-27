import Link from "next/link";
import { Placeholder } from "@/components/shell/Placeholder";

export const metadata = { title: "Profil - RisuuMik" };

export default function Page() {
  return (
    <Placeholder title="Profil" text="Masuk dan profil hadir di tahap berikutnya.">
      <Link href="/tentang" className="btn">Aplikasi Android dan ulasan</Link>
    </Placeholder>
  );
}
