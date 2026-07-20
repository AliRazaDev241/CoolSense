import { useState } from "react";
import { ChevronDown } from "lucide-react";

import TopBar from "../components/TopBar";
import Card from "../components/Card";
import Checkbox from "../components/Checkbox";
import WireInput from "../components/WireInput";
import PrimaryButton from "../components/PrimaryButton";

import { initFloors } from "../data/floors";




// ─── Screen 3A — Add Group ───────────────────────────────────────────────────
function AddGroupScreen({
  onBack,
  onSave,
}: {
  onBack: () => void;
  onSave: () => void;
}) {
  const [expanded, setExpanded] = useState<string | null>(null);
  const [selected, setSelected] = useState<string[]>([]);
  const toggleAC = (a: string) =>
    setSelected((p) => (p.includes(a) ? p.filter((x) => x !== a) : [...p, a]));
  const selAll = (acs: string[]) => {
    const all = acs.every((a) => selected.includes(a));
    setSelected((p) =>
      all ? p.filter((a) => !acs.includes(a)) : [...new Set([...p, ...acs])]
    );
  };
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Add Group" showBack onBack={onBack} />
      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-4">
        <WireInput label="Group Name" />
        <p className="text-[11px] font-bold uppercase tracking-[1.5px] text-muted-foreground">
          Select ACs
        </p>
        {initFloors.map(({ name, acs }) => (
          <Card key={name} className="!p-0 overflow-hidden">
            <button
              onClick={() => setExpanded((e) => (e === name ? null : name))}
              className="w-full flex items-center justify-between px-4 py-3.5"
            >
              <span className="font-medium text-[16px]">{name}</span>
              <ChevronDown
                size={16}
                className={`transition-transform ${
                  expanded === name ? 'rotate-180' : ''
                }`}
              />
            </button>
            {expanded === name && (
              <div className="border-t border-black/10 px-4 pt-3 pb-3 flex flex-col gap-2.5">
                <label className="flex items-center gap-3 text-[14px] cursor-pointer">
                  <Checkbox
                    checked={acs.every((a) => selected.includes(a))}
                    onToggle={() => selAll(acs)}
                  />
                  <span className="font-medium">Select All ACs</span>
                </label>
                {acs.map((ac) => (
                  <label
                    key={ac}
                    className="flex items-center gap-3 text-[14px] cursor-pointer"
                  >
                    <Checkbox
                      checked={selected.includes(ac)}
                      onToggle={() => toggleAC(ac)}
                    />
                    {ac}
                  </label>
                ))}
              </div>
            )}
          </Card>
        ))}
        {selected.length > 0 && (
          <Card className="flex items-center justify-between">
            <div>
              <p className="text-[11px] text-muted-foreground">ACs Selected</p>
              <p className="font-bold text-[16px]">{selected.length} Devices</p>
            </div>
          </Card>
        )}
       <PrimaryButton
  label="Save Group"
  onClick={onSave}
/>
      </div>
    </div>
  );
}
export default AddGroupScreen;