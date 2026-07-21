import React from "react";

type OutlineBtnProps = {
  label: string;
  onClick?: () => void;
  icon?: React.ReactNode;
};

export default function OutlineBtn({
  label,
  onClick,
  icon,
}: OutlineBtnProps) {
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