import { Check } from "lucide-react";

type CheckboxProps = {
  checked: boolean;
  onToggle: () => void;
};

export default function Checkbox({
  checked,
  onToggle,
}: CheckboxProps) {
  return (
    <div
      onClick={(e) => {
        e.stopPropagation();
        onToggle();
      }}
      className={`w-[18px] h-[18px] border-2 rounded cursor-pointer shrink-0 flex items-center justify-center transition-colors ${
        checked
          ? "bg-foreground border-foreground"
          : "border-black/40 bg-white"
      }`}
    >
      {checked && (
        <Check
          size={11}
          strokeWidth={3}
          className="text-white"
        />
      )}
    </div>
  );
}