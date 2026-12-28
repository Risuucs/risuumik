"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { ImagePlus, RotateCcw } from "lucide-react";
import { clampCrop, cropSource, MAX_ZOOM, shownSize, START, zoomAt, type Crop } from "@/lib/crop";

const OUTPUT = 512;

/** Hasil crop sebagai JPEG 512x512, jauh di bawah batas 2 MB bucket. */
function toJpeg(image: HTMLImageElement, crop: Crop): Promise<Blob> {
  const canvas = document.createElement("canvas");
  canvas.width = canvas.height = OUTPUT;
  const context = canvas.getContext("2d")!;
  // JPEG tanpa transparansi: bagian bening diberi warna latar, bukan hitam.
  context.fillStyle = "#0B0F17";
  context.fillRect(0, 0, OUTPUT, OUTPUT);
  const { x, y, side } = cropSource({ width: image.naturalWidth, height: image.naturalHeight }, crop);
  context.drawImage(image, x, y, side, side, 0, 0, OUTPUT, OUTPUT);
  return new Promise((ok, fail) => canvas.toBlob((b) => (b ? ok(b) : fail(new Error("toBlob"))), "image/jpeg", 0.85));
}

export function AvatarCrop({ image, onCancel, onReplace, onApply, onError }: {
  image: HTMLImageElement; onCancel: () => void; onReplace: () => void;
  onApply: (blob: Blob) => void; onError: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const frame = useRef<HTMLDivElement>(null);
  const pointers = useRef(new Map<number, { x: number; y: number }>());
  const [crop, setCrop] = useState(START);
  const size = { width: image.naturalWidth, height: image.naturalHeight };
  const shown = shownSize(size, crop.zoom);

  useEffect(() => {
    if (!dialog.current?.open) dialog.current?.showModal();
  }, []);
  useEffect(() => setCrop(START), [image]);

  /** Posisi layar menjadi satuan sisi bingkai, dihitung dari pusatnya. */
  const local = useCallback((clientX: number, clientY: number) => {
    const box = frame.current!.getBoundingClientRect();
    return { x: (clientX - box.left) / box.width - 0.5, y: (clientY - box.top) / box.height - 0.5 };
  }, []);

  // Listener asli: onWheel dari React pasif sehingga halaman tetap ikut bergulir.
  useEffect(() => {
    const node = frame.current!;
    const wheel = (e: WheelEvent) => {
      e.preventDefault();
      const at = local(e.clientX, e.clientY);
      const size = { width: image.naturalWidth, height: image.naturalHeight };
      setCrop((c) => zoomAt(size, c, c.zoom * Math.exp(-e.deltaY * 0.0015), at));
    };
    node.addEventListener("wheel", wheel, { passive: false });
    return () => node.removeEventListener("wheel", wheel);
  }, [image, local]);

  function move(e: React.PointerEvent) {
    const before = pointers.current.get(e.pointerId);
    if (!before) return;
    const now = local(e.clientX, e.clientY);
    const other = [...pointers.current].find(([id]) => id !== e.pointerId)?.[1];
    pointers.current.set(e.pointerId, now);
    if (!other) {
      setCrop((c) => clampCrop(size, { ...c, x: c.x + now.x - before.x, y: c.y + now.y - before.y }));
      return;
    }
    // Cubit: zoom mengikuti jarak dua jari, geser mengikuti titik tengahnya.
    const distance = (a: typeof now) => Math.hypot(a.x - other.x, a.y - other.y);
    const ratio = distance(now) / (distance(before) || 1);
    const middle = { x: (now.x + other.x) / 2, y: (now.y + other.y) / 2 };
    const shift = { x: (now.x - before.x) / 2, y: (now.y - before.y) / 2 };
    setCrop((c) => zoomAt(size, { ...c, x: c.x + shift.x, y: c.y + shift.y }, c.zoom * ratio, middle));
  }
  const release = (e: React.PointerEvent) => pointers.current.delete(e.pointerId);

  function keys(e: React.KeyboardEvent) {
    const step = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.key];
    if (!step) return;
    e.preventDefault();
    setCrop((c) => clampCrop(size, { ...c, x: c.x + step[0] * 0.05, y: c.y + step[1] * 0.05 }));
  }

  const secondary = "inline-flex items-center justify-center gap-2 rounded-lg border border-line bg-lift px-3 py-3 font-bold";
  return (
    <dialog ref={dialog} aria-labelledby="crop-judul" onCancel={(e) => { e.preventDefault(); onCancel(); }} onClose={onCancel}
      className="max-h-[100dvh] w-[calc(100%-1.5rem)] max-w-sm overflow-y-auto rounded-2xl border border-line bg-bg p-4 text-ink backdrop:bg-black/70">
      <h2 id="crop-judul" className="font-head text-lg font-extrabold">Crop Foto</h2>
      <p className="mb-3 text-xs text-mute">Geser dan zoom. Bagian di dalam lingkaran tampil sebagai avatar.</p>

      {/* Lebar dibatasi juga oleh tinggi layar agar tombol tetap terlihat saat lanskap. */}
      <div ref={frame} tabIndex={0} role="application" aria-label="Area crop, geser dengan tombol panah"
        onPointerDown={(e) => { e.currentTarget.setPointerCapture(e.pointerId); pointers.current.set(e.pointerId, local(e.clientX, e.clientY)); }}
        onPointerMove={move} onPointerUp={release} onPointerCancel={release} onLostPointerCapture={release} onKeyDown={keys}
        className="relative mx-auto aspect-square w-full max-w-[min(100%,55dvh)] cursor-grab touch-none select-none overflow-hidden rounded-lg bg-card focus-visible:outline focus-visible:outline-2 focus-visible:outline-cyan active:cursor-grabbing">
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={image.src} alt="" draggable={false} className="pointer-events-none absolute max-w-none"
          style={{
            width: `${shown.width * 100}%`, height: `${shown.height * 100}%`,
            left: `${(0.5 + crop.x - shown.width / 2) * 100}%`, top: `${(0.5 + crop.y - shown.height / 2) * 100}%`,
          }} />
        <div aria-hidden className="pointer-events-none absolute inset-0 rounded-full border border-cyan/80"
          style={{ boxShadow: "0 0 0 100vmax rgba(11,15,23,.72)" }} />
      </div>

      <div className="mt-3 flex items-center gap-3">
        <label className="flex min-w-0 flex-1 items-center gap-2 text-sm text-mute">
          Zoom
          <input type="range" min={1} max={MAX_ZOOM} step={0.01} value={crop.zoom}
            onChange={(e) => { const zoom = Number(e.target.value); setCrop((c) => zoomAt(size, c, zoom)); }}
            className="h-8 min-w-0 flex-1 accent-blue" />
          <span className="w-9 text-right tabular-nums">{crop.zoom.toFixed(1)}x</span>
        </label>
        <button type="button" onClick={() => setCrop(START)} className="inline-flex items-center gap-1 rounded-lg border border-line px-2.5 py-1.5 text-sm">
          <RotateCcw size={14} aria-hidden />Reset
        </button>
      </div>

      <div className="mt-4 grid grid-cols-2 gap-2 text-sm">
        <button type="button" className={secondary} onClick={onCancel}>Batal</button>
        <button type="button" className={secondary} onClick={onReplace}><ImagePlus size={16} aria-hidden />Ganti Foto</button>
        <button type="button" className="btn col-span-2" onClick={() => toJpeg(image, crop).then(onApply, onError)}>Terapkan Crop</button>
      </div>
    </dialog>
  );
}
