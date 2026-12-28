// Terpisah dari `Skeletons.tsx`: file itu memakai kode server, sedangkan ini juga dipakai komponen client.
const Box = ({ className }: { className: string }) => <div className={`skeleton ${className}`} />;

/** Isi satu tab Pustaka: daftar untuk Riwayat, grid kartu untuk Bookmark dan Status Baca. */
export const LibraryBody = ({ tab }: { tab: string }) => (
  <div role="status" aria-label="Memuat pustaka">
    {tab === "riwayat" ? (
      <div className="grid gap-2 md:grid-cols-2">
        {Array.from({ length: 6 }, (_, i) => <Box key={i} className="h-[106px] rounded-2xl" />)}
      </div>
    ) : (
      <>
        {tab === "status" && <Box className="mb-3 h-7 w-72 max-w-full rounded-full" />}
        <div className="grid grid-cols-3 gap-3 sm:grid-cols-4 lg:grid-cols-5">
          {Array.from({ length: 10 }, (_, i) => <Box key={i} className="aspect-[3/4]" />)}
        </div>
      </>
    )}
  </div>
);

/** Baris tab beserta isi, sebelum alamat (tab mana) terbaca. */
export const LibrarySkeleton = () => (
  <>
    <Box className="mb-4 h-11" />
    <LibraryBody tab="bookmark" />
  </>
);
