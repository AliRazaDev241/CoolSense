import { useState } from "react";

import {
  Search,
  ChevronDown,
  ChevronLeft,
  ChevronRight,
  Check,
} from "lucide-react";

import TopBar from "../components/TopBar";
import Card from "../components/Card";
import WireInput from "../components/WireInput";
import PrimaryButton from "../components/PrimaryButton";
type MemberEntry = { id: number; name: string; email: string };
const initHomeowners: MemberEntry[] = [
  { id: 1, name: 'John Smith', email: 'john.smith@email.com' },
];
const initEmployees: MemberEntry[] = [
  { id: 2, name: 'Ali Khan', email: 'ali.khan@email.com' },
  { id: 3, name: 'Sara Ahmed', email: 'sara.ahmed@email.com' },
  { id: 4, name: 'Ahmed Raza', email: 'ahmed.raza@email.com' },
];

function MemberManagerScreen() {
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
  const [calMonth, setCalMonth] = useState(6);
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
        <div className="flex items-center gap-2 border border-black/20 rounded-xl px-3 h-11 bg-card">
          <Search size={16} className="text-muted-foreground shrink-0" />
          <input
            className="flex-1 bg-transparent text-[14px] outline-none placeholder:text-muted-foreground"
            placeholder="Search Members..."
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
        </div>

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

              <PrimaryButton label="Generate Invite Code" />
            </div>
          )}
        </Card>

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

      {confirmDelete && (
        <div className="absolute inset-0 bg-black/40 flex items-center justify-center px-8 z-50">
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
export default MemberManagerScreen;