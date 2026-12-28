export default function Loading() {
  return (
    <div className="mx-auto max-w-2xl space-y-4" role="status" aria-label="Memuat komik">
      <div className="skeleton mx-auto mt-12 aspect-[3/4] w-40 rounded-2xl" />
      <div className="skeleton mx-auto h-7 w-2/3" />
      <div className="skeleton h-16" />
      <div className="skeleton h-12" />
      {Array.from({ length: 4 }, (_, i) => <div key={i} className="skeleton h-16 rounded-2xl" />)}
    </div>
  );
}
