import TopBar from "../components/TopBar";
import WireInput from "../components/WireInput";
import PrimaryButton from "../components/PrimaryButton";

type AddFloorScreenProps = {
  onBack: () => void;
  onSave: () => void;
};

export default function AddFloorScreen({
  onBack,
  onSave,
}: AddFloorScreenProps) {
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Add Floor" showBack onBack={onBack} />

      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-8 flex flex-col gap-5">
        <WireInput label="Floor Name" />

        <div className="pt-2">
          <PrimaryButton
            label="Save Floor"
            onClick={onSave}
          />
        </div>
      </div>
    </div>
  );
}