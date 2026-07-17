import { useState } from "react";

import {
  AreaChart,
  Area,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  ResponsiveContainer,
  PieChart,
  Pie,
  Cell,
} from "recharts";

import { Bell } from "lucide-react";

import { useNotifications } from "../context/NotificationContext";

import TopBar from "../components/TopBar";
import Card from "../components/Card";
const BS_ACCENT = '#2D9EF0';
const BS_TEAL = '#06B6D4';
const BS_PURPLE = '#8B5CF6';
const BS_AMBER = '#F59E0B';
const BS_GREEN = '#10B981';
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
// const BS_INSIGHTS = [
//   { icon: '⚠️', text: 'Floor 2 used 28% more than usual' },
//   { icon: '🕒', text: 'Peak usage was 2–4 PM' },
//   { icon: '✅', text: 'Eco mode saved ~6.2 kWh this week' },
//   { icon: '🔻', text: 'AC-204 idle 5 days — consider off' },
// ];

type BSRange = 'Today' | '7D' | '30D';

function BuildingStatsScreen() {
  const openNotifications = useNotifications();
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
      <div className="shrink-0 px-4 pt-4 pb-2" style={{ background: BS_BG }}>
        <div className="flex items-start justify-between mb-3">
          <div>
            <p className="font-semibold text-[20px]" style={{ color: BS_NAVY }}>
              Building Stats
            </p>
          </div>
          <button onClick={openNotifications} aria-label="Notifications">
            <Bell size={20} strokeWidth={1.75} color={BS_MUTED} />
          </button>
        </div>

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

        {/* <div>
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
        </div> */}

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
    </div>
  );
}
export default BuildingStatsScreen;
