import { LibrarySkeleton } from "@/components/library/Skeleton";

export default function Loading() {
  return (
    <>
      <div className="skeleton mb-3 h-8 w-32" />
      <LibrarySkeleton />
    </>
  );
}
