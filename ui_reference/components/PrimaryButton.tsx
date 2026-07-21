import React from "react";

type PrimaryBtnProps = {
  label: string;
  onClick?: () => void;
};

export default function PrimaryBtn({
  label,
  onClick,
}: PrimaryBtnProps) {
  return (
    <button
      onClick={onClick}
      className="w-full h-12 bg-primary text-primary-foreground rounded-xl font-medium text-[12px] tracking-[0.75px] uppercase"
    >
      {label}
    </button>
  );
}