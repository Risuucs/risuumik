export default function Loading() {
  return (
    <div role="status" aria-label="Memuat" className="panel mx-auto mt-4 max-w-sm space-y-3">
      <div className="skeleton h-4 w-24" />
      <div className="skeleton h-8 w-52" />
      <div className="skeleton h-16" />
      <div className="skeleton h-12" />
    </div>
  );
}
