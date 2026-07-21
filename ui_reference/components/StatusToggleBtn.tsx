import React from "react";

type StatusToggleBtnProps = {
  icon: React.ElementType;
  label: string;
  on: boolean;
  onToggle: () => void;
};

export default function StatusToggleBtn({
  icon: Icon,
  label,
  on,
  onToggle,
}: StatusToggleBtnProps) {
  return (
    <button
      onClick={onToggle}
      className="flex-1 flex flex-col items-center gap-1.5 py-1"
      aria-pressed={on}
    >
      <div
        className={`w-11 h-11 rounded-2xl border-2 flex items-center justify-center transition-all ${
          on
            ? "bg-foreground border-foreground text-white"
            : "border-black/20 bg-card text-muted-foreground"
        }`}
        style={{
          boxShadow: on
            ? "0 3px 10px rgba(0,0,0,0.18)"
            : "none",
        }}
      >
        <Icon size={17} />
      </div>

      <span
        className={`text-[10px] font-medium ${
          on
            ? "text-foreground"
            : "text-muted-foreground"
        }`}
      >
        {label}
      </span>
    </button>
  );
}