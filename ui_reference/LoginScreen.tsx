import { useState } from "react";

import {
  Plus,
  Search,
  ChevronRight,
  Thermometer,
  Droplets,
} from "lucide-react";

import TopBar from "../components/TopBar";
import Card from "../components/Card";

const initFloors = [
  { name: 'Ground Floor', acs: 12, active: 9, idle: 3, temp: 23, humidity: 58 },
  { name: 'Floor 1', acs: 16, active: 13, idle: 3, temp: 22, humidity: 61 },
  { name: 'Floor 2', acs: 9, active: 6, idle: 3, temp: 25, humidity: 54 },
];

function FloorScreen({
  onFloor,
  onAddFloor,
}: {
  onFloor: (name: string) => void;
  onAddFloor: () => void;
}) {
  const [floors, setFloors] = useState(initFloors);
  const [confirmDelete, setConfirmDelete] = useState<string | null>(null);

  const totalACs = floors.reduce((s, f) => s + f.acs, 0);
  const totalActive = floors.reduce((s, f) => s + f.active, 0);
  const totalIdle = floors.reduce((s, f) => s + f.idle, 0);
  const avgTemp = floors.length
    ? Math.round(floors.reduce((s, f) => s + f.temp, 0) / floors.length)
    : 0;

  const doDelete = () => {
    setFloors((p) => p.filter((f) => f.name !== confirmDelete));
    setConfirmDelete(null);
  };

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <TopBar
        title="Floor"
        rightAction={
          <button onClick={onAddFloor}>
            <Plus size={22} />
          </button>
        }
      />

      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-5">
        <div className="flex items-center gap-2 border border-black/20 rounded-xl px-3 h-11 bg-card">
          <Search size={16} className="text-muted-foreground" />
          <span className="text-[14px] text-muted-foreground">
            Search Floor...
          </span>
        </div>

        <div className="grid grid-cols-2 gap-3">
          {[
            { label: 'Total ACs', value: String(totalACs) },
            { label: 'Active', value: String(totalActive) },
            { label: 'Idle', value: String(totalIdle) },
            { label: 'Avg Temp', value: `${avgTemp}°C` },
          ].map(({ label, value }) => (
            <Card key={label} className="flex flex-col gap-1 py-4">
              <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-[0.5px]">
                {label}
              </span>
              <span className="font-medium text-[30px] leading-tight">
                {value}
              </span>
            </Card>
          ))}
        </div>

        <div className="flex flex-col gap-3">
          {floors.map((f) => (
            <Card key={f.name} className="flex flex-col gap-3">
              <div className="flex items-center justify-between">
                <button
                  className="flex-1 text-left"
                  onClick={() => onFloor(f.name)}
                >
                  <p className="font-medium text-[16px]">{f.name}</p>
                </button>
                <div className="flex items-center gap-2">
                  <button
                    onClick={() => setConfirmDelete(f.name)}
                    className="w-8 h-8 flex items-center justify-center border border-black/20 rounded-lg text-muted-foreground"
                  >
                    <svg
                      width="14"
                      height="14"
                      viewBox="0 0 24 24"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="2"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                    >
                      <polyline points="3 6 5 6 21 6" />
                      <path d="M19 6l-1 14H6L5 6" />
                      <path d="M10 11v6M14 11v6" />
                      <path d="M9 6V4h6v2" />
                    </svg>
                  </button>
                  <button onClick={() => onFloor(f.name)}>
                    <ChevronRight size={20} className="text-muted-foreground" />
                  </button>
                </div>
              </div>

              <div className="flex items-center gap-2 flex-wrap">
                <span className="flex items-center gap-1 border border-black/20 rounded-full px-3 py-1 text-[12px] font-medium">
                  {f.active}/{f.acs} ON
                </span>
                <span className="flex items-center gap-1 border border-black/20 rounded-full px-3 py-1 text-[12px] font-medium">
                  <Thermometer size={11} className="text-muted-foreground" />
                  {f.temp}°C
                </span>
                <span className="flex items-center gap-1 border border-black/20 rounded-full px-3 py-1 text-[12px] font-medium">
                  <Droplets size={11} className="text-muted-foreground" />
                  {f.humidity}%
                </span>
              </div>
            </Card>
          ))}
        </div>
      </div>

      {confirmDelete && (
        <div className="absolute inset-0 bg-black/40 flex items-center justify-center px-8 z-50">
          <div className="bg-card rounded-2xl p-6 w-full flex flex-col gap-4">
            <p className="font-medium text-[16px]">Delete Floor</p>
            <p className="text-[14px] text-muted-foreground">
              Remove <strong>{confirmDelete}</strong> and all its data?
            </p>
            <div className="flex gap-3">
              <button
                onClick={() => setConfirmDelete(null)}
                className="flex-1 h-11 border border-black/25 rounded-xl text-[12px] font-medium uppercase tracking-[0.5px]"
              >
                Cancel
              </button>
              <button
                onClick={doDelete}
                className="flex-1 h-11 bg-foreground text-white rounded-xl text-[12px] font-medium uppercase tracking-[0.5px]"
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
export default FloorScreen;