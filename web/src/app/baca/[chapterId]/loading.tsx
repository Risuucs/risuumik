import { Box } from "@/components/Skeletons";

export default function Loading() {
  return (
    <div role="status" aria-label="Memuat chapter" className="mx-auto min-h-dvh max-w-3xl space-y-2 bg-black p-2">
      <Box className="h-12" />
      <Box className="h-[75dvh]" />
    </div>
  );
}
