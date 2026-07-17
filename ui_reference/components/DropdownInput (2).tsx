import React from "react";

type WireInputProps = {
  label: string;
  value?: string;
  onChange?: (e: React.ChangeEvent<HTMLInputElement>) => void;
  placeholder?: string;
  type?: string;
};

export default function WireInput({
  label,
  value,
  onChange,
  placeholder,
  type = "text",
}: WireInputProps) {
  const isControlled = value !== undefined;

  return (
    <div className="flex flex-col gap-1.5">
      <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
        {label}
      </label>

      {isControlled ? (
        <input
          type={type}
          value={value}
          onChange={onChange}
          placeholder={placeholder}
          className="border border-black/25 rounded-lg h-12 px-4 bg-input-background text-sm outline-none focus:border-black/50"
        />
      ) : (
        <div className="border border-black/25 rounded-lg h-12 px-4 bg-input-background" />
      )}
    </div>
  );
}