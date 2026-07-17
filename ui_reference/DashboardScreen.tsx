import { useState } from "react";
import {
  Plus,
  Search,
  Thermometer,
  Settings,
  Radio,
  X,
} from "lucide-react";

import TopBar from "../components/TopBar";
import Card from "../components/Card";
import OutlineButton from "../components/OutlineButton";

const acDevices = [
  {
    name: "Living Room AC",
    status: "ON",
    brand: "Daikin",
    model: "FTXS35",
    temp: 24,
  },
  {
    name: "Bedroom AC",
    status: "OFF",
    brand: "LG",
    model: "PS-Q19YNZE",
    temp: 26,
  },
  {
    name: "Hall AC",
    status: "ON",
    brand: "Carrier",
    model: "42QHG018",
    temp: 22,
  },
];

type ACDevicesScreenProps = {
  floorName: string;
  onBack: () => void;
  onRemote: () => void;
  onSettings: () => void;
  onAdd: () => void;
};

export default function ACDevicesScreen({
  floorName,
  onBack,
  onRemote,
  onSettings,
  onAdd,
}: ACDevicesScreenProps) {
  const [devices, setDevices] = useState(acDevices);
  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <TopBar
        title={floorName}
        showBack
        onBack={onBack}
        rightAction={
          <button onClick={onAdd}>
            <Plus size={22} />
          </button>
        }
      />

      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-3">
        <div className="flex items-center gap-2 border border-black/20 rounded-xl px-3 h-11 bg-card">
          <Search size={16} className="text-muted-foreground" />
          <span className="text-[14px] text-muted-foreground">
            Search AC Devices...
          </span>
        </div>

        {devices.map((d) => (
          <Card key={d.name} className="flex flex-col gap-3">
            <div className="flex items-start justify-between">
              <div>
                <p className="font-medium text-[16px]">{d.name}</p>

                <p className="text-[12px] text-muted-foreground mt-0.5">
                  {d.brand} · {d.model}
                </p>
              </div>

              <span
                className={`text-[11px] font-medium border-2 rounded-lg px-2 py-1 shrink-0 tracking-[0.5px] ${
                  d.status === "ON"
                    ? "border-black/70"
                    : "border-black/20 text-muted-foreground"
                }`}
              >
                {d.status}
              </span>
            </div>

            <div className="flex items-center gap-1.5">
              <Thermometer
                size={13}
                className="text-muted-foreground"
              />

              <span className="text-[14px] font-medium">
                {d.temp}°C
              </span>
            </div>

            <div className="flex gap-2">
              <button
                onClick={() => setDeleteTarget(d.name)}
                className="h-10 px-3 flex items-center justify-center rounded-xl border-2 border-black/20 text-muted-foreground"
              >
                <X size={15} />
              </button>

              <OutlineButton
                label="Settings"
                icon={<Settings size={14} />}
                onClick={onSettings}
              />

              <button
                onClick={onRemote}
                className="flex-1 flex items-center justify-center gap-1.5 h-10 bg-foreground text-white rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
              >
                <Radio size={14} />
                Remote
              </button>
            </div>
          </Card>
        ))}
      </div>

      {deleteTarget && (
        <div className="absolute inset-0 bg-black/40 flex items-end justify-center z-50">
          <div className="bg-card w-full rounded-t-3xl p-6 flex flex-col gap-4">
            <p className="font-medium text-[16px] text-center">
              Remove "{deleteTarget}"?
            </p>

            <p className="text-[13px] text-muted-foreground text-center">
              This AC will be removed from this floor.
            </p>

            <div className="flex gap-3">
              <button
                onClick={() => setDeleteTarget(null)}
                className="flex-1 h-11 rounded-xl border-2 border-black/20 text-[14px] font-medium"
              >
                Cancel
              </button>

              <button
                onClick={() => {
                  setDevices((prev) =>
                    prev.filter((d) => d.name !== deleteTarget)
                  );
                  setDeleteTarget(null);
                }}
                className="flex-1 h-11 rounded-xl bg-foreground text-white text-[14px] font-medium"
              >
                Delete
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}