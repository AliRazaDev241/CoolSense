import { useState } from "react";

import {
  Plus,
  Power,
  Leaf,
  Clock,
} from "lucide-react";
//newly added 

// ScheduleManagerScreen.tsx — top of file
import AssignPicker from "../components/AssignPicker";
import { initFloors } from "../data/floors";
import { initGroups } from "../data/groups";

// remove ASSIGN_OPTIONS — no longer needed
import TopBar from "../components/TopBar";
import Card from "../components/Card";
import WireInput from "../components/WireInput";
import DropdownInput from "../components/DropdownInput";
import DayChip from "../components/DayChip";
import StatusToggleBtn from "../components/StatusToggleBtn";
import PrimaryBtn from "../components/PrimaryButton";
// in ScheduleScreen.tsx, instead of importing initGroups:
// const initGroups = ['G1', 'G2', 'G3'];
// ─── Screen 10 — Schedule Manager ────────────────────────────────────────────
type ScheduleEntry = {
  id: number;
  name: string;
  assignTo: string;
  mode: string;
  fanSpeed: string;
  temperature: number;
  days: boolean[];
  start: string;
  end: string;
  active: boolean;
  power: boolean;
  eco: boolean;
};

const DAYS = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const MODES = ['Cool', 'Heat', 'Auto', 'Fan', 'Dry'];
const FANS = ['Auto', 'Low', 'Medium', 'High'];
const ASSIGN_OPTIONS = [
  'All Floors',
  'Ground Floor',
  'Floor 1',
  'Floor 2',
  'Living Room AC',
  'Bedroom AC',
  'Hall AC',
  'Server Room AC',
  'G1',
  'G2',
  'G3',
];

const initialSchedules: ScheduleEntry[] = [
  {
    id: 1,
    name: 'Office Hours',
    assignTo: 'All Floors',
    mode: 'Cool',
    fanSpeed: 'Auto',
    temperature: 22,
    days: [true, true, true, true, true, false, false],
    start: '08:00',
    end: '18:00',
    active: true,
    power: true,
    eco: false,
  },
  {
    id: 2,
    name: 'Night Cooling',
    assignTo: 'Server Room AC',
    mode: 'Cool',
    fanSpeed: 'High',
    temperature: 18,
    days: [true, true, true, true, true, true, true],
    start: '22:00',
    end: '06:00',
    active: true,
    power: true,
    eco: true,
  },
  {
    id: 3,
    name: 'Weekend Off',
    assignTo: 'G1',
    mode: 'Auto',
    fanSpeed: 'Low',
    temperature: 26,
    days: [false, false, false, false, false, true, true],
    start: '09:00',
    end: '17:00',
    active: false,
    power: false,
    eco: false,
  },
];

function ScheduleManagerScreen() {
  const [items, setItems] = useState<ScheduleEntry[]>(initialSchedules);
  const [confirmingId, setConfirmingId] = useState<number | null>(null);
  const [view, setView] = useState<'list' | 'form'>('list');
  const [editingId, setEditingId] = useState<number | null>(null);

  const filtered = items;

  const handleDelete = (id: number) => {
    setItems((prev) => prev.filter((x) => x.id !== id));
    setConfirmingId(null);
  };

  const updateField = (
    id: number,
    field: 'power' | 'eco' | 'active',
    value: boolean
  ) => {
    setItems((prev) =>
      prev.map((x) => (x.id === id ? { ...x, [field]: value } : x))
    );
  };

  const openAdd = () => {
    setEditingId(null);
    setView('form');
  };
  const openEdit = (id: number) => {
    setEditingId(id);
    setView('form');
  };

  const editingSchedule =
    editingId != null ? items.find((s) => s.id === editingId) ?? null : null;

  const handleSave = (data: Omit<ScheduleEntry, 'id'>) => {
    if (editingId != null) {
      setItems((prev) =>
        prev.map((x) => (x.id === editingId ? { id: x.id, ...data } : x))
      );
    } else {
      const nextId = items.length ? Math.max(...items.map((x) => x.id)) + 1 : 1;
      setItems((prev) => [...prev, { id: nextId, ...data }]);
    }
    setView('list');
  };

  const handleDeleteFromForm = (id: number) => {
    setItems((prev) => prev.filter((x) => x.id !== id));
    setView('list');
  };

  if (view === 'form') {
    return (
      <AddScheduleScreen
        editingSchedule={editingSchedule}
        onBack={() => setView('list')}
        onSave={handleSave}
        onDelete={handleDeleteFromForm}
      />
    );
  }

  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar
        title="Schedule Manager"
        rightAction={
          <button onClick={openAdd} aria-label="Add schedule">
            <Plus size={22} />
          </button>
        }
      />

      <div className="flex-1 overflow-y-auto bg-background px-4 pt-4 pb-6 flex flex-col gap-3">
        <div className="flex items-center justify-between mb-1 px-0.5">
          <p className="text-[11px] text-muted-foreground">
            {items.length} schedule{items.length === 1 ? '' : 's'}
          </p>
        </div>

        {filtered.length === 0 ? (
          <div className="flex-1 flex flex-col items-center justify-center py-16 gap-2 text-center">
            <p className="text-[14px] font-medium">No schedules found</p>
            <p className="text-[12px] text-muted-foreground">
              Add a new one to get started.
            </p>
          </div>
        ) : (
          filtered.map((s) => (
            <Card key={s.id} className="flex flex-col gap-4">
              <div className="flex items-start justify-between">
                <div>
                  <p className="font-semibold text-[16px]">{s.name}</p>
                  <p className="text-xs text-muted-foreground mt-1">
                    {s.assignTo}
                  </p>
                </div>
                <span
                  className={`text-[10px] font-medium uppercase tracking-wide px-1.5 py-0.5 rounded shrink-0 ${
                    s.active
                      ? 'bg-black text-white'
                      : 'bg-black/[0.06] text-muted-foreground'
                  }`}
                >
                  {s.active ? 'Active' : 'Inactive'}
                </span>
              </div>

              <div className="flex gap-1">
                {DAYS.map((d, i) => (
                  <DayChip key={i} day={d} active={s.days[i]} />
                ))}
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="border border-black/20 rounded-lg p-3 text-center">
                  <p className="text-[11px] text-muted-foreground">Start</p>
                  <p className="font-medium">{s.start}</p>
                </div>
                <div className="border border-black/20 rounded-lg p-3 text-center">
                  <p className="text-[11px] text-muted-foreground">End</p>
                  <p className="font-medium">{s.end}</p>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-3">
                <div className="border border-black/20 rounded-lg p-3 text-center">
                  <p className="text-[11px] text-muted-foreground">Temp</p>
                  <p className="font-medium">{s.temperature}°C</p>
                </div>
                <div className="border border-black/20 rounded-lg p-3 text-center">
                  <p className="text-[11px] text-muted-foreground">Mode</p>
                  <p className="font-medium">{s.mode}</p>
                </div>
                <div className="border border-black/20 rounded-lg p-3 text-center">
                  <p className="text-[11px] text-muted-foreground">Fan</p>
                  <p className="font-medium">{s.fanSpeed}</p>
                </div>
              </div>

              <div className="border border-black/15 rounded-xl p-2 flex items-center">
                <StatusToggleBtn
                  icon={Power}
                  label="AC Power"
                  on={s.power}
                  onToggle={() => updateField(s.id, 'power', !s.power)}
                />
                <div className="w-px h-9 bg-black/10" />
                <StatusToggleBtn
                  icon={Leaf}
                  label="Eco"
                  on={s.eco}
                  onToggle={() => updateField(s.id, 'eco', !s.eco)}
                />
                <div className="w-px h-9 bg-black/10" />
                <StatusToggleBtn
                  icon={Clock}
                  label="Schedule"
                  on={s.active}
                  onToggle={() => updateField(s.id, 'active', !s.active)}
                />
              </div>

              {confirmingId !== s.id ? (
                <div className="flex gap-3 pt-1">
                  <button
                    onClick={() => openEdit(s.id)}
                    className="flex-1 border border-black/20 rounded-lg py-2 text-sm font-medium hover:bg-muted"
                  >
                    ✏ Edit
                  </button>
                  <button
                    onClick={() => setConfirmingId(s.id)}
                    className="flex-1 border border-black/20 rounded-lg py-2 text-sm font-medium hover:bg-muted"
                  >
                    🗑 Delete
                  </button>
                </div>
              ) : (
                <div className="flex items-center gap-2 pt-1 rounded-lg bg-black/[0.03] border border-black/10 p-2">
                  <p className="flex-1 text-[12px] text-muted-foreground pl-1">
                    Delete this schedule?
                  </p>
                  <button
                    onClick={() => setConfirmingId(null)}
                    className="h-8 px-3 rounded-md border border-black/20 text-[12px] font-medium"
                  >
                    Cancel
                  </button>
                  <button
                    onClick={() => handleDelete(s.id)}
                    className="h-8 px-3 rounded-md bg-black text-white text-[12px] font-medium"
                  >
                    Delete
                  </button>
                </div>
              )}
            </Card>
          ))
        )}
      </div>
    </div>
  );
}

function AddScheduleScreen({
  editingSchedule,
  onBack,
  onSave,
  onDelete,
}: {
  editingSchedule?: ScheduleEntry | null;
  onBack: () => void;
  onSave: (s: Omit<ScheduleEntry, 'id'>) => void;
  onDelete?: (id: number) => void;
}) {
  const isEditing = !!editingSchedule;
  const [name, setName] = useState(editingSchedule?.name ?? '');
  const [assignTo, setAssignTo] = useState(editingSchedule?.assignTo ?? '');
  const [mode, setMode] = useState(editingSchedule?.mode ?? 'Cool');
  const [fanSpeed, setFanSpeed] = useState(editingSchedule?.fanSpeed ?? 'Auto');
  const [days, setDays] = useState<boolean[]>(
    editingSchedule?.days ?? [false, false, false, false, false, false, false]
  );
  const [start, setStart] = useState(editingSchedule?.start ?? '08:00');
  const [end, setEnd] = useState(editingSchedule?.end ?? '18:00');
  const [temperature, setTemperature] = useState(
    editingSchedule?.temperature ?? 22
  );
  const [power, setPower] = useState(editingSchedule?.power ?? true);
  const [eco, setEco] = useState(editingSchedule?.eco ?? false);
  const [active, setActive] = useState(editingSchedule?.active ?? true);
  const [touched, setTouched] = useState(false);

  const canSave = name.trim().length > 0 && assignTo.trim().length > 0;

  const handleSave = () => {
    setTouched(true);
    if (!canSave) return;
    onSave({
      name,
      assignTo,
      mode,
      fanSpeed,
      temperature,
      days,
      start,
      end,
      active,
      power,
      eco,
    });
  };

  return (
    <div className="flex flex-col flex-1 min-h-0">
      <TopBar
        title={isEditing ? 'Edit Schedule' : 'Add Schedule'}
        showBack
        onBack={onBack}
      />
      <div className="flex-1 overflow-y-auto bg-background px-6 pt-6 pb-6 flex flex-col gap-5">
        <div className="flex flex-col gap-1.5">
          <WireInput
            label="Schedule Name"
            placeholder="e.g. Office Hours"
            value={name}
            onChange={(e: any) => setName(e.target.value)}
          />
          {touched && !name.trim() && (
            <p className="text-[12px] text-muted-foreground">
              Give the schedule a name.
            </p>
          )}
        </div>

        {/* <div className="flex flex-col gap-1.5">
          <DropdownInput
            label="Assign AC / Group"
            placeholder="Select AC or Group"
            value={assignTo}
            onChange={(v) => setAssignTo(v)}
            options={ASSIGN_OPTIONS}
          />
          {touched && !assignTo.trim() && (
            <p className="text-[12px] text-muted-foreground">
              Choose what this schedule controls.
            </p>
          )}
        </div> */}


<div className="flex flex-col gap-1.5">
  <AssignPicker
    label="Assign AC / Group"
    value={assignTo}
    onChange={setAssignTo}
    groups={initGroups}
    floors={initFloors}
  />
  {touched && !assignTo.trim() && (
    <p className="text-[12px] text-muted-foreground">
      Choose what this schedule controls.
    </p>
  )}
</div>

        <DropdownInput
          label="Operation Mode"
          value={mode}
          onChange={(v) => setMode(v)}
          options={MODES}
        />

        <DropdownInput
          label="Fan Speed"
          value={fanSpeed}
          onChange={(v) => setFanSpeed(v)}
          options={FANS}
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
          <WireInput
            label="Start Time"
            type="time"
            value={start}
            onChange={(e: any) => setStart(e.target.value)}
          />
          <WireInput
            label="End Time"
            type="time"
            value={end}
            onChange={(e: any) => setEnd(e.target.value)}
          />
        </div>

        <div className="flex flex-col gap-2">
          <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
            Target Temperature
          </label>
          <div className="border border-black/20 rounded-lg h-12 flex items-center justify-between px-4">
            <button
              onClick={() => setTemperature((t) => Math.max(16, t - 1))}
              className="text-xl font-medium"
              aria-label="Decrease temperature"
            >
              −
            </button>
            <span className="font-semibold text-lg">{temperature}°C</span>
            <button
              onClick={() => setTemperature((t) => Math.min(30, t + 1))}
              className="text-xl font-medium"
              aria-label="Increase temperature"
            >
              +
            </button>
          </div>
        </div>

        <div className="flex flex-col gap-2">
          <label className="text-[11px] font-medium uppercase tracking-[1.5px] text-muted-foreground">
            Device Controls
          </label>
          <div className="border border-black/20 rounded-xl p-2 flex items-center">
            <StatusToggleBtn
              icon={Power}
              label="AC Power"
              on={power}
              onToggle={() => setPower((p) => !p)}
            />
            <div className="w-px h-9 bg-black/10" />
            <StatusToggleBtn
              icon={Leaf}
              label="Eco"
              on={eco}
              onToggle={() => setEco((e) => !e)}
            />
            <div className="w-px h-9 bg-black/10" />
            <StatusToggleBtn
              icon={Clock}
              label="Schedule"
              on={active}
              onToggle={() => setActive((a) => !a)}
            />
          </div>
          <p className="text-[11px] text-muted-foreground px-0.5">
            The Schedule control turns this automation on or off.
          </p>
        </div>
      </div>

      <div className="border-t border-black/10 px-6 py-4 flex flex-col gap-3 shrink-0">
        <PrimaryBtn
          label={isEditing ? 'Save Changes' : 'Create Schedule'}
          onClick={handleSave}
        />
        {isEditing && editingSchedule && onDelete && (
          <button
            onClick={() => onDelete(editingSchedule.id)}
            className="w-full h-11 rounded-lg border border-black/20 text-sm font-medium hover:bg-muted"
          >
            🗑 Delete Schedule
          </button>
        )}
      </div>
    </div>
  );
}
export default ScheduleManagerScreen;