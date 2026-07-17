import React from "react";

type CardProps = {
  children: React.ReactNode;
  className?: string;
  onClick?: () => void;
};

export default function Card({
  children,
  className = '',
  onClick,
}: CardProps) {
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