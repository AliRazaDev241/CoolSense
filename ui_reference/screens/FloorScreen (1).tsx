import TopBar from "../components/TopBar";
import WireInput from "../components/WireInput";
import DropdownInput from "../components/DropdownInput";
import PrimaryButton from "../components/PrimaryButton";

export default function AddACScreen({
  onBack,
  onSave,
}: {
  onBack: () => void;
  onSave: () => void;
}) {
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Add AC Device" showBack onBack={onBack} />

      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-8 flex flex-col gap-5">
        <WireInput label="Device Name" />
        <WireInput label="Brand" />
        <WireInput label="Model" />

        <DropdownInput
          label="Assign Floor"
          placeholder="Select Floor"
        />

        <DropdownInput
          label="Assign Room"
          placeholder="Select Room"
        />

        <div className="pt-2">
          <PrimaryButton
            label="Add Device"
            onClick={onSave}
          />
        </div>
      </div>
    </div>
  );
}



