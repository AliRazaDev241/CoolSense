import React from "react";

type DropdownInputProps = {
  label: string;
  value?: string;
  onChange?: (value: string) => void;
  options?: string[];
  placeholder?: string;
};

export default function DropdownInput({
  label,
  value,
  onChange,
  options,
  placeholder,
}: DropdownInputProps) {
  const opts = options ?? ["Home", "Office"];

  return (
    <div className="flex flex-col gap-1.5">
      <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
        {label}
      </label>

      <select
        value={value ?? ""}
        onChange={(e) => onChange?.(e.target.value)}
        className="border border-black/25 rounded-lg h-12 px-4 bg-input-background text-sm"
      >
        {placeholder && (
          <option value="" disabled>
            {placeholder}
          </option>
        )}

        {opts.map((o) => (
          <option key={o} value={o}>
            {o}
          </option>
        ))}
      </select>
    </div>
  );
}