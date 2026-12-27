import { NextResponse } from "next/server";
import { safeNext } from "@/lib/auth";
import { session } from "@/lib/supabase/server";

/** Tujuan tautan konfirmasi email. */
export async function GET(req: Request) {
  const { searchParams, origin } = new URL(req.url);
  const code = searchParams.get("code");
  const { sb } = await session();
  if (code && sb && !(await sb.auth.exchangeCodeForSession(code)).error)
    return NextResponse.redirect(new URL(safeNext(searchParams.get("next")), origin));
  return NextResponse.redirect(new URL("/masuk?error=konfirmasi", origin));
}
