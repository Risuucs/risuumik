import { GridSkeleton } from "./ComicGrid";
import { ListSkeleton } from "./ComicList";

/** Kerangka halaman untuk `loading.tsx` dan `Suspense`. Kotaknya memakai kelas `.skeleton` (shimmer). */
export const Box = ({ className }: { className: string }) => <div className={`skeleton ${className}`} />;

const Screen = ({ label, className = "", children }: { label: string; className?: string; children: React.ReactNode }) => (
  <div role="status" aria-label={label} className={className}>{children}</div>
);

export const ControlsSkeleton = () => (
  <div className="mb-4 space-y-3" aria-hidden>
    <Box className="h-10 w-56" />
    <Box className="h-12" />
  </div>
);

export const HomeSkeleton = () => (
  <Screen label="Memuat halaman">
    <Box className="mb-3 h-9 w-full max-w-md" />
    <Box className="mb-3 ml-auto h-5 w-24" />
    <GridSkeleton />
  </Screen>
);

export const ExploreSkeleton = () => (
  <Screen label="Memuat daftar komik">
    <Box className="mb-3 h-9 w-48" />
    <ControlsSkeleton />
    <ListSkeleton />
  </Screen>
);

export const LibrarySkeleton = () => (
  <Screen label="Memuat pustaka">
    <Box className="mb-3 h-8 w-32" />
    <Box className="mb-4 h-11" />
    <div className="grid grid-cols-3 gap-3 sm:grid-cols-4 lg:grid-cols-5">
      {Array.from({ length: 6 }, (_, i) => <Box key={i} className="aspect-[3/4]" />)}
    </div>
  </Screen>
);

export const RatingsSkeleton = () => (
  <Screen label="Memuat ulasan" className="space-y-4">
    <div className="grid gap-3 sm:grid-cols-3">
      {[0, 1, 2].map((i) => <Box key={i} className="h-28 rounded-xl" />)}
    </div>
    <Box className="h-40 max-w-xl rounded-xl" />
  </Screen>
);

export const CommunitySkeleton = () => (
  <div>
    <Box className="mb-3 h-8 w-40" />
    <Box className="mb-4 h-11" />
    <RatingsSkeleton />
  </div>
);

export const ProfileSkeleton = () => (
  <Screen label="Memuat profil" className="mx-auto max-w-xl space-y-4">
    <Box className="h-8 w-28" />
    <Box className="h-28 rounded-xl" />
    <div className="grid grid-cols-3 gap-2">
      {Array.from({ length: 6 }, (_, i) => <Box key={i} className="h-16 rounded-xl" />)}
    </div>
    <Box className="h-40 rounded-xl" />
  </Screen>
);
