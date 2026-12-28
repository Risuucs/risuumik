"use client";
import { useState } from "react";
import { Eye, EyeOff } from "lucide-react";

export function PasswordField({ label, ...input }: { label: string } & React.ComponentProps<"input">) {
  const [shown, setShown] = useState(false);
  return (
    <label className="block text-sm text-mute">
      {label}
      <span className="relative mt-1 block">
        <input {...input} type={shown ? "text" : "password"}
          className="w-full rounded-xl border border-line bg-lift p-3 pr-12 text-ink" />
        <button type="button" onClick={() => setShown(!shown)} aria-pressed={shown}
          aria-label={`Tampilkan ${label.toLowerCase()}`}
          className="absolute inset-y-0 right-0 grid w-12 place-items-center text-mute">
          {shown ? <EyeOff size={18} aria-hidden /> : <Eye size={18} aria-hidden />}
        </button>
      </span>
    </label>
  );
}
