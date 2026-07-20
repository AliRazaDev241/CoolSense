import { useState } from "react";
import { X } from "lucide-react";

import TopBar from "../components/TopBar";
import WireInput from "../components/WireInput";
import PrimaryBtn from "../components/PrimaryButton";

type BuildingSelectionScreenProps = {
  onCreate: () => void;
  onJoin: () => void;
  onBack: () => void;
};

export default function BuildingSelectionScreen({
  onCreate,
  onJoin,
  onBack,
}: BuildingSelectionScreenProps) {
  const [showJoinModal, setShowJoinModal] = useState(false);
  const [inviteCode, setInviteCode] = useState("");

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <TopBar title="Welcome" showBack onBack={onBack} />

      <div className="flex-1 overflow-y-auto bg-background px-6 pt-8 pb-8">
        <div className="text-center mb-8">
          <h1 className="text-2xl font-semibold">Set Up Your Building</h1>

          <p className="text-muted-foreground mt-2">
            Create a new building or join an existing one to start managing your
            Smart AC devices.
          </p>
        </div>

        <div className="space-y-5">
          <div className="rounded-xl border bg-card p-6">
            <div className="text-4xl mb-3">🏠</div>

            <h2 className="text-lg font-semibold">Create a Building</h2>

            <p className="text-sm text-muted-foreground mt-2 mb-5">
              Create your own home, apartment, office, or commercial building
              and become its administrator.
            </p>

            <PrimaryBtn label="Create Building" onClick={onCreate} />
          </div>

          <div className="rounded-xl border bg-card p-6">
            <div className="text-4xl mb-3">👥</div>

            <h2 className="text-lg font-semibold">Join a Building</h2>

            <p className="text-sm text-muted-foreground mt-2 mb-5">
              Already have an invitation? Join an existing building using an
              invite code.
            </p>

            <PrimaryBtn
              label="Join Building"
              onClick={() => setShowJoinModal(true)}
            />
          </div>
        </div>
      </div>

      {showJoinModal && (
        <div
          className="absolute inset-0 bg-black/40 flex items-center justify-center px-8 z-50"
          onClick={() => setShowJoinModal(false)}
        >
          <div
            className="bg-card rounded-2xl p-6 w-full flex flex-col gap-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between">
              <p className="font-medium text-[16px]">Join Building</p>
              <button
                onClick={() => setShowJoinModal(false)}
                aria-label="Close"
              >
                <X size={18} />
              </button>
            </div>

            <p className="text-[13px] text-muted-foreground -mt-2">
              Enter the invitation code you were given.
            </p>

            <WireInput
              label="Invitation Code"
              placeholder="e.g. headache1"
              value={inviteCode}
              onChange={(e: any) => setInviteCode(e.target.value)}
            />

            <div className="flex gap-3 mt-1">
              <button
                onClick={() => setShowJoinModal(false)}
                className="flex-1 h-11 border border-black/25 rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
              >
                Cancel
              </button>

              <button
                onClick={() => {
                  setShowJoinModal(false);
                  onJoin();
                }}
                className="flex-1 h-11 bg-foreground text-white rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
              >
                Continue
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}