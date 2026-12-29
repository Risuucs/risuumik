"use client";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { FollowButton } from "./FollowButton";
import { loginHref } from "@/lib/auth";

/** Tombol di kartu profil; angka sosial disegarkan setelah berubah. */
export function ProfileFollow(props: {
  viewerId: string | null; userId: string; name: string; iFollow: boolean; followsMe: boolean; path: string;
}) {
  const router = useRouter();
  if (!props.viewerId) {
    return <Link href={loginHref(props.path)} className="shrink-0 text-sm font-bold text-cyan">Masuk untuk mengikuti</Link>;
  }
  if (props.viewerId === props.userId) {
    return <Link href="/profil" className="shrink-0 text-sm font-bold text-cyan">Edit profil</Link>;
  }
  return <FollowButton {...props} onChange={() => router.refresh()} />;
}
