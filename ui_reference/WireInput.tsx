type DayChipProps = {
  day: string;
  active: boolean;
};

export default function DayChip({
  day,
  active,
}: DayChipProps) {
  return (
    <div
      className={`w-7 h-7 rounded-full border text-[10px] font-medium flex items-center justify-center ${
        active
          ? "bg-foreground text-white border-foreground"
          : "border-black/25 text-muted-foreground"
      }`}
    >
      {day}
    </div>
  );
}