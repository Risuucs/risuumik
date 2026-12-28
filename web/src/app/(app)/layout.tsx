import { Dock } from "@/components/shell/Dock";
import { BottomNav } from "@/components/shell/Nav";
import { TopHeader } from "@/components/shell/TopHeader";

export default function AppLayout({ children }: { children: React.ReactNode }) {
  return (
    <>
      <TopHeader />
      <main className="mx-auto max-w-5xl px-4 pb-28 pt-3">{children}</main>
      <BottomNav />
      <Dock />
    </>
  );
}
