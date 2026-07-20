type ToggleProps = {
  on: boolean;
  onToggle: () => void;
};

export default function Toggle({
  on,
  onToggle,
}: ToggleProps) {
  return (
    <button
      onClick={onToggle}
      className={`relative w-12 h-6 rounded-full transition-colors shrink-0 ${
        on ? "bg-foreground" : "bg-black/25"
      }`}
    >
      <span
        className={`absolute top-1 left-1 w-4 h-4 rounded-full bg-white transition-transform ${
          on ? "translate-x-6" : ""
        }`}
      />
    </button>
  );
}