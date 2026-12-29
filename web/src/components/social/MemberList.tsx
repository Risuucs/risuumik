"use client";
import Link from "next/link";
import { FollowButton } from "./FollowButton";
import { TitleBadge } from "@/components/TitleBadge";
import { UserAvatar } from "@/components/UserAvatar";
import { handleTag } from "@/lib/identity";
import { type Member, profileHref } from "@/lib/social";

export function MemberList({ members, viewerId, onChange }: {
  members: Member[]; viewerId: string | null | undefined; onChange?: () => void;
}) {
  return (
    <ul className="space-y-2">
      {members.map((m) => (
        <li key={m.id} className="flex items-center gap-3 rounded-2xl border border-line bg-card p-3">
          <Link href={profileHref(m.tag_code) ?? "#"} className="flex min-w-0 flex-1 items-center gap-3">
            <UserAvatar name={m.username} url={m.avatar_url} size={40} />
            <span className="min-w-0 flex-1">
              <b className="block break-words leading-snug">{m.username}</b>
              <span className="my-0.5 block"><TitleBadge size="sm" level={m.level} developer={m.is_developer} /></span>
              <span className="block break-all text-xs text-mute">{handleTag(m.handle, m.tag_code)}</span>
            </span>
          </Link>
          <FollowButton viewerId={viewerId} userId={m.id} name={m.username} iFollow={m.i_follow} followsMe={m.follows_me} onChange={onChange} />
        </li>
      ))}
    </ul>
  );
}
