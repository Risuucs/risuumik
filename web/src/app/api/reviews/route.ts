import { revalidatePath } from "next/cache";
import { admin, allowed } from "@/lib/server";

const fail = (error: string, status: number) => Response.json({ error }, { status });

export async function POST(req: Request) {
  if (!req.headers.get("content-type")?.startsWith("application/json")) return fail("Format salah.", 415);
  const body = await req.json().catch(() => null);
  const name = typeof body?.name === "string" ? body.name.trim() : "";
  const comment = typeof body?.comment === "string" ? body.comment.trim() : "";
  const rating: unknown = body?.rating;

  if (name.length < 1 || name.length > 40) return fail("Isi nama, maksimal 40 karakter.", 400);
  if (typeof rating !== "number" || !Number.isInteger(rating) || rating < 1 || rating > 5)
    return fail("Pilih 1 sampai 5 bintang.", 400);
  if (comment.length > 1000) return fail("Komentar maksimal 1000 karakter.", 400);
  if (!(await allowed(req, "review", 3, 3600))) return fail("Terlalu sering. Coba lagi satu jam lagi.", 429);

  const { error } = await admin().from("app_reviews")
    .insert({ reviewer_name: name, rating, comment: comment || null });
  if (error) return fail("Ulasan gagal disimpan. Coba lagi.", 500);
  revalidatePath("/tentang");
  return Response.json({ ok: true }, { status: 201 });
}
