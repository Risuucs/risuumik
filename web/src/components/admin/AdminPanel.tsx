"use client";
import { useState } from "react";
import { SegmentTabs } from "@/components/SegmentTabs";
import { Logs } from "./Logs";
import { Users } from "./Users";

const tabs = [
  { id: "pengguna", label: "Pengguna & EXP" },
  { id: "diblokir", label: "Diblokir" },
  { id: "log", label: "Log Moderasi" },
].map((t) => ({ ...t, href: "/admin" }));

export function AdminPanel() {
  const [tab, setTab] = useState("pengguna");
  return (
    <div className="mx-auto max-w-3xl">
      <h1 className="mb-3 font-head text-2xl font-extrabold">Panel Admin</h1>
      <SegmentTabs label="Bagian panel admin" tabs={tabs} active={tab} onSelect={setTab} />
      {tab === "log" ? <Logs /> : <Users key={tab} bannedOnly={tab === "diblokir"} />}
    </div>
  );
}
