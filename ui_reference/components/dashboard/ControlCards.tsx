import type { Dispatch, SetStateAction } from "react";
import { ChevronDown } from "lucide-react";

import Card from "../Card";
import Toggle from "../Toggle";


type Mode = "Cool" | "Heat" | "Fan" | "Dry" | "Auto";
type FanSpeed = "Auto" | "Low" | "Medium" | "High";

type ControlCardsProps = {
  mode: Mode;
  fan: FanSpeed;
  swing: boolean;
  eco: boolean;

  setSheet: Dispatch<SetStateAction<"mode" | "fan" | null>>;
  setSwing: Dispatch<SetStateAction<boolean>>;
  setEco: Dispatch<SetStateAction<boolean>>;
};

export default function ControlCards({
  mode,
  fan,
  swing,
  eco,
  setSheet,
  setSwing,
  setEco,
}: ControlCardsProps) {
  return (
    <div className="px-4 grid grid-cols-2 gap-3 pb-4">
      <Card className="flex flex-col gap-2">
        <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-[0.5px]">
          Mode
        </span>

        <button
          onClick={() => setSheet("mode")}
          className="flex items-center justify-between"
        >
          <span className="font-medium text-[16px]">{mode}</span>
          <ChevronDown size={16} />
        </button>
      </Card>

      <Card className="flex flex-col gap-2">
        <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-[0.5px]">
          Fan Speed
        </span>

        <button
          onClick={() => setSheet("fan")}
          className="flex items-center justify-between"
        >
          <span className="font-medium text-[16px]">{fan}</span>
          <ChevronDown size={16} />
        </button>
      </Card>

      <Card className="flex items-center justify-between">
        <span className="font-medium text-[16px]">Swing</span>

        <Toggle
          on={swing}
          onToggle={() => setSwing((s) => !s)}
        />
      </Card>

      <Card className="flex items-center justify-between">
        <span className="font-medium text-[16px]">Eco Mode</span>

        <Toggle
          on={eco}
          onToggle={() => setEco((e) => !e)}
        />
      </Card>
    </div>
  );
}