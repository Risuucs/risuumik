/** Pure client-safe skeleton components for `/komunitas` (no `server-only` imports). */

const Box = ({ className }: { className: string }) => <div className={`skeleton ${className}`} />;

const Screen = ({ label, className = "", children }: { label: string; className?: string; children: React.ReactNode }) => (
  <div role="status" aria-label={label} className={className}>{children}</div>
);

export const LeaderboardSkeleton = () => (
  <Screen label="Memuat leaderboard" className="mx-auto max-w-2xl space-y-5">
    <div className="space-y-1.5">
      <Box className="h-6 w-52" />
      <Box className="h-3.5 w-72 max-w-full" />
    </div>
    <div className="grid grid-cols-3 items-end gap-2 sm:gap-3">
      <Box className="h-44 rounded-2xl" />
      <Box className="h-52 rounded-2xl" />
      <Box className="h-40 rounded-2xl" />
    </div>
    <div className="space-y-2">
      {Array.from({ length: 5 }, (_, i) => <Box key={i} className="h-16 rounded-2xl" />)}
    </div>
  </Screen>
);

export const AnnouncementsSkeleton = () => (
  <Screen label="Memuat pengumuman" className="space-y-4">
    <div className="space-y-1.5">
      <Box className="h-6 w-40" />
      <Box className="h-3.5 w-64 max-w-full" />
    </div>
    {Array.from({ length: 3 }, (_, i) => (
      <div key={i} className="space-y-3 rounded-2xl border border-line bg-card p-4">
        <div className="flex items-center gap-2">
          <Box className="h-4 w-16 rounded-full" />
          <Box className="h-3 w-28" />
        </div>
        <Box className="h-5 w-3/5" />
        <Box className="h-16 w-full" />
        <div className="flex gap-1.5">
          {Array.from({ length: 4 }, (_, j) => <Box key={j} className="h-7 w-12 rounded-full" />)}
        </div>
      </div>
    ))}
  </Screen>
);

export const ChatSkeleton = () => (
  <Screen label="Memuat obrolan" className="space-y-2">
    {Array.from({ length: 5 }, (_, i) => (
      <div key={i} className="flex gap-2.5 rounded-xl bg-lift p-3">
        <Box className="h-9 w-9 shrink-0 rounded-full" />
        <div className="min-w-0 flex-1 space-y-2">
          <Box className="h-3.5 w-36" />
          <Box className="h-4 w-4/5" />
        </div>
      </div>
    ))}
  </Screen>
);
