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

export const RatingsSkeleton = () => (
  <Screen label="Memuat ulasan" className="space-y-4">
    <div className="grid gap-4 lg:grid-cols-12">
      <Box className="h-80 rounded-2xl lg:col-span-5" />
      <Box className="h-80 rounded-2xl lg:col-span-7" />
    </div>
    <Box className="h-10 rounded-full" />
  </Screen>
);

export const CommunitySkeleton = () => (
  <div>
    <Box className="mb-3 h-8 w-40" />
    <Box className="mb-4 h-11" />
    <RatingsSkeleton />
  </div>
);

export {
  AnnouncementsSkeleton,
  ChatSkeleton,
  LeaderboardSkeleton,
} from "./community/CommunitySkeletons";

export const ProfileSkeleton = () => (
  <Screen label="Memuat profil" className="mx-auto max-w-xl space-y-4">
    <Box className="h-8 w-28" />
    <Box className="h-52 rounded-2xl" />
    <Box className="h-16 rounded-2xl" />
    <div className="grid grid-cols-3 gap-2">
      {Array.from({ length: 3 }, (_, i) => <Box key={i} className="h-16 rounded-2xl" />)}
    </div>
    <Box className="h-40 rounded-2xl" />
  </Screen>
);
