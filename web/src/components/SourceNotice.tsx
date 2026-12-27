/** Sebagian sumber gagal; hasil dari sumber lain tetap tampil. */
export function SourceNotice({ failed }: { failed: string[] }) {
  if (!failed.length) return null;
  return (
    <p role="status" className="mb-3 rounded-lg border border-line bg-card px-3 py-2 text-xs text-mute">
      {failed.join(", ")} sedang tidak merespons. Menampilkan hasil dari sumber lain.
    </p>
  );
}
