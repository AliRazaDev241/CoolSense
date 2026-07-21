import WireInput from "../components/WireInput";
import PrimaryBtn from "../components/PrimaryButton";
// ─── Screen 1 — Login ────────────────────────────────────────────────────────
export default function LoginScreen({
  onLogin,
  onSignUp,
}: {
  onLogin: () => void;
  onSignUp: () => void;
}) {
  return (
    <div className="flex flex-col flex-1 overflow-y-auto bg-background">
      <div className="flex items-center justify-between h-14 px-4 border-b border-black/10 bg-card shrink-0">
        <span className="font-medium text-[16px]">Smart Ac</span>
      </div>
      <div className="flex flex-col px-6 py-8 gap-6">
        <div>
          <h1 className="font-medium text-[22px]">Smart AC</h1>
          <p className="text-[14px] text-muted-foreground mt-1">
            Sign in to continue
          </p>
        </div>
        <div className="flex flex-col gap-4">
          <WireInput label="Email Address" />
          <WireInput label="Password" />
        </div>
        <div className="flex items-center justify-between">
          <label className="flex items-center gap-2.5 text-[14px] cursor-pointer">
            <div className="w-[18px] h-[18px] border-2 border-black/35 rounded" />
            Remember Me
          </label>
          <button className="text-[14px] underline underline-offset-2">
            Forgot Password?
          </button>
        </div>
        <PrimaryBtn label="Login" onClick={onLogin} />
        <div className="flex items-center gap-3">
          <div className="flex-1 h-px bg-black/15" />
          <span className="text-[11px] text-muted-foreground font-medium whitespace-nowrap">
            OR CONTINUE WITH
          </span>
          <div className="flex-1 h-px bg-black/15" />
        </div>
        <button className="w-full h-12 border-2 border-black/20 rounded-xl text-[14px] font-medium flex items-center justify-center gap-3">
          <div className="w-6 h-6 border-2 border-black/25 rounded-full flex items-center justify-center">
            <span className="text-[9px] font-bold">G</span>
          </div>
          Sign in with Google
        </button>
        <p className="text-center text-[14px] text-muted-foreground mt-2">
          {"Don't have an account? "}
          <button
            className="underline underline-offset-2 font-medium text-foreground"
            onClick={onSignUp}
          >
            Sign Up
          </button>
        </p>
      </div>
    </div>
  );
}
