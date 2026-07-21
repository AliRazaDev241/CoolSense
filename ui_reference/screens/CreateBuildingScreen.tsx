import TopBar from "../components/TopBar";
import WireInput from "../components/WireInput";
import DropdownInput from "../components/DropdownInput";
import PrimaryBtn from "../components/PrimaryButton";

type CreateBuildingScreenProps = {
  onCreate: () => void;
  onBack: () => void;
};

export default function CreateBuildingScreen({
  onCreate,
  onBack,
}: CreateBuildingScreenProps) {
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Create Building" showBack onBack={onBack} />

      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-8 flex flex-col gap-5">
        <div className="mb-2">
          <h1 className="text-2xl font-semibold">Create Your Building</h1>

          <p className="text-muted-foreground mt-2">
            Fill in your building information to start managing Smart AC
            devices.
          </p>
        </div>

        <DropdownInput label="Building Type" placeholder="Home" />

        <WireInput
          label="Building Name"
          placeholder="Home Sweet Home"
        />

        <WireInput
          label="Address"
          placeholder="A-19 Block B N. Nazimabad"
        />

        <WireInput
          label="City"
          placeholder="Karachi"
        />

        <WireInput
          label="Country"
          placeholder="Pakistan"
        />

        <div className="pt-3">
          <PrimaryBtn
            label="Create Building"
            onClick={onCreate}
          />
        </div>
      </div>
    </div>
  );
}