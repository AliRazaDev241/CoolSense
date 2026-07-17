import TopBar from "../components/TopBar";

import WireInput from "../components/WireInput";
import PrimaryBtn from "../components/PrimaryButton";

export default function RegisterScreen({
  onRegister,
  onBack,
}: {
  onRegister: () => void;
  onBack: () => void;
}) {
  return (
    <div className="flex flex-col flex-1 min-h-0">
      {/* <TopBar title="Create Account" showBack onBack={onBack} showNotification={false} /> */}
      <h1 className="text-2xl font-bold p-4">Register Screen</h1>
      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-8 flex flex-col gap-5">
        <WireInput label="Username" />
        <WireInput label="Email" />
        <WireInput label="Password" />
        <WireInput label="Confirm Password" />
        <div className="pt-2">
          <PrimaryBtn label="Create Account" onClick={onRegister} />
        </div>
        <p className="text-center text-[14px] text-muted-foreground">
          Already have an account?{' '}
          <button
            className="underline underline-offset-2 font-medium text-foreground"
            onClick={onBack}
          >
            Login
          </button>
        </p>
      </div>
    </div>
  );
}