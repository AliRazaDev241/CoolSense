import { useState } from "react";

import TopBar from "../components/TopBar";
import Card from "../components/Card";
import Toggle from "../components/Toggle";
import PrimaryButton from "../components/PrimaryButton";


function ACSettingsScreen({ onBack }: { onBack: () => void }) {
  const [swing, setSwing] = useState(true);
  const [eco, setEco] = useState(false);
  const rows = [
    { label: 'Device Name', value: 'Living Room AC' },
    { label: 'Brand', value: 'Daikin' },
    { label: 'Model', value: 'FTXS35' },
    { label: 'Room', value: 'Living Room (G-01)' },
    { label: 'Current Temperature', value: '24°C' },
    { label: 'Mode', value: 'Cool' },
    { label: 'Fan Speed', value: 'Auto' },
  ];
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="AC Settings" showBack onBack={onBack} />
      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-3">
        <Card className="!p-0 overflow-hidden divide-y divide-black/8">
          {rows.map((r) => (
            <div
              key={r.label}
              className="flex items-center justify-between px-4 py-3.5"
            >
              <span className="text-[12px] text-muted-foreground font-medium">
                {r.label}
              </span>
              <span className="text-[14px] font-medium">{r.value}</span>
            </div>
          ))}
          <div className="flex items-center justify-between px-4 py-3.5">
            <span className="text-[12px] text-muted-foreground font-medium">
              Swing
            </span>
            <Toggle on={swing} onToggle={() => setSwing((s) => !s)} />
          </div>
          <div className="flex items-center justify-between px-4 py-3.5">
            <span className="text-[12px] text-muted-foreground font-medium">
              Eco Mode
            </span>
            <Toggle on={eco} onToggle={() => setEco((e) => !e)} />
          </div>
        </Card>
        <div className="pt-2">
          <PrimaryButton label="Save" />
        </div>
      </div>
    </div>
  );
}
export default ACSettingsScreen
