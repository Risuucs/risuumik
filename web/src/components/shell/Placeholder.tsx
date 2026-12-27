import Link from "next/link";

export function Placeholder({ title, text, children }: { title: string; text: string; children?: React.ReactNode }) {
  return (
    <section className="panel mt-6 text-center">
      <h1 className="font-head text-2xl font-extrabold">{title}</h1>
      <p className="my-3 text-mute">{text}</p>
      {children ?? <Link href="/" className="btn">Ke Home</Link>}
    </section>
  );
}
