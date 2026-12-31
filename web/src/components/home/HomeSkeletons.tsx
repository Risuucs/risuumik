export function SpotlightSkeleton() {
  return (
    <section aria-label="Memuat sorotan" role="status" className="mb-8">
      <div className="mb-3 flex items-center justify-between">
        <div className="skeleton h-6 w-28" />
        <div className="hidden gap-2 sm:flex">
          <div className="skeleton h-9 w-9 rounded-full" />
          <div className="skeleton h-9 w-9 rounded-full" />
        </div>
      </div>
      <div className="relative flex h-[280px] items-center justify-center overflow-hidden sm:h-[340px]">
        <div className="skeleton hidden h-[200px] w-[144px] -translate-x-4 rounded-2xl opacity-45 md:block sm:h-[236px] sm:w-[172px]" />
        <div className="skeleton h-[214px] w-[152px] translate-x-2 rounded-2xl opacity-70 sm:h-[268px] sm:w-[192px]" />
        <div className="skeleton z-10 h-[256px] w-[184px] shrink-0 rounded-2xl border border-line sm:h-[320px] sm:w-[232px]" />
        <div className="skeleton h-[214px] w-[152px] -translate-x-2 rounded-2xl opacity-70 sm:h-[268px] sm:w-[192px]" />
        <div className="skeleton hidden h-[200px] w-[144px] translate-x-4 rounded-2xl opacity-45 md:block sm:h-[236px] sm:w-[172px]" />
      </div>
      <div className="mt-3 flex justify-center gap-1.5">
        {Array.from({ length: 5 }, (_, i) => (
          <div key={i} className={`skeleton h-1.5 rounded-full ${i === 2 ? "w-5" : "w-1.5"}`} />
        ))}
      </div>
    </section>
  );
}

export function RankingStripSkeleton() {
  return (
    <section aria-label="Memuat peringkat" role="status" className="mb-8">
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
        <div className="skeleton h-6 w-28" />
        <div className="hidden gap-2 sm:flex">
          <div className="skeleton h-8 w-8 rounded-full" />
          <div className="skeleton h-8 w-8 rounded-full" />
        </div>
      </div>
      <div className="mb-4 flex gap-2 overflow-x-auto pb-1">
        <div className="skeleton h-9 w-28 shrink-0 rounded-full" />
        <div className="skeleton h-9 w-28 shrink-0 rounded-full" />
        <div className="skeleton h-9 w-32 shrink-0 rounded-full" />
        <div className="skeleton h-9 w-28 shrink-0 rounded-full" />
      </div>
      <div className="flex gap-3 overflow-hidden">
        {Array.from({ length: 6 }, (_, i) => (
          <div key={i} className="w-[138px] shrink-0 sm:w-[152px]">
            <div className="skeleton aspect-[3/4] rounded-2xl" />
            <div className="mt-2 space-y-1.5">
              <div className="skeleton h-3.5 w-full" />
              <div className="skeleton h-3.5 w-2/3" />
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}
