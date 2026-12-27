import Link from "next/link";
import { Placeholder } from "@/components/shell/Placeholder";

export const metadata = { title: "Komunitas - RisuuMik" };

export default function Page() {
  return (
    <Placeholder title="Komunitas" text="Obrolan pembaca hadir di tahap berikutnya.">
      <Link href="/tentang#stats" className="btn">Statistik dan ulasan</Link>
    </Placeholder>
  );
}
