import { useState } from 'react';
import {
  Menu,
  Bell,
  Plus,
  ChevronDown,
  ChevronRight,
  ChevronLeft,
  Search,
  Radio,
  Power,
  Thermometer,
  Droplets,
  LayoutDashboard,
  Building2,
  Layers,
  CalendarDays,
  Users,
  Check,
  Settings,
  X,
} from 'lucide-react';
import {
  BarChart,
  Bar,
  XAxis,
  YAxis,
  ResponsiveContainer,
  Cell,
  AreaChart,
  Area,
  PieChart,
  Pie,
  Tooltip,
} from 'recharts';

// ─── types ────────────────────────────────────────────────────────────────────
// type Screen =
//   | "login" | "register"
//   | "dashboard" | "add-group"
//   | "floor" | "add-floor"
//   | "ac-devices" | "add-ac" | "ac-settings"
//   | "building-stats"
//   | "schedule-manager" | "add-schedule"
//   | "member-manager";

type Screen =
  | 'login'
  | 'register'
  | 'building-selection'
  | 'create-building'
  | 'join-building'
  | 'dashboard'
  | 'add-group'
  | 'floor'
  | 'add-floor'
  | 'ac-devices'
  | 'add-ac'
  | 'ac-settings'
  | 'building-stats'
  | 'schedule-manager'
  | 'add-schedule'
  | 'member-manager';

type Mode = 'Cool' | 'Heat' | 'Fan' | 'Dry' | 'Auto';
type FanSpeed = 'Auto' | 'Low' | 'Medium' | 'High';

// ─── shared primitives ────────────────────────────────────────────────────────
function Card({
  children,
  className = '',
  onClick,
}: {
  children: React.ReactNode;
  className?: string;
  onClick?: () => void;
}) {
  return (
    <div
      onClick={onClick}
      className={`bg-card border border-black/20 rounded-xl p-4 ${
        onClick ? 'cursor-pointer active:bg-muted' : ''
      } ${className}`}
    >
      {children}
    </div>
  );
}

function WireInput({ label }: { label: string }) {
  return (
    <div className="flex flex-col gap-1.5">
      <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
        {label}
      </label>
      <div className="border border-black/25 rounded-lg h-12 px-4 bg-input-background" />
    </div>
  );
}

// function DropdownInput({ label, placeholder }: { label: string; placeholder: string }) {
//   return (
//     <div className="flex flex-col gap-1.5">
//       <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">{label}</label>
//       <div className="border border-black/25 rounded-lg h-12 px-4 bg-input-background flex items-center justify-between">
//         <span className="text-sm text-black/30">{placeholder}</span>
//         <ChevronDown size={16} className="text-muted-foreground" />
//       </div>
//     </div>
//   );
// }

function DropdownInput({
  label,
  value,
  onChange,
}: {
  label: string;
  value: string;
  onChange: (value: string) => void;
}) {
  return (
    <div className="flex flex-col gap-1.5">
      <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
        {label}
      </label>

      <select
        value={value}
        onChange={(e) => onChange(e.target.value)}
        className="border border-black/25 rounded-lg h-12 px-4 bg-input-background text-sm"
      >
        <option value="home">Home</option>
        <option value="office">Office</option>
      </select>
    </div>
  );
}

function PrimaryBtn({
  label,
  onClick,
}: {
  label: string;
  onClick?: () => void;
}) {
  return (
    <button
      onClick={onClick}
      className="w-full h-12 bg-primary text-primary-foreground rounded-xl font-medium text-[12px] tracking-[0.75px] uppercase"
    >
      {label}
    </button>
  );
}

function OutlineBtn({
  label,
  onClick,
  icon,
}: {
  label: string;
  onClick?: () => void;
  icon?: React.ReactNode;
}) {
  return (
    <button
      onClick={onClick}
      className="flex-1 flex items-center justify-center gap-1.5 h-10 border border-black/25 rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
    >
      {icon}
      {label}
    </button>
  );
}

function Toggle({ on, onToggle }: { on: boolean; onToggle: () => void }) {
  return (
    <button
      onClick={onToggle}
      className={`relative w-12 h-6 rounded-full transition-colors shrink-0 ${
        on ? 'bg-foreground' : 'bg-black/25'
      }`}
    >
      <span
        className={`absolute top-1 left-1 w-4 h-4 rounded-full bg-white transition-transform ${
          on ? 'translate-x-6' : ''
        }`}
      />
    </button>
  );
}

function Checkbox({
  checked,
  onToggle,
}: {
  checked: boolean;
  onToggle: () => void;
}) {
  return (
    <div
      onClick={(e) => {
        e.stopPropagation();
        onToggle();
      }}
      className={`w-[18px] h-[18px] border-2 rounded cursor-pointer shrink-0 flex items-center justify-center transition-colors ${
        checked ? 'bg-foreground border-foreground' : 'border-black/40 bg-white'
      }`}
    >
      {checked && <Check size={11} strokeWidth={3} className="text-white" />}
    </div>
  );
}

function DayChip({ day, active }: { day: string; active: boolean }) {
  return (
    <div
      className={`w-7 h-7 rounded-full border text-[10px] font-medium flex items-center justify-center ${
        active
          ? 'bg-foreground text-white border-foreground'
          : 'border-black/25 text-muted-foreground'
      }`}
    >
      {day}
    </div>
  );
}

// ─── Top App Bar ──────────────────────────────────────────────────────────────
function TopBar({
  title,
  showBack,
  onBack,
  rightAction,
}: {
  title: string;
  showBack?: boolean;
  onBack?: () => void;
  rightAction?: React.ReactNode;
}) {
  return (
    <div className="flex items-center h-14 px-4 border-b border-black/10 bg-card shrink-0 gap-2">
      {showBack ? (
        <button onClick={onBack} className="shrink-0">
          <ChevronLeft size={24} strokeWidth={2} />
        </button>
      ) : (
        <button className="shrink-0">
          <Menu size={22} strokeWidth={1.75} />
        </button>
      )}
      <span className="flex-1 font-medium text-[16px] truncate">{title}</span>
      <div className="flex items-center gap-3 shrink-0">
        {rightAction}
        <button>
          <Bell size={22} strokeWidth={1.75} />
        </button>
      </div>
    </div>
  );
}

// ─── Bottom Navigation ────────────────────────────────────────────────────────
const NAV_ITEMS: { id: Screen; label: string; Icon: React.ElementType }[] = [
  { id: 'dashboard', label: 'Dashboard', Icon: LayoutDashboard },
  { id: 'building-stats', label: 'Stats', Icon: Building2 },
  { id: 'floor', label: 'Floor', Icon: Layers },
  { id: 'schedule-manager', label: 'Schedule', Icon: CalendarDays },
  { id: 'member-manager', label: 'Members', Icon: Users },
];

function BottomNav({
  active,
  onNav,
}: {
  active: Screen;
  onNav: (s: Screen) => void;
}) {
  return (
    <div className="border-t border-black/15 bg-card flex justify-around py-2 shrink-0">
      {NAV_ITEMS.map(({ id, label, Icon }) => {
        const isActive = active === id;
        return (
          <button
            key={id}
            onClick={() => onNav(id)}
            className={`flex flex-col items-center gap-0.5 px-2 py-1 ${
              isActive ? 'text-foreground' : 'text-muted-foreground'
            }`}
          >
            <Icon size={20} strokeWidth={isActive ? 2.25 : 1.5} />
            <span
              className={`text-[10px] ${
                isActive ? 'font-bold' : 'font-medium'
              }`}
            >
              {label}
            </span>
          </button>
        );
      })}
    </div>
  );
}

// ─── Screen 1 — Login ────────────────────────────────────────────────────────
function LoginScreen({
  onLogin,
  onSignUp,
}: {
  onLogin: () => void;
  onSignUp: () => void;
}) {
  return (
    <div className="flex flex-col flex-1 overflow-y-auto bg-background">
      <div className="flex items-center justify-between h-14 px-4 border-b border-black/10 bg-card shrink-0">
        <span className="font-medium text-[16px]">Smart AC</span>
        <button>
          <Bell size={22} strokeWidth={1.75} />
        </button>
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

// ─── Screen 2 — Register ─────────────────────────────────────────────────────
function RegisterScreen({
  onRegister,
  onBack,
}: {
  onRegister: () => void;
  onBack: () => void;
}) {
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Create Account" showBack onBack={onBack} />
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
//Buildingselection screen

function BuildingSelectionScreen({
  onCreate,
  onJoin,
  onBack,
}: {
  onCreate: () => void;
  onJoin: () => void;
  onBack: () => void;
}) {
  const [showJoinForm, setShowJoinForm] = useState(false);
  return (
    <div className="flex flex-col flex-1 min-h-0">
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
              onClick={() => setShowJoinForm(true)}
            />
            {showJoinForm && (
              <div className="mt-5 space-y-4 border-t pt-5">
                <WireInput label="Invitation Code" placeholder="headache1" />

                <PrimaryBtn label="Continue" onClick={onJoin} />
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
function CreateBuildingScreen({
  onCreate,
  onBack,
}: {
  onCreate: () => void;
  onBack: () => void;
}) {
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

        <WireInput label="Building Name" placeholder="Home Sweet Home" />

        <WireInput label="Address" placeholder="A-19 Block B N. Nazimabad" />

        <WireInput label="City" placeholder="Karachi" />

        <WireInput label="Country" placeholder="Pakistan" />

        <div className="pt-3">
          <PrimaryBtn label="Create Building" onClick={onCreate} />
        </div>
      </div>
    </div>
  );
}
// ─── Screen 3 — Dashboard / Remote ───────────────────────────────────────────
function DashboardScreen({
  onNav,
  onAddGroup,
}: {
  onNav: (s: Screen) => void;
  onAddGroup: () => void;
}) {
  const [temp, setTemp] = useState(24);
  const [powered, setPowered] = useState(true);
  const [mode, setMode] = useState<Mode>('Cool');
  const [fan, setFan] = useState<FanSpeed>('Auto');
  const [swing, setSwing] = useState(false);
  const [eco, setEco] = useState(false);
  const [sheet, setSheet] = useState<'mode' | 'fan' | null>(null);
  const [groupsOpen, setGroupsOpen] = useState(false);
  const [floorsOpen, setFloorsOpen] = useState(false);
  const [floor1Open, setFloor1Open] = useState(false);
  const [selGroups, setSelGroups] = useState<string[]>([]);
  const [selACs, setSelACs] = useState<string[]>([]);
  const [groups, setGroups] = useState(['G1', 'G2', 'G3']);
  const [deleteGroup, setDeleteGroup] = useState<string | null>(null);
  const acList = ['Living Room AC', 'Bedroom AC', 'Hall AC'];
  const minT = 16,
    maxT = 32;

  const toggleG = (g: string) =>
    setSelGroups((p) => (p.includes(g) ? p.filter((x) => x !== g) : [...p, g]));
  const confirmDeleteGroup = () => {
    setGroups((gs) => gs.filter((g) => g !== deleteGroup));
    setSelGroups((s) => s.filter((g) => g !== deleteGroup));
    setDeleteGroup(null);
  };
  const toggleAC = (a: string) =>
    setSelACs((p) => (p.includes(a) ? p.filter((x) => x !== a) : [...p, a]));
  const selAll = () =>
    setSelACs((p) => (p.length === acList.length ? [] : [...acList]));
  const clearAll = () => {
    setSelGroups([]);
    setSelACs([]);
  };

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <div className="flex items-center h-14 px-4 border-b border-black/10 bg-card shrink-0 gap-2">
        <button>
          <Menu size={22} strokeWidth={1.75} />
        </button>
        <span className="flex-1 font-medium text-[16px]">Smart AC Remote</span>
        <button>
          <Bell size={22} strokeWidth={1.75} />
        </button>
      </div>

      <div className="flex-1 overflow-y-auto bg-background">
        {/* Temp controller */}
        <div className="px-4 pt-5 pb-2 flex flex-col items-center gap-4">
          {/* Temperature display card */}
          <div
            className="w-full rounded-2xl bg-card border border-black/8 px-6 py-5 flex flex-col items-center gap-1"
            style={{ boxShadow: '0 2px 12px rgba(0,0,0,0.06)' }}
          >
            <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-widest mb-1">
              Set Temperature
            </span>
            <div className="flex items-start leading-none">
              <span
                className="font-bold text-foreground"
                style={{ fontSize: 72, letterSpacing: -2 }}
              >
                {temp}
              </span>
              <span
                className="font-medium text-muted-foreground mt-4 ml-1"
                style={{ fontSize: 24 }}
              >
                °C
              </span>
            </div>
            {/* Progress bar */}
            <div className="w-full mt-3 h-1 rounded-full bg-black/8 overflow-hidden">
              <div
                className="h-full rounded-full bg-foreground transition-all duration-200"
                style={{ width: `${((temp - minT) / (maxT - minT)) * 100}%` }}
              />
            </div>
            <div className="flex justify-between w-full mt-1">
              <span className="text-[10px] text-muted-foreground">
                {minT}°C
              </span>
              <span className="text-[10px] text-muted-foreground">
                {maxT}°C
              </span>
            </div>
          </div>

          {/* Controls row */}
          <div className="flex items-center justify-between w-full">
            <button
              onClick={() => setTemp((t) => Math.max(minT, t - 1))}
              className="w-[72px] h-[52px] rounded-2xl border-2 border-black/15 bg-card flex items-center justify-center font-light text-3xl"
              style={{ boxShadow: '0 1px 6px rgba(0,0,0,0.06)' }}
            >
              −
            </button>

            <button
              onClick={() => setPowered((p) => !p)}
              className={`w-[58px] h-[58px] rounded-2xl border-2 flex items-center justify-center transition-all ${
                powered
                  ? 'bg-foreground border-foreground text-white'
                  : 'border-black/20 bg-card text-muted-foreground'
              }`}
              style={{
                boxShadow: powered
                  ? '0 4px 14px rgba(0,0,0,0.2)'
                  : '0 1px 6px rgba(0,0,0,0.06)',
              }}
            >
              <Power size={22} />
            </button>

            <button
              onClick={() => setTemp((t) => Math.min(maxT, t + 1))}
              className="w-[72px] h-[52px] rounded-2xl border-2 border-black/15 bg-card flex items-center justify-center font-light text-3xl"
              style={{ boxShadow: '0 1px 6px rgba(0,0,0,0.06)' }}
            >
              +
            </button>
          </div>

          {/* Room stats */}
          <div className="flex items-center gap-6">
            <div className="flex flex-col items-center gap-0.5">
              <span className="flex items-center gap-1 text-[11px] text-muted-foreground">
                <Thermometer size={12} />
                Room Temp
              </span>
              <span className="font-medium text-[14px]">24°C</span>
            </div>
            <div className="w-px h-8 bg-black/12" />
            <div className="flex flex-col items-center gap-0.5">
              <span className="flex items-center gap-1 text-[11px] text-muted-foreground">
                <Droplets size={12} />
                Humidity
              </span>
              <span className="font-medium text-[14px]">62%</span>
            </div>
          </div>
        </div>

        {/* Control cards */}
        <div className="px-4 grid grid-cols-2 gap-3 pb-4">
          <Card className="flex flex-col gap-2">
            <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-[0.5px]">
              Mode
            </span>
            <button
              onClick={() => setSheet('mode')}
              className="flex items-center justify-between"
            >
              <span className="font-medium text-[16px]">{mode}</span>
              <ChevronDown size={16} />
            </button>
          </Card>
          <Card className="flex flex-col gap-2">
            <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-[0.5px]">
              Fan Speed
            </span>
            <button
              onClick={() => setSheet('fan')}
              className="flex items-center justify-between"
            >
              <span className="font-medium text-[16px]">{fan}</span>
              <ChevronDown size={16} />
            </button>
          </Card>
          <Card className="flex items-center justify-between">
            <span className="font-medium text-[16px]">Swing</span>
            <Toggle on={swing} onToggle={() => setSwing((s) => !s)} />
          </Card>
          <Card className="flex items-center justify-between">
            <span className="font-medium text-[16px]">Eco Mode</span>
            <Toggle on={eco} onToggle={() => setEco((e) => !e)} />
          </Card>
        </div>

        {/* Filter section */}
        <div className="px-4 pb-6">
          <p className="text-[11px] font-bold uppercase tracking-[1.5px] text-muted-foreground mb-3">
            Filter AC Devices
          </p>

          {/* Groups */}
          <Card className="mb-3 !p-0 overflow-hidden">
            <button
              onClick={() => setGroupsOpen((o) => !o)}
              className="w-full flex items-center justify-between px-4 py-3.5"
            >
              <span className="font-medium text-[16px]">Groups</span>
              <ChevronDown
                size={16}
                className={`transition-transform ${
                  groupsOpen ? 'rotate-180' : ''
                }`}
              />
            </button>
            {groupsOpen && (
              <div className="border-t border-black/10 px-4 pt-3 pb-3 flex flex-col gap-2.5">
                {groups.map((g) => (
                  <div key={g} className="flex items-center gap-3 text-[14px]">
                    <Checkbox
                      checked={selGroups.includes(g)}
                      onToggle={() => toggleG(g)}
                    />
                    <span className="flex-1">{g}</span>
                    <button
                      onClick={() => setDeleteGroup(g)}
                      className="text-muted-foreground hover:text-foreground"
                    >
                      <X size={14} />
                    </button>
                  </div>
                ))}
                <button
                  onClick={onAddGroup}
                  className="mt-1 flex items-center gap-2 text-[12px] font-medium border border-dashed border-black/30 rounded-xl px-3 py-2 text-muted-foreground"
                >
                  <Plus size={14} /> Add Group
                </button>
              </div>
            )}
          </Card>

          {/* Floors */}
          <Card className="mb-3 !p-0 overflow-hidden">
            <button
              onClick={() => setFloorsOpen((o) => !o)}
              className="w-full flex items-center justify-between px-4 py-3.5"
            >
              <span className="font-medium text-[16px]">Floors</span>
              <ChevronDown
                size={16}
                className={`transition-transform ${
                  floorsOpen ? 'rotate-180' : ''
                }`}
              />
            </button>
            {floorsOpen && (
              <div className="border-t border-black/10 px-4 pt-3 pb-3 flex flex-col gap-2.5">
                {['Floor 1', 'Floor 2', 'Floor 3'].map((f) => (
                  <div key={f}>
                    <div className="flex items-center gap-3 text-[14px]">
                      <Checkbox
                        checked={floor1Open && f === 'Floor 1'}
                        onToggle={() =>
                          f === 'Floor 1' && setFloor1Open((o) => !o)
                        }
                      />
                      <span className="flex-1 font-medium">{f}</span>
                      {f === 'Floor 1' && (
                        <ChevronDown
                          size={14}
                          className={`transition-transform ${
                            floor1Open ? 'rotate-180' : ''
                          }`}
                          onClick={() => setFloor1Open((o) => !o)}
                        />
                      )}
                    </div>
                    {floor1Open && f === 'Floor 1' && (
                      <div className="ml-9 mt-2.5 flex flex-col gap-2.5 border-l-2 border-black/10 pl-3">
                        <label className="flex items-center gap-3 text-[14px] cursor-pointer">
                          <Checkbox
                            checked={selACs.length === acList.length}
                            onToggle={selAll}
                          />
                          <span className="font-medium">Select All ACs</span>
                        </label>
                        {acList.map((ac) => (
                          <label
                            key={ac}
                            className="flex items-center gap-3 text-[14px] cursor-pointer"
                          >
                            <Checkbox
                              checked={selACs.includes(ac)}
                              onToggle={() => toggleAC(ac)}
                            />
                            {ac}
                          </label>
                        ))}
                      </div>
                    )}
                  </div>
                ))}
              </div>
            )}
          </Card>

          {(selGroups.length > 0 || selACs.length > 0) && (
            <Card className="flex items-center justify-between">
              <div>
                <p className="text-[11px] text-muted-foreground">AC Selected</p>
                <p className="font-bold text-[16px]">
                  {selACs.length + selGroups.length * 2} Devices
                </p>
              </div>
              <button
                onClick={clearAll}
                className="text-[12px] border border-black/25 rounded-xl px-3 py-2 font-medium"
              >
                Remove Selection
              </button>
            </Card>
          )}
        </div>
      </div>

      <BottomNav active="dashboard" onNav={onNav} />

      {/* Delete group confirmation */}
      {deleteGroup && (
        <div className="absolute inset-0 bg-black/40 flex items-end justify-center z-50">
          <div className="bg-card w-full rounded-t-3xl p-6 flex flex-col gap-4">
            <p className="font-medium text-[16px] text-center">
              Delete "{deleteGroup}"?
            </p>
            <p className="text-[13px] text-muted-foreground text-center">
              This group will be permanently removed.
            </p>
            <div className="flex gap-3">
              <button
                onClick={() => setDeleteGroup(null)}
                className="flex-1 h-11 rounded-xl border-2 border-black/20 text-[14px] font-medium"
              >
                Cancel
              </button>
              <button
                onClick={confirmDeleteGroup}
                className="flex-1 h-11 rounded-xl bg-foreground text-white text-[14px] font-medium"
              >
                Delete
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Bottom sheets */}
      {sheet && (
        <div
          className="absolute inset-0 bg-black/40 flex flex-col justify-end"
          onClick={() => setSheet(null)}
        >
          <div
            className="bg-card rounded-t-2xl p-6"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="w-10 h-1 bg-black/20 rounded-full mx-auto mb-5" />
            <h3 className="font-medium text-[22px] mb-4">
              {sheet === 'mode' ? 'Select Mode' : 'Fan Speed'}
            </h3>
            {(sheet === 'mode'
              ? (['Cool', 'Heat', 'Fan', 'Dry', 'Auto'] as Mode[])
              : (['Auto', 'Low', 'Medium', 'High'] as FanSpeed[])
            ).map((opt) => {
              const sel = sheet === 'mode' ? mode === opt : fan === opt;
              return (
                <button
                  key={opt}
                  onClick={() => {
                    sheet === 'mode'
                      ? setMode(opt as Mode)
                      : setFan(opt as FanSpeed);
                    setSheet(null);
                  }}
                  className={`w-full flex items-center justify-between px-4 py-3.5 rounded-xl text-[16px] font-medium ${
                    sel ? 'bg-foreground text-white' : 'hover:bg-muted'
                  }`}
                >
                  {opt}
                  {sel && <Check size={16} strokeWidth={2.5} />}
                </button>
              );
            })}
          </div>
        </div>
      )}
    </div>
  );
}

// ─── Screen 3A — Add Group ───────────────────────────────────────────────────
function AddGroupScreen({
  onBack,
  onSave,
}: {
  onBack: () => void;
  onSave: () => void;
}) {
  const [expanded, setExpanded] = useState<string | null>(null);
  const [selected, setSelected] = useState<string[]>([]);
  const floors = [
    { name: 'Ground Floor', acs: ['Living Room AC', 'Reception AC'] },
    { name: 'Floor 1', acs: ['Conference A AC', 'Server Room AC'] },
    { name: 'Floor 2', acs: ['Director Cabin AC'] },
  ];
  const toggleAC = (a: string) =>
    setSelected((p) => (p.includes(a) ? p.filter((x) => x !== a) : [...p, a]));
  const selAll = (acs: string[]) => {
    const all = acs.every((a) => selected.includes(a));
    setSelected((p) =>
      all ? p.filter((a) => !acs.includes(a)) : [...new Set([...p, ...acs])]
    );
  };
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Add Group" showBack onBack={onBack} />
      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-4">
        <WireInput label="Group Name" />
        <p className="text-[11px] font-bold uppercase tracking-[1.5px] text-muted-foreground">
          Select ACs
        </p>
        {initFloors.map(({ name, acs }) => (
          <Card key={name} className="!p-0 overflow-hidden">
            <button
              onClick={() => setExpanded((e) => (e === name ? null : name))}
              className="w-full flex items-center justify-between px-4 py-3.5"
            >
              <span className="font-medium text-[16px]">{name}</span>
              <ChevronDown
                size={16}
                className={`transition-transform ${
                  expanded === name ? 'rotate-180' : ''
                }`}
              />
            </button>
            {expanded === name && (
              <div className="border-t border-black/10 px-4 pt-3 pb-3 flex flex-col gap-2.5">
                <label className="flex items-center gap-3 text-[14px] cursor-pointer">
                  <Checkbox
                    checked={acs.every((a) => selected.includes(a))}
                    onToggle={() => selAll(acs)}
                  />
                  <span className="font-medium">Select All ACs</span>
                </label>
                {acs.map((ac) => (
                  <label
                    key={ac}
                    className="flex items-center gap-3 text-[14px] cursor-pointer"
                  >
                    <Checkbox
                      checked={selected.includes(ac)}
                      onToggle={() => toggleAC(ac)}
                    />
                    {ac}
                  </label>
                ))}
              </div>
            )}
          </Card>
        ))}
        {selected.length > 0 && (
          <Card className="flex items-center justify-between">
            <div>
              <p className="text-[11px] text-muted-foreground">ACs Selected</p>
              <p className="font-bold text-[16px]">{selected.length} Devices</p>
            </div>
          </Card>
        )}
        <PrimaryBtn label="Save Group" onClick={onSave} />
      </div>
    </div>
  );
}

// ─── Screen 4 — Floor ────────────────────────────────────────────────────────
const initFloors = [
  { name: 'Ground Floor', acs: 12, active: 9, idle: 3, temp: 23, humidity: 58 },
  { name: 'Floor 1', acs: 16, active: 13, idle: 3, temp: 22, humidity: 61 },
  { name: 'Floor 2', acs: 9, active: 6, idle: 3, temp: 25, humidity: 54 },
];

function FloorScreen({
  onNav,
  onFloor,
  onAddFloor,
}: {
  onNav: (s: Screen) => void;
  onFloor: (name: string) => void;
  onAddFloor: () => void;
}) {
  const [floors, setFloors] = useState(initFloors);
  const [confirmDelete, setConfirmDelete] = useState<string | null>(null);

  const totalACs = floors.reduce((s, f) => s + f.acs, 0);
  const totalActive = floors.reduce((s, f) => s + f.active, 0);
  const totalIdle = floors.reduce((s, f) => s + f.idle, 0);
  const avgTemp = floors.length
    ? Math.round(floors.reduce((s, f) => s + f.temp, 0) / floors.length)
    : 0;

  const doDelete = () => {
    setFloors((p) => p.filter((f) => f.name !== confirmDelete));
    setConfirmDelete(null);
  };

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <TopBar
        title="Floor"
        showBack
        onBack={() => onNav('dashboard')}
        rightAction={
          <button onClick={onAddFloor}>
            <Plus size={22} />
          </button>
        }
      />

      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-5">
        {/* Search */}
        <div className="flex items-center gap-2 border border-black/20 rounded-xl px-3 h-11 bg-card">
          <Search size={16} className="text-muted-foreground" />
          <span className="text-[14px] text-muted-foreground">
            Search Floor...
          </span>
        </div>

        {/* Summary — 2×2 grid */}
        <div className="grid grid-cols-2 gap-3">
          {[
            { label: 'Total ACs', value: String(totalACs) },
            { label: 'Active', value: String(totalActive) },
            { label: 'Idle', value: String(totalIdle) },
            { label: 'Avg Temp', value: `${avgTemp}°C` },
          ].map(({ label, value }) => (
            <Card key={label} className="flex flex-col gap-1 py-4">
              <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-[0.5px]">
                {label}
              </span>
              <span className="font-medium text-[30px] leading-tight">
                {value}
              </span>
            </Card>
          ))}
        </div>

        {/* Floor list */}
        <div className="flex flex-col gap-3">
          {floors.map((f) => (
            <Card key={f.name} className="flex flex-col gap-3">
              <div className="flex items-center justify-between">
                <button
                  className="flex-1 text-left"
                  onClick={() => onFloor(f.name)}
                >
                  <p className="font-medium text-[16px]">{f.name}</p>
                </button>
                <div className="flex items-center gap-2">
                  <button
                    onClick={() => setConfirmDelete(f.name)}
                    className="w-8 h-8 flex items-center justify-center border border-black/20 rounded-lg text-muted-foreground"
                  >
                    <svg
                      width="14"
                      height="14"
                      viewBox="0 0 24 24"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="2"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                    >
                      <polyline points="3 6 5 6 21 6" />
                      <path d="M19 6l-1 14H6L5 6" />
                      <path d="M10 11v6M14 11v6" />
                      <path d="M9 6V4h6v2" />
                    </svg>
                  </button>
                  <button onClick={() => onFloor(f.name)}>
                    <ChevronRight size={20} className="text-muted-foreground" />
                  </button>
                </div>
              </div>

              {/* Pills row */}
              <div className="flex items-center gap-2 flex-wrap">
                <span className="flex items-center gap-1 border border-black/20 rounded-full px-3 py-1 text-[12px] font-medium">
                  {f.active}/{f.acs} ON
                </span>
                <span className="flex items-center gap-1 border border-black/20 rounded-full px-3 py-1 text-[12px] font-medium">
                  <Thermometer size={11} className="text-muted-foreground" />
                  {f.temp}°C
                </span>
                <span className="flex items-center gap-1 border border-black/20 rounded-full px-3 py-1 text-[12px] font-medium">
                  <Droplets size={11} className="text-muted-foreground" />
                  {f.humidity}%
                </span>
              </div>
            </Card>
          ))}
        </div>
      </div>

      <BottomNav active="floor" onNav={onNav} />

      {confirmDelete && (
        <div className="absolute inset-0 bg-black/40 flex items-center justify-center px-8">
          <div className="bg-card rounded-2xl p-6 w-full flex flex-col gap-4">
            <p className="font-medium text-[16px]">Delete Floor</p>
            <p className="text-[14px] text-muted-foreground">
              Remove <strong>{confirmDelete}</strong> and all its data?
            </p>
            <div className="flex gap-3">
              <button
                onClick={() => setConfirmDelete(null)}
                className="flex-1 h-11 border border-black/25 rounded-xl text-[12px] font-medium uppercase tracking-[0.5px]"
              >
                Cancel
              </button>
              <button
                onClick={doDelete}
                className="flex-1 h-11 bg-foreground text-white rounded-xl text-[12px] font-medium uppercase tracking-[0.5px]"
              >
                Delete
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

// ─── Screen 5 — Building Stats ────────────────────────────────────────────────
const BS_ACCENT = '#2D9EF0';
const BS_TEAL = '#06B6D4';
const BS_PURPLE = '#8B5CF6';
const BS_AMBER = '#F59E0B';
const BS_GREEN = '#10B981';
const BS_RED = '#EF4444';
const BS_NAVY = '#1E2A3A';
const BS_MUTED = '#64748B';
const BS_BG = '#F0F5FA';
const BS_CARD = 'white';
const BS_SHADOW = '0 2px 16px rgba(30,42,58,0.08)';
const BS_PIE_COLS = [BS_ACCENT, BS_TEAL, BS_PURPLE];

const BS_AREA_7D = [
  { d: 'Mon', v: 22.1 },
  { d: 'Tue', v: 26.4 },
  { d: 'Wed', v: 19.8 },
  { d: 'Thu', v: 28.3 },
  { d: 'Fri', v: 31.0 },
  { d: 'Sat', v: 14.5 },
  { d: 'Sun', v: 42.6 },
];
const BS_AREA_TODAY = [
  { d: '8am', v: 4.2 },
  { d: '10am', v: 7.1 },
  { d: '12pm', v: 11.4 },
  { d: '2pm', v: 9.8 },
  { d: '4pm', v: 13.2 },
  { d: '6pm', v: 8.9 },
  { d: 'Now', v: 5.4 },
];
const BS_AREA_30D = [
  { d: 'W1', v: 142 },
  { d: 'W2', v: 168 },
  { d: 'W3', v: 131 },
  { d: 'W4', v: 189 },
];
const BS_PIE = [
  { name: 'Ground Floor', value: 8.5, acs: 12, active: 9 },
  { name: 'Floor 1', value: 9.2, acs: 16, active: 13 },
  { name: 'Floor 2', value: 10.9, acs: 9, active: 6 },
];
const BS_PIE_TOTAL = BS_PIE.reduce((s, d) => s + d.value, 0);
const BS_TOP_ACS = [
  { name: 'Server Room AC', floor: 'Floor 1', kwh: 8.4, on: true },
  { name: 'Conference A AC', floor: 'Floor 1', kwh: 6.2, on: true },
  { name: 'Living Room AC', floor: 'Ground', kwh: 5.9, on: false },
  { name: 'Director Cabin AC', floor: 'Floor 2', kwh: 4.7, on: true },
  { name: 'Reception AC', floor: 'Ground', kwh: 3.8, on: false },
];
const BS_HEATMAP = [
  1, 0, 0, 0, 1, 2, 4, 6, 7, 8, 9, 10, 10, 9, 10, 8, 7, 6, 5, 4, 3, 2, 1, 1,
];
const BS_WEEK_CMP = [
  { d: 'Mon', cur: 22.1, prev: 18.4 },
  { d: 'Tue', cur: 26.4, prev: 24.1 },
  { d: 'Wed', cur: 19.8, prev: 22.0 },
  { d: 'Thu', cur: 28.3, prev: 21.5 },
  { d: 'Fri', cur: 31.0, prev: 28.8 },
  { d: 'Sat', cur: 14.5, prev: 12.0 },
  { d: 'Sun', cur: 42.6, prev: 38.2 },
];
const BS_INSIGHTS = [
  { icon: '⚠️', text: 'Floor 2 used 28% more than usual' },
  { icon: '🕒', text: 'Peak usage was 2–4 PM' },
  { icon: '✅', text: 'Eco mode saved ~6.2 kWh this week' },
  { icon: '🔻', text: 'AC-204 idle 5 days — consider off' },
];

type BSRange = 'Today' | '7D' | '30D';

function BuildingStatsScreen({ onNav }: { onNav: (s: Screen) => void }) {
  const [range, setRange] = useState<BSRange>('7D');

  const areaData =
    range === 'Today'
      ? BS_AREA_TODAY
      : range === '30D'
      ? BS_AREA_30D
      : BS_AREA_7D;
  const areaSubtitle =
    range === 'Today'
      ? 'Today · hourly kWh'
      : range === '30D'
      ? 'Last 30 Days · weekly kWh'
      : 'Last 7 Days · daily kWh';

  const kpiCards = [
    {
      label: 'Total Power',
      value: range === 'Today' ? '42.6' : range === '7D' ? '184.7' : '629.4',
      unit: 'kWh',
      trend: null,
      up: false,
      color: BS_ACCENT,
    },
    {
      label: 'Active ACs',
      value: '28',
      sub: '/ 37 running',
      trend: null,
      color: BS_GREEN,
    },
  ];

  return (
    <div className="flex flex-col flex-1 min-h-0" style={{ background: BS_BG }}>
      {/* Top App Bar */}
      <div className="shrink-0 px-4 pt-4 pb-2" style={{ background: BS_BG }}>
        <div className="flex items-start justify-between mb-3">
          <div>
            <p className="font-semibold text-[20px]" style={{ color: BS_NAVY }}>
              Building Stats
            </p>
          </div>
          <button>
            <Bell size={20} strokeWidth={1.75} color={BS_MUTED} />
          </button>
        </div>

        {/* Date Range Segmented Control */}
        <div
          className="flex rounded-2xl p-1 gap-1"
          style={{ background: '#E2EAF4' }}
        >
          {(['Today', '7D', '30D'] as BSRange[]).map((r) => (
            <button
              key={r}
              onClick={() => setRange(r)}
              className="flex-1 py-1.5 rounded-xl text-[13px] font-semibold transition-all"
              style={{
                background: range === r ? 'white' : 'transparent',
                color: range === r ? BS_ACCENT : BS_MUTED,
                boxShadow: range === r ? '0 1px 6px rgba(0,0,0,0.1)' : 'none',
              }}
            >
              {r}
            </button>
          ))}
        </div>
      </div>

      <div className="flex-1 overflow-y-auto px-4 pb-6 flex flex-col gap-4 pt-3">
        {/* Hero KPI row */}
        <div className="flex gap-3">
          {kpiCards.map((c) => (
            <div
              key={c.label}
              className="flex-1 rounded-2xl p-3.5 flex flex-col gap-1.5"
              style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
            >
              <div className="flex items-center justify-between">
                <span
                  className="text-[11px] font-medium uppercase tracking-wide"
                  style={{ color: BS_MUTED }}
                >
                  {c.label}
                </span>
                {c.trend && (
                  <span
                    className="text-[10px] font-bold px-1.5 py-0.5 rounded-full"
                    style={{
                      background: c.up ? '#DCFCE7' : '#FEF3C7',
                      color: c.up ? BS_GREEN : BS_AMBER,
                    }}
                  >
                    {c.trend}
                  </span>
                )}
              </div>
              <div className="flex items-end gap-1">
                <span
                  className="font-bold leading-none"
                  style={{ fontSize: 24, color: c.color }}
                >
                  {c.value}
                </span>
                {c.unit && (
                  <span
                    className="text-[11px] mb-0.5"
                    style={{ color: BS_MUTED }}
                  >
                    {c.unit}
                  </span>
                )}
              </div>
              {c.sub && (
                <p className="text-[10px]" style={{ color: BS_MUTED }}>
                  {c.sub}
                </p>
              )}
            </div>
          ))}
        </div>

        {/* Insights Strip */}
        <div>
          <p
            className="text-[11px] font-semibold uppercase tracking-wide mb-2"
            style={{ color: BS_MUTED }}
          >
            Insights
          </p>
          <div
            className="flex gap-2 overflow-x-auto pb-1"
            style={{ scrollbarWidth: 'none' }}
          >
            {BS_INSIGHTS.map((ins, i) => (
              <div
                key={i}
                className="shrink-0 flex items-center gap-2 px-3 py-2 rounded-2xl"
                style={{
                  background: BS_CARD,
                  boxShadow: BS_SHADOW,
                  maxWidth: 180,
                }}
              >
                <span className="text-[14px]">{ins.icon}</span>
                <p
                  className="text-[11px] leading-tight"
                  style={{ color: BS_NAVY }}
                >
                  {ins.text}
                </p>
              </div>
            ))}
          </div>
        </div>

        {/* Area Chart — Power Trend */}
        <div
          className="rounded-2xl p-4"
          style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
        >
          <p className="font-semibold text-[14px]" style={{ color: BS_NAVY }}>
            Power Consumption Trend
          </p>
          <p className="text-[11px] mt-0.5 mb-3" style={{ color: BS_MUTED }}>
            {areaSubtitle}
          </p>
          <ResponsiveContainer width="100%" height={110}>
            <AreaChart
              data={areaData}
              margin={{ top: 6, right: 4, left: -28, bottom: 0 }}
            >
              <defs>
                <linearGradient id="bsAreaGrad" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stopColor={BS_ACCENT} stopOpacity={0.3} />
                  <stop offset="100%" stopColor={BS_ACCENT} stopOpacity={0} />
                </linearGradient>
              </defs>
              <XAxis
                dataKey="d"
                tick={{ fontSize: 9, fill: BS_MUTED }}
                axisLine={false}
                tickLine={false}
              />
              <YAxis
                tick={{ fontSize: 9, fill: BS_MUTED }}
                axisLine={false}
                tickLine={false}
              />
              <Tooltip
                contentStyle={{
                  borderRadius: 10,
                  border: 'none',
                  boxShadow: '0 4px 16px rgba(0,0,0,0.12)',
                  fontSize: 11,
                }}
                formatter={(v: number) => [`${v} kWh`, 'Power']}
              />
              <Area
                type="monotone"
                dataKey="v"
                stroke={BS_ACCENT}
                strokeWidth={2.5}
                fill="url(#bsAreaGrad)"
                dot={{ r: 3, fill: 'white', stroke: BS_ACCENT, strokeWidth: 2 }}
                activeDot={{ r: 5, fill: BS_ACCENT, strokeWidth: 0 }}
              />
            </AreaChart>
          </ResponsiveContainer>
        </div>

        {/* Donut — Power by Floor */}
        <div
          className="rounded-2xl p-4"
          style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
        >
          <p className="font-semibold text-[14px]" style={{ color: BS_NAVY }}>
            Power by Floor
          </p>
          <p className="text-[11px] mt-0.5 mb-3" style={{ color: BS_MUTED }}>
            Share of total building usage
          </p>
          <div className="flex items-center gap-4">
            <div
              className="relative shrink-0"
              style={{ width: 108, height: 108 }}
            >
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={BS_PIE}
                    cx="50%"
                    cy="50%"
                    innerRadius={30}
                    outerRadius={50}
                    dataKey="value"
                    strokeWidth={2}
                    stroke={BS_BG}
                  >
                    {BS_PIE.map((_, i) => (
                      <Cell key={i} fill={BS_PIE_COLS[i]} />
                    ))}
                  </Pie>
                </PieChart>
              </ResponsiveContainer>
              <div className="absolute inset-0 flex flex-col items-center justify-center pointer-events-none">
                <p
                  className="font-bold text-[14px] leading-none"
                  style={{ color: BS_NAVY }}
                >
                  {BS_PIE_TOTAL.toFixed(1)}
                </p>
                <p className="text-[9px] mt-0.5" style={{ color: BS_MUTED }}>
                  kWh
                </p>
              </div>
            </div>
            <div className="flex flex-col gap-2 flex-1">
              {BS_PIE.map((d, i) => (
                <div key={d.name}>
                  <div className="flex items-center justify-between mb-1">
                    <div className="flex items-center gap-1.5">
                      <div
                        className="w-2 h-2 rounded-full"
                        style={{ background: BS_PIE_COLS[i] }}
                      />
                      <span
                        className="text-[11px] font-medium"
                        style={{ color: BS_NAVY }}
                      >
                        {d.name}
                      </span>
                    </div>
                    <span
                      className="text-[11px] font-bold"
                      style={{ color: BS_PIE_COLS[i] }}
                    >
                      {d.value} kWh
                    </span>
                  </div>
                  <div
                    className="h-1.5 rounded-full overflow-hidden"
                    style={{ background: '#F1F5F9' }}
                  >
                    <div
                      className="h-full rounded-full"
                      style={{
                        width: `${(d.value / BS_PIE_TOTAL) * 100}%`,
                        background: BS_PIE_COLS[i],
                      }}
                    />
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>

        {/* Heatmap — Usage by Hour */}
        <div
          className="rounded-2xl p-4"
          style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
        >
          <p className="font-semibold text-[14px]" style={{ color: BS_NAVY }}>
            Usage by Time of Day
          </p>
          <p className="text-[11px] mt-0.5 mb-3" style={{ color: BS_MUTED }}>
            Hourly intensity — darker = higher usage
          </p>
          <div className="flex gap-0.5">
            {BS_HEATMAP.map((val, i) => {
              const intensity = val / 10;
              return (
                <div
                  key={i}
                  className="flex-1 rounded-sm"
                  style={{
                    height: 28,
                    background: `rgba(45,158,240,${0.05 + intensity * 0.85})`,
                  }}
                />
              );
            })}
          </div>
          <div className="flex justify-between mt-1.5">
            <span className="text-[9px]" style={{ color: BS_MUTED }}>
              12am
            </span>
            <span className="text-[9px]" style={{ color: BS_MUTED }}>
              6am
            </span>
            <span className="text-[9px]" style={{ color: BS_MUTED }}>
              12pm
            </span>
            <span className="text-[9px]" style={{ color: BS_MUTED }}>
              6pm
            </span>
            <span className="text-[9px]" style={{ color: BS_MUTED }}>
              11pm
            </span>
          </div>
        </div>

        {/* Week vs Last Week */}
        <div
          className="rounded-2xl p-4"
          style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
        >
          <div className="flex items-start justify-between mb-3">
            <div>
              <p
                className="font-semibold text-[14px]"
                style={{ color: BS_NAVY }}
              >
                This Week vs Last Week
              </p>
              <p className="text-[11px]" style={{ color: BS_MUTED }}>
                Daily kWh comparison
              </p>
            </div>
            <div className="flex items-center gap-3">
              <div className="flex items-center gap-1">
                <div
                  className="w-2 h-2 rounded-full"
                  style={{ background: BS_ACCENT }}
                />
                <span className="text-[10px]" style={{ color: BS_MUTED }}>
                  This
                </span>
              </div>
              <div className="flex items-center gap-1">
                <div
                  className="w-2 h-2 rounded-full"
                  style={{ background: '#CBD5E1' }}
                />
                <span className="text-[10px]" style={{ color: BS_MUTED }}>
                  Last
                </span>
              </div>
            </div>
          </div>
          <ResponsiveContainer width="100%" height={90}>
            <BarChart
              data={BS_WEEK_CMP}
              margin={{ top: 0, right: 0, left: -32, bottom: 0 }}
              barSize={9}
              barGap={2}
            >
              <XAxis
                dataKey="d"
                tick={{ fontSize: 9, fill: BS_MUTED }}
                axisLine={false}
                tickLine={false}
              />
              <YAxis
                tick={{ fontSize: 9, fill: BS_MUTED }}
                axisLine={false}
                tickLine={false}
              />
              <Tooltip
                contentStyle={{
                  borderRadius: 10,
                  border: 'none',
                  boxShadow: '0 4px 16px rgba(0,0,0,0.12)',
                  fontSize: 11,
                }}
              />
              <Bar dataKey="prev" fill="#CBD5E1" radius={[3, 3, 0, 0]} />
              <Bar dataKey="cur" fill={BS_ACCENT} radius={[3, 3, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>

        {/* Floor Breakdown Table */}
        <div
          className="rounded-2xl overflow-hidden"
          style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
        >
          <div className="px-4 pt-4 pb-2">
            <p className="font-semibold text-[14px]" style={{ color: BS_NAVY }}>
              Floor Breakdown
            </p>
            <p className="text-[11px]" style={{ color: BS_MUTED }}>
              Per-floor power & AC status
            </p>
          </div>
          {/* Header row */}
          <div
            className="flex items-center px-4 py-1.5"
            style={{ background: '#F8FAFC' }}
          >
            <span
              className="flex-1 text-[10px] font-semibold uppercase tracking-wide"
              style={{ color: BS_MUTED }}
            >
              Floor
            </span>
            <span
              className="w-12 text-center text-[10px] font-semibold uppercase tracking-wide"
              style={{ color: BS_MUTED }}
            >
              ACs
            </span>
            <span
              className="w-14 text-right text-[10px] font-semibold uppercase tracking-wide"
              style={{ color: BS_MUTED }}
            >
              kWh
            </span>
            <span
              className="w-10 text-right text-[10px] font-semibold uppercase tracking-wide"
              style={{ color: BS_MUTED }}
            >
              %
            </span>
          </div>
          {BS_PIE.map((f, i) => {
            const pct = Math.round((f.value / BS_PIE_TOTAL) * 100);
            return (
              <div
                key={f.name}
                className="px-4 py-2.5"
                style={{ borderTop: '1px solid #F1F5F9' }}
              >
                <div className="flex items-center mb-1.5">
                  <div className="flex items-center gap-2 flex-1">
                    <div
                      className="w-2 h-2 rounded-full shrink-0"
                      style={{ background: BS_PIE_COLS[i] }}
                    />
                    <span
                      className="text-[13px] font-medium"
                      style={{ color: BS_NAVY }}
                    >
                      {f.name}
                    </span>
                    {f.active > 0 && (
                      <span
                        className="text-[10px] font-semibold px-1.5 py-0.5 rounded-full"
                        style={{ background: '#DCFCE7', color: BS_GREEN }}
                      >
                        {f.active} on
                      </span>
                    )}
                  </div>
                  <span
                    className="w-12 text-center text-[12px]"
                    style={{ color: BS_MUTED }}
                  >
                    {f.active}/{f.acs}
                  </span>
                  <span
                    className="w-14 text-right text-[13px] font-bold"
                    style={{ color: BS_PIE_COLS[i] }}
                  >
                    {f.value}
                  </span>
                  <span
                    className="w-10 text-right text-[11px]"
                    style={{ color: BS_MUTED }}
                  >
                    {pct}%
                  </span>
                </div>
                <div
                  className="h-1.5 rounded-full overflow-hidden"
                  style={{ background: '#F1F5F9' }}
                >
                  <div
                    className="h-full rounded-full"
                    style={{ width: `${pct}%`, background: BS_PIE_COLS[i] }}
                  />
                </div>
              </div>
            );
          })}
        </div>

        {/* Top 5 Consumers */}
        <div
          className="rounded-2xl overflow-hidden"
          style={{ background: BS_CARD, boxShadow: BS_SHADOW }}
        >
          <div className="px-4 pt-4 pb-2">
            <p className="font-semibold text-[14px]" style={{ color: BS_NAVY }}>
              Top Consumers
            </p>
            <p className="text-[11px]" style={{ color: BS_MUTED }}>
              Highest AC usage this period
            </p>
          </div>
          {BS_TOP_ACS.map((ac, i) => (
            <div
              key={ac.name}
              className="flex items-center gap-3 px-4 py-3"
              style={{ borderTop: '1px solid #F1F5F9' }}
            >
              {/* Rank badge */}
              <div
                className="w-7 h-7 rounded-full flex items-center justify-center shrink-0 font-bold text-[12px]"
                style={{
                  background:
                    i === 0 ? BS_AMBER : i === 1 ? '#E2E8F0' : '#F1F5F9',
                  color: i === 0 ? 'white' : BS_MUTED,
                }}
              >
                {i + 1}
              </div>
              {/* AC icon */}
              <div
                className="w-8 h-8 rounded-xl flex items-center justify-center shrink-0"
                style={{ background: '#EFF6FF' }}
              >
                <svg
                  width="16"
                  height="16"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke={BS_ACCENT}
                  strokeWidth="2"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <rect x="3" y="7" width="18" height="10" rx="2" />
                  <path d="M7 7V5" />
                  <path d="M12 7V5" />
                  <path d="M17 7V5" />
                  <path d="M7 17v2" />
                  <path d="M12 17v2" />
                  <path d="M17 17v2" />
                </svg>
              </div>
              {/* Name + floor + bar */}
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-1.5">
                  <p
                    className="text-[13px] font-semibold truncate"
                    style={{ color: BS_NAVY }}
                  >
                    {ac.name}
                  </p>
                  <div
                    className="w-2 h-2 rounded-full shrink-0"
                    style={{ background: ac.on ? BS_GREEN : '#CBD5E1' }}
                  />
                </div>
                <p className="text-[10px] mb-1" style={{ color: BS_MUTED }}>
                  {ac.floor}
                </p>
                <div
                  className="h-1.5 rounded-full overflow-hidden"
                  style={{ background: '#F1F5F9' }}
                >
                  <div
                    className="h-full rounded-full"
                    style={{
                      width: `${(ac.kwh / BS_TOP_ACS[0].kwh) * 100}%`,
                      background: BS_ACCENT,
                    }}
                  />
                </div>
              </div>
              {/* kWh */}
              <div className="text-right shrink-0 pl-2">
                <p
                  className="font-bold text-[15px]"
                  style={{ color: BS_ACCENT }}
                >
                  {ac.kwh}
                </p>
                <p className="text-[9px]" style={{ color: BS_MUTED }}>
                  kWh
                </p>
              </div>
            </div>
          ))}
        </div>
      </div>

      <BottomNav active="building-stats" onNav={onNav} />
    </div>
  );
}

// ─── Screen 6 — AC Devices ───────────────────────────────────────────────────
const acDevices = [
  {
    name: 'Living Room AC',
    status: 'ON',
    brand: 'Daikin',
    model: 'FTXS35',
    temp: 24,
  },
  {
    name: 'Bedroom AC',
    status: 'OFF',
    brand: 'LG',
    model: 'PS-Q19YNZE',
    temp: 26,
  },
  {
    name: 'Hall AC',
    status: 'ON',
    brand: 'Carrier',
    model: '42QHG018',
    temp: 22,
  },
];

function ACDevicesScreen({
  floorName,
  onBack,
  onRemote,
  onSettings,
  onAdd,
}: {
  floorName: string;
  onBack: () => void;
  onRemote: () => void;
  onSettings: () => void;
  onAdd: () => void;
}) {
  const [devices, setDevices] = useState(acDevices);
  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <TopBar
        title={floorName}
        showBack
        onBack={onBack}
        rightAction={
          <button onClick={onAdd}>
            <Plus size={22} />
          </button>
        }
      />
      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-3">
        <div className="flex items-center gap-2 border border-black/20 rounded-xl px-3 h-11 bg-card">
          <Search size={16} className="text-muted-foreground" />
          <span className="text-[14px] text-muted-foreground">
            Search AC Devices...
          </span>
        </div>
        {devices.map((d) => (
          <Card key={d.name} className="flex flex-col gap-3">
            <div className="flex items-start justify-between">
              <div>
                <p className="font-medium text-[16px]">{d.name}</p>
                <p className="text-[12px] text-muted-foreground mt-0.5">
                  {d.brand} · {d.model}
                </p>
              </div>
              <span
                className={`text-[11px] font-medium border-2 rounded-lg px-2 py-1 shrink-0 tracking-[0.5px] ${
                  d.status === 'ON'
                    ? 'border-black/70'
                    : 'border-black/20 text-muted-foreground'
                }`}
              >
                {d.status}
              </span>
            </div>
            <div className="flex items-center gap-1.5">
              <Thermometer size={13} className="text-muted-foreground" />
              <span className="text-[14px] font-medium">{d.temp}°C</span>
            </div>
            <div className="flex gap-2">
              <button
                onClick={() => setDeleteTarget(d.name)}
                className="h-10 px-3 flex items-center justify-center rounded-xl border-2 border-black/20 text-muted-foreground"
              >
                <X size={15} />
              </button>
              <OutlineBtn
                label="Settings"
                icon={<Settings size={14} />}
                onClick={onSettings}
              />
              <button
                onClick={onRemote}
                className="flex-1 flex items-center justify-center gap-1.5 h-10 bg-foreground text-white rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
              >
                <Radio size={14} /> Remote
              </button>
            </div>
          </Card>
        ))}
      </div>

      {/* Delete confirmation */}
      {deleteTarget && (
        <div className="absolute inset-0 bg-black/40 flex items-end justify-center z-50">
          <div className="bg-card w-full rounded-t-3xl p-6 flex flex-col gap-4">
            <p className="font-medium text-[16px] text-center">
              Remove "{deleteTarget}"?
            </p>
            <p className="text-[13px] text-muted-foreground text-center">
              This AC will be removed from this floor.
            </p>
            <div className="flex gap-3">
              <button
                onClick={() => setDeleteTarget(null)}
                className="flex-1 h-11 rounded-xl border-2 border-black/20 text-[14px] font-medium"
              >
                Cancel
              </button>
              <button
                onClick={() => {
                  setDevices((ds) => ds.filter((d) => d.name !== deleteTarget));
                  setDeleteTarget(null);
                }}
                className="flex-1 h-11 rounded-xl bg-foreground text-white text-[14px] font-medium"
              >
                Delete
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

// ─── Screen 7 — Add Floor ────────────────────────────────────────────────────
function AddFloorScreen({
  onBack,
  onSave,
}: {
  onBack: () => void;
  onSave: () => void;
}) {
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Add Floor" showBack onBack={onBack} />
      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-8 flex flex-col gap-5">
        <WireInput label="Floor Name" />
        <div className="pt-2">
          <PrimaryBtn label="Save Floor" onClick={onSave} />
        </div>
      </div>
    </div>
  );
}

// ─── Screen 8 — Add AC ───────────────────────────────────────────────────────
function AddACScreen({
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
        <DropdownInput label="Assign Floor" placeholder="Select Floor" />
        <DropdownInput label="Assign Room" placeholder="Select Room" />
        <div className="pt-2">
          <PrimaryBtn label="Add Device" onClick={onSave} />
        </div>
      </div>
    </div>
  );
}

// ─── Screen 9 — AC Settings ──────────────────────────────────────────────────
function ACSettingsScreen({ onBack }: { onBack: () => void }) {
  const [swing, setSwing] = useState(true);
  const [eco, setEco] = useState(false);
  const rows = [
    { label: 'Device Name', value: 'Living Room AC' },
    { label: 'Brand', value: 'Daikin' },
    { label: 'Model', value: 'FTXS35' },
    { label: 'Room', value: 'Living Room (G-01)' },
    { label: 'Current Temperature', value: '24°C' },
    { label: 'Mode', value: 'Cool' },
    { label: 'Fan Speed', value: 'Auto' },
  ];
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="AC Settings" showBack onBack={onBack} />
      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-3">
        <Card className="!p-0 overflow-hidden divide-y divide-black/8">
          {rows.map((r) => (
            <div
              key={r.label}
              className="flex items-center justify-between px-4 py-3.5"
            >
              <span className="text-[12px] text-muted-foreground font-medium">
                {r.label}
              </span>
              <span className="text-[14px] font-medium">{r.value}</span>
            </div>
          ))}
          <div className="flex items-center justify-between px-4 py-3.5">
            <span className="text-[12px] text-muted-foreground font-medium">
              Swing
            </span>
            <Toggle on={swing} onToggle={() => setSwing((s) => !s)} />
          </div>
          <div className="flex items-center justify-between px-4 py-3.5">
            <span className="text-[12px] text-muted-foreground font-medium">
              Eco Mode
            </span>
            <Toggle on={eco} onToggle={() => setEco((e) => !e)} />
          </div>
        </Card>
        <div className="pt-2">
          <PrimaryBtn label="Save" />
        </div>
      </div>
    </div>
  );
}

// ─── Screen 10 — Schedule Manager ────────────────────────────────────────────
type ScheduleEntry = {
  name: string;
  group: string;
  days: boolean[];
  start: string;
  end: string;
  active: boolean;
};
const DAYS = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const schedules: ScheduleEntry[] = [
  {
    name: 'Office Hours',
    group: 'All Floors',
    days: [true, true, true, true, true, false, false],
    start: '08:00',
    end: '18:00',
    active: true,
  },
  {
    name: 'Night Cooling',
    group: 'Server Room AC',
    days: [true, true, true, true, true, true, true],
    start: '22:00',
    end: '06:00',
    active: true,
  },
  {
    name: 'Weekend Off',
    group: 'G1',
    days: [false, false, false, false, false, true, true],
    start: '09:00',
    end: '17:00',
    active: false,
  },
];

function ScheduleManagerScreen({
  onNav,
  onAdd,
}: {
  onNav: (s: Screen) => void;
  onAdd: () => void;
}) {
  const [items, setItems] = useState(
    schedules.map((s, i) => ({ ...s, id: i }))
  );
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar
        title="Schedule Manager"
        rightAction={
          <button onClick={onAdd}>
            <Plus size={22} />
          </button>
        }
      />
      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-3">
        {items.map((s) => (
          <Card key={s.id} className="flex flex-col gap-3">
            <div className="flex items-start justify-between">
              <div>
                <p className="font-medium text-[16px]">{s.name}</p>
                <p className="text-[12px] text-muted-foreground mt-0.5">
                  {s.group}
                </p>
              </div>
              <Toggle
                on={s.active}
                onToggle={() =>
                  setItems((prev) =>
                    prev.map((x) =>
                      x.id === s.id ? { ...x, active: !x.active } : x
                    )
                  )
                }
              />
            </div>
            <div className="flex gap-1">
              {DAYS.map((d, i) => (
                <DayChip key={i} day={d} active={s.days[i]} />
              ))}
            </div>
            <div className="flex items-center gap-2">
              <div className="flex-1 border border-black/20 rounded-lg px-3 py-2 text-center">
                <p className="text-[11px] text-muted-foreground">Start</p>
                <p className="font-medium text-[14px]">{s.start}</p>
              </div>
              <span className="text-muted-foreground">→</span>
              <div className="flex-1 border border-black/20 rounded-lg px-3 py-2 text-center">
                <p className="text-[11px] text-muted-foreground">End</p>
                <p className="font-medium text-[14px]">{s.end}</p>
              </div>
            </div>
          </Card>
        ))}
      </div>
      <BottomNav active="schedule-manager" onNav={onNav} />
    </div>
  );
}

function AddScheduleScreen({
  onBack,
  onSave,
}: {
  onBack: () => void;
  onSave: () => void;
}) {
  const [days, setDays] = useState([
    false,
    false,
    false,
    false,
    false,
    false,
    false,
  ]);
  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar title="Add Schedule" showBack onBack={onBack} />
      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-8 flex flex-col gap-5">
        <WireInput label="Schedule Name" />
        <DropdownInput
          label="Assign AC / Group"
          placeholder="Select AC or Group"
        />
        <div className="flex flex-col gap-2">
          <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
            Days
          </label>
          <div className="flex gap-2">
            {DAYS.map((d, i) => (
              <button
                key={i}
                onClick={() =>
                  setDays((p) => p.map((v, j) => (j === i ? !v : v)))
                }
              >
                <DayChip day={d} active={days[i]} />
              </button>
            ))}
          </div>
        </div>
        <div className="grid grid-cols-2 gap-4">
          <WireInput label="Start Time" />
          <WireInput label="End Time" />
        </div>
        <WireInput label="Target Temperature" />
        <div className="pt-2">
          <PrimaryBtn label="Save Schedule" onClick={onSave} />
        </div>
      </div>
    </div>
  );
}

// ─── Member List Dropdown ─────────────────────────────────────────────────────
// ─── Screen 11 — Member Manager ───────────────────────────────────────────────
type MemberEntry = { id: number; name: string; email: string };
const initHomeowners: MemberEntry[] = [
  { id: 1, name: 'John Smith', email: 'john.smith@email.com' },
];
const initEmployees: MemberEntry[] = [
  { id: 2, name: 'Ali Khan', email: 'ali.khan@email.com' },
  { id: 3, name: 'Sara Ahmed', email: 'sara.ahmed@email.com' },
  { id: 4, name: 'Ahmed Raza', email: 'ahmed.raza@email.com' },
];

function MemberManagerScreen({ onNav }: { onNav: (s: Screen) => void }) {
  const [query, setQuery] = useState('');
  const [inviteOpen, setInviteOpen] = useState(false);
  const [inviteType, setInviteType] = useState<'Single Use' | 'Reusable'>(
    'Single Use'
  );
  const [typeOpen, setTypeOpen] = useState(false);
  const [maxUsers, setMaxUsers] = useState(10);
  const [calendarOpen, setCalendarOpen] = useState(false);
  const [selectedDate, setSelectedDate] = useState<{
    y: number;
    m: number;
    d: number;
  } | null>(null);
  const [calYear, setCalYear] = useState(2025);
  const [calMonth, setCalMonth] = useState(6); // 0-indexed
  const [homeowners, setHomeowners] = useState(initHomeowners);
  const [employees, setEmployees] = useState(initEmployees);
  const [confirmDelete, setConfirmDelete] = useState<{
    id: number;
    section: 'homeowner' | 'employee';
  } | null>(null);

  const q = query.toLowerCase();
  const filteredOwners = homeowners.filter(
    (m) => m.name.toLowerCase().includes(q) || m.email.toLowerCase().includes(q)
  );
  const filteredEmployees = employees.filter(
    (m) => m.name.toLowerCase().includes(q) || m.email.toLowerCase().includes(q)
  );

  const doDelete = () => {
    if (!confirmDelete) return;
    if (confirmDelete.section === 'homeowner')
      setHomeowners((p) => p.filter((m) => m.id !== confirmDelete.id));
    else setEmployees((p) => p.filter((m) => m.id !== confirmDelete.id));
    setConfirmDelete(null);
  };

  const MONTH_NAMES = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const daysInMonth = new Date(calYear, calMonth + 1, 0).getDate();
  const firstDay = new Date(calYear, calMonth, 1).getDay();
  const dateLabel = selectedDate
    ? `${selectedDate.d} ${MONTH_NAMES[selectedDate.m]} ${selectedDate.y}`
    : 'Select Date';

  const MemberCard = ({
    m,
    section,
  }: {
    m: MemberEntry;
    section: 'homeowner' | 'employee';
  }) => (
    <div className="flex items-center justify-between py-3.5 px-4 border-b border-black/8 last:border-b-0">
      <div>
        <p className="font-medium text-[16px]">{m.name}</p>
        <p className="text-[12px] text-muted-foreground mt-0.5">{m.email}</p>
      </div>
      <button
        onClick={() => setConfirmDelete({ id: m.id, section })}
        className="w-8 h-8 flex items-center justify-center border border-black/20 rounded-lg text-muted-foreground"
      >
        <svg
          width="14"
          height="14"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <polyline points="3 6 5 6 21 6" />
          <path d="M19 6l-1 14H6L5 6" />
          <path d="M10 11v6M14 11v6" />
          <path d="M9 6V4h6v2" />
        </svg>
      </button>
    </div>
  );

  return (
    <div className="flex flex-col flex-1 min-h-0 relative">
      <TopBar title="Member Manager" />

      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-32 flex flex-col gap-4">
        {/* Search */}
        <div className="flex items-center gap-2 border border-black/20 rounded-xl px-3 h-11 bg-card">
          <Search size={16} className="text-muted-foreground shrink-0" />
          <input
            className="flex-1 bg-transparent text-[14px] outline-none placeholder:text-muted-foreground"
            placeholder="Search Members..."
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
        </div>

        {/* Invite Member — collapsible dropdown */}
        <Card className="!p-0">
          <button
            onClick={() => setInviteOpen((o) => !o)}
            className="w-full flex items-center justify-between px-4 py-3.5"
          >
            <span className="font-medium text-[16px]">Invite Member</span>
            <ChevronDown
              size={16}
              className={`transition-transform text-muted-foreground ${
                inviteOpen ? 'rotate-180' : ''
              }`}
            />
          </button>

          {inviteOpen && (
            <div className="border-t border-black/10 px-4 pt-4 pb-4 flex flex-col gap-4">
              {/* Invite Type dropdown */}
              <div className="flex flex-col gap-1.5">
                <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
                  Invite Type
                </label>
                <div className="relative">
                  <button
                    onClick={() => setTypeOpen((o) => !o)}
                    className="w-full flex items-center justify-between border border-black/25 rounded-xl h-12 px-4 bg-input-background"
                  >
                    <span className="text-[14px] font-medium">
                      {inviteType}
                    </span>
                    <ChevronDown
                      size={16}
                      className={`transition-transform text-muted-foreground ${
                        typeOpen ? 'rotate-180' : ''
                      }`}
                    />
                  </button>
                  {typeOpen && (
                    <div className="absolute top-full left-0 right-0 mt-1 bg-card border border-black/20 rounded-xl overflow-hidden z-10">
                      {(['Single Use', 'Reusable'] as const).map((t) => (
                        <button
                          key={t}
                          onClick={() => {
                            setInviteType(t);
                            setTypeOpen(false);
                          }}
                          className={`w-full flex items-center justify-between px-4 py-3 text-[14px] font-medium border-b border-black/8 last:border-b-0 ${
                            inviteType === t ? 'bg-muted' : ''
                          }`}
                        >
                          {t}
                          {inviteType === t && (
                            <Check size={14} strokeWidth={2.5} />
                          )}
                        </button>
                      ))}
                    </div>
                  )}
                </div>
              </div>

              {inviteType === 'Single Use' ? (
                <WireInput label="Email Address" />
              ) : (
                <>
                  <div className="flex flex-col gap-1.5">
                    <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
                      Maximum Users
                    </label>
                    <div className="flex items-center border border-black/25 rounded-xl overflow-hidden bg-input-background">
                      <button
                        onClick={() => setMaxUsers((n) => Math.max(1, n - 1))}
                        className="w-12 h-12 flex items-center justify-center text-xl font-light border-r border-black/15 bg-card shrink-0"
                      >
                        −
                      </button>
                      <span className="flex-1 text-center font-medium text-[16px]">
                        {maxUsers}
                      </span>
                      <button
                        onClick={() => setMaxUsers((n) => Math.min(100, n + 1))}
                        className="w-12 h-12 flex items-center justify-center text-xl font-light border-l border-black/15 bg-card shrink-0"
                      >
                        +
                      </button>
                    </div>
                    <p className="text-[11px] text-muted-foreground">
                      Limit: 1 – 100 users
                    </p>
                  </div>

                  <div className="flex flex-col gap-1.5">
                    <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
                      Expiration Date
                    </label>
                    <button
                      onClick={() => setCalendarOpen((o) => !o)}
                      className="flex items-center justify-between border border-black/25 rounded-xl h-12 px-4 bg-input-background"
                    >
                      <span
                        className={`text-[14px] ${
                          selectedDate
                            ? 'text-foreground font-medium'
                            : 'text-black/30'
                        }`}
                      >
                        {dateLabel}
                      </span>
                      <svg
                        width="16"
                        height="16"
                        viewBox="0 0 24 24"
                        fill="none"
                        stroke="currentColor"
                        strokeWidth="2"
                        strokeLinecap="round"
                        strokeLinejoin="round"
                        className="text-muted-foreground"
                      >
                        <rect x="3" y="4" width="18" height="18" rx="2" />
                        <line x1="16" y1="2" x2="16" y2="6" />
                        <line x1="8" y1="2" x2="8" y2="6" />
                        <line x1="3" y1="10" x2="21" y2="10" />
                      </svg>
                    </button>
                    {calendarOpen && (
                      <div className="border border-black/20 rounded-xl bg-card overflow-hidden">
                        <div className="flex items-center justify-between px-3 py-2.5 border-b border-black/10">
                          <button
                            onClick={() => {
                              if (calMonth === 0) {
                                setCalMonth(11);
                                setCalYear((y) => y - 1);
                              } else setCalMonth((m) => m - 1);
                            }}
                            className="w-7 h-7 flex items-center justify-center rounded-full hover:bg-muted"
                          >
                            <ChevronLeft size={16} />
                          </button>
                          <span className="text-[13px] font-medium">
                            {MONTH_NAMES[calMonth]} {calYear}
                          </span>
                          <button
                            onClick={() => {
                              if (calMonth === 11) {
                                setCalMonth(0);
                                setCalYear((y) => y + 1);
                              } else setCalMonth((m) => m + 1);
                            }}
                            className="w-7 h-7 flex items-center justify-center rounded-full hover:bg-muted"
                          >
                            <ChevronRight size={16} />
                          </button>
                        </div>
                        <div className="grid grid-cols-7 px-2 pt-2">
                          {['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'].map(
                            (d) => (
                              <div
                                key={d}
                                className="text-center text-[10px] font-medium text-muted-foreground py-1"
                              >
                                {d}
                              </div>
                            )
                          )}
                        </div>
                        <div className="grid grid-cols-7 px-2 pb-3">
                          {Array.from({ length: firstDay }).map((_, i) => (
                            <div key={`e${i}`} />
                          ))}
                          {Array.from({ length: daysInMonth }).map((_, i) => {
                            const day = i + 1;
                            const isSel =
                              selectedDate?.d === day &&
                              selectedDate?.m === calMonth &&
                              selectedDate?.y === calYear;
                            return (
                              <button
                                key={day}
                                onClick={() => {
                                  setSelectedDate({
                                    y: calYear,
                                    m: calMonth,
                                    d: day,
                                  });
                                  setCalendarOpen(false);
                                }}
                                className={`aspect-square flex items-center justify-center text-[12px] font-medium rounded-full m-0.5 ${
                                  isSel
                                    ? 'bg-foreground text-white'
                                    : 'hover:bg-muted'
                                }`}
                              >
                                {day}
                              </button>
                            );
                          })}
                        </div>
                      </div>
                    )}
                  </div>
                </>
              )}

              <PrimaryBtn label="Generate Invite Code" />
            </div>
          )}
        </Card>

        {/* Member List — Homeowner */}
        <div>
          <p className="text-[11px] font-bold uppercase tracking-[1.5px] text-muted-foreground mb-2">
            Homeowner
          </p>
          <Card className="!p-0 overflow-hidden">
            {filteredOwners.length > 0 ? (
              filteredOwners.map((m) => (
                <MemberCard key={m.id} m={m} section="homeowner" />
              ))
            ) : (
              <p className="text-[12px] text-muted-foreground px-4 py-3">
                No results
              </p>
            )}
          </Card>
        </div>

        {/* Member List — Employees */}
        <div>
          <p className="text-[11px] font-bold uppercase tracking-[1.5px] text-muted-foreground mb-2">
            Employees
          </p>
          <Card className="!p-0 overflow-hidden">
            {filteredEmployees.length > 0 ? (
              filteredEmployees.map((m) => (
                <MemberCard key={m.id} m={m} section="employee" />
              ))
            ) : (
              <p className="text-[12px] text-muted-foreground px-4 py-3">
                No results
              </p>
            )}
          </Card>
        </div>
      </div>

      <BottomNav active="member-manager" onNav={onNav} />

      {/* Delete confirmation dialog */}
      {confirmDelete && (
        <div className="absolute inset-0 bg-black/40 flex items-center justify-center px-8">
          <div className="bg-card rounded-2xl p-6 w-full flex flex-col gap-4">
            <p className="font-medium text-[16px]">Remove Member</p>
            <p className="text-[14px] text-muted-foreground">
              Are you sure you want to remove this member?
            </p>
            <div className="flex gap-3 mt-1">
              <button
                onClick={() => setConfirmDelete(null)}
                className="flex-1 h-11 border border-black/25 rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
              >
                Cancel
              </button>
              <button
                onClick={doDelete}
                className="flex-1 h-11 bg-foreground text-white rounded-xl text-[12px] font-medium tracking-[0.5px] uppercase"
              >
                Delete
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

// ─── App / Router ─────────────────────────────────────────────────────────────
export default function App() {
  const [screen, setScreen] = useState<Screen>('login');
  const [history, setHistory] = useState<Screen[]>([]);
  const [activeFloor, setActiveFloor] = useState('Floor 1');

  const go = (s: Screen) => {
    setHistory((h) => [...h, screen]);
    setScreen(s);
  };
  const back = () =>
    setHistory((h) => {
      const p = [...h];
      setScreen(p.pop() ?? 'login');
      return p;
    });
  const goFloor = (name: string) => {
    setActiveFloor(name);
    go('ac-devices');
  };

  return (
    <div
      className="min-h-screen bg-[#d0d0d0] flex items-center justify-center p-6"
      style={{ fontFamily: "'Roboto', sans-serif" }}
    >
      <div
        className="relative flex flex-col overflow-hidden bg-background"
        style={{
          width: 390,
          height: 844,
          borderRadius: 44,
          border: '3px solid #111',
          boxShadow: '0 0 0 7px #1e1e1e, 0 32px 80px rgba(0,0,0,0.5)',
        }}
      >
        {/* Status bar */}
        <div className="flex items-center justify-between px-7 py-2.5 bg-background shrink-0 relative">
          <span className="text-[12px] font-medium">9:41</span>
          <div className="absolute left-1/2 -translate-x-1/2 top-2 w-[88px] h-[26px] bg-foreground rounded-full" />
          <div className="flex items-center gap-1.5">
            <div className="flex gap-[2px] items-end h-3.5">
              {[3, 4, 5, 6].map((h) => (
                <div
                  key={h}
                  className="w-[3px] bg-foreground rounded-sm"
                  style={{ height: h * 2 }}
                />
              ))}
            </div>
            <div className="w-6 h-3 border-2 border-foreground rounded-sm relative">
              <div className="absolute inset-0.5 right-1.5 bg-foreground rounded-sm" />
              <div className="absolute -right-0.5 top-1/2 -translate-y-1/2 w-[3px] h-1.5 bg-foreground/40 rounded-r" />
            </div>
          </div>
        </div>

        {/* Screen content */}
        <div className="flex flex-col flex-1 min-h-0 overflow-hidden relative">
          {screen === 'login' && (
            <LoginScreen
              onLogin={() => go('dashboard')}
              onSignUp={() => go('register')}
            />
          )}
          {screen === 'register' && (
            <RegisterScreen
              onRegister={() => go('building-selection')}
              onBack={back}
            />
          )}
          {screen === 'building-selection' && (
            <BuildingSelectionScreen
              onCreate={() => go('create-building')}
              onJoin={() => go('dashboard')}
              onBack={back}
            />
          )}
          {screen === 'create-building' && (
            <CreateBuildingScreen
              onBack={back}
              onCreate={() => go('dashboard')}
            />
          )}
          {screen === 'dashboard' && (
            <DashboardScreen onNav={go} onAddGroup={() => go('add-group')} />
          )}
          {screen === 'add-group' && (
            <AddGroupScreen onBack={back} onSave={back} />
          )}
          {screen === 'floor' && (
            <FloorScreen
              onNav={go}
              onFloor={goFloor}
              onAddFloor={() => go('add-floor')}
            />
          )}
          {screen === 'ac-devices' && (
            <ACDevicesScreen
              floorName={activeFloor}
              onBack={back}
              onRemote={() => go('dashboard')}
              onSettings={() => go('ac-settings')}
              onAdd={() => go('add-ac')}
            />
          )}
          {screen === 'add-floor' && (
            <AddFloorScreen onBack={back} onSave={back} />
          )}
          {screen === 'add-ac' && <AddACScreen onBack={back} onSave={back} />}
          {screen === 'ac-settings' && <ACSettingsScreen onBack={back} />}
          {screen === 'building-stats' && <BuildingStatsScreen onNav={go} />}
          {screen === 'schedule-manager' && (
            <ScheduleManagerScreen
              onNav={go}
              onAdd={() => go('add-schedule')}
            />
          )}
          {screen === 'add-schedule' && (
            <AddScheduleScreen onBack={back} onSave={back} />
          )}
          {screen === 'member-manager' && <MemberManagerScreen onNav={go} />}
        </div>

        {/* Home indicator */}
        <div className="flex justify-center pb-2 pt-1 bg-background shrink-0">
          <div className="w-32 h-[5px] bg-foreground/20 rounded-full" />
        </div>
      </div>
    </div>
  );
}
