// components/AssignPicker.tsx
import { useState, useRef, useEffect } from "react";
import { ChevronDown, Check } from "lucide-react";

type FloorData = { name: string; acs: string[] };

type AssignPickerProps = {
  label: string;
  value: string;
  onChange: (v: string) => void;
  groups: string[];
  floors: FloorData[];
  placeholder?: string;
};

export default function AssignPicker({
  label,
  value,
  onChange,
  groups,
  floors,
  placeholder = "Select AC or Group",
}: AssignPickerProps) {
  const [open, setOpen] = useState(false);
  const [section, setSection] = useState<'groups' | 'floors' | null>(null);
  const [expandedFloor, setExpandedFloor] = useState<string | null>(null);
  const rootRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const onClick = (e: MouseEvent) => {
      if (rootRef.current && !rootRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    document.addEventListener("mousedown", onClick);
    return () => document.removeEventListener("mousedown", onClick);
  }, []);

  const pick = (v: string) => {
    onChange(v);
    setOpen(false);
    setSection(null);
    setExpandedFloor(null);
  };

  return (
    <div ref={rootRef} className="relative flex flex-col gap-1.5">
      <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
        {label}
      </label>

      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        className="w-full h-12 border border-black/20 rounded-lg px-4 flex items-center justify-between text-left"
      >
        <span className={value ? "text-[15px]" : "text-[15px] text-muted-foreground"}>
          {value || placeholder}
        </span>
        <ChevronDown
          size={16}
          className={`transition-transform ${open ? "rotate-180" : ""}`}
        />
      </button>

      {open && (
        <div className="absolute z-20 top-full mt-1 left-0 right-0 border border-black/15 rounded-lg bg-white shadow-lg max-h-72 overflow-y-auto">
          {/* All Floors quick pick */}
          <button
            type="button"
            onClick={() => pick("All Floors")}
            className="w-full flex items-center justify-between px-4 py-3 text-[14px] hover:bg-muted"
          >
            <span className="font-medium">All Floors</span>
            {value === "All Floors" && <Check size={15} />}
          </button>
          <div className="h-px bg-black/10" />

          {/* Groups */}
          <button
            type="button"
            onClick={() => setSection((s) => (s === "groups" ? null : "groups"))}
            className="w-full flex items-center justify-between px-4 py-3"
          >
            <span className="font-medium text-[14px]">Groups</span>
            <ChevronDown
              size={14}
              className={`transition-transform ${section === "groups" ? "rotate-180" : ""}`}
            />
          </button>
          {section === "groups" && (
            <div className="border-t border-black/10 flex flex-col">
              {groups.map((g) => (
                <button
                  key={g}
                  type="button"
                  onClick={() => pick(g)}
                  className="w-full flex items-center justify-between pl-8 pr-4 py-2.5 text-[13.5px] hover:bg-muted"
                >
                  <span>{g}</span>
                  {value === g && <Check size={14} />}
                </button>
              ))}
            </div>
          )}

          <div className="h-px bg-black/10" />

          {/* Floors */}
          <button
            type="button"
            onClick={() => setSection((s) => (s === "floors" ? null : "floors"))}
            className="w-full flex items-center justify-between px-4 py-3"
          >
            <span className="font-medium text-[14px]">Floors</span>
            <ChevronDown
              size={14}
              className={`transition-transform ${section === "floors" ? "rotate-180" : ""}`}
            />
          </button>
          {section === "floors" && (
            <div className="border-t border-black/10 flex flex-col">
              {floors.map(({ name, acs }) => (
                <div key={name}>
                  <div className="w-full flex items-center">
                    <button
                      type="button"
                      onClick={() => pick(name)}
                      className="flex-1 flex items-center justify-between pl-8 pr-2 py-2.5 text-[13.5px] hover:bg-muted"
                    >
                      <span>{name}</span>
                      {value === name && <Check size={14} />}
                    </button>
                    {acs.length > 0 && (
                      <button
                        type="button"
                        onClick={() =>
                          setExpandedFloor((f) => (f === name ? null : name))
                        }
                        className="px-3 py-2.5"
                        aria-label={`Expand ${name}`}
                      >
                        <ChevronDown
                          size={13}
                          className={`transition-transform ${
                            expandedFloor === name ? "rotate-180" : ""
                          }`}
                        />
                      </button>
                    )}
                  </div>
                  {expandedFloor === name && (
                    <div className="flex flex-col pb-1">
                      {acs.map((ac) => (
                        <button
                          key={ac}
                          type="button"
                          onClick={() => pick(ac)}
                          className="w-full flex items-center justify-between pl-14 pr-4 py-2 text-[13px] text-muted-foreground hover:bg-muted"
                        >
                          <span>{ac}</span>
                          {value === ac && <Check size={13} />}
                        </button>
                      ))}
                    </div>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
}