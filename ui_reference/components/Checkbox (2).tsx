import type { ReactNode } from "react";
import { Bell, ChevronLeft, Menu } from "lucide-react";

import { useNotifications } from "../context/NotificationContext";
import { useAppMenu } from "../context/MenuContext";

type TopBarProps = {
  title: string;
  showBack?: boolean;
  onBack?: () => void;
  rightAction?: ReactNode;
  showNotification?: boolean;
};

export default function TopBar({
  title,
  showBack,
  onBack,
  rightAction,
  showNotification = true,
}: TopBarProps) {
  const openNotifications = useNotifications();
  const openMenu = useAppMenu();

  return (
    <div className="flex items-center h-14 px-4 border-b border-black/10 bg-card shrink-0 gap-2">
      {showBack ? (
        <button onClick={onBack} className="shrink-0">
          <ChevronLeft size={24} strokeWidth={2} />
        </button>
      ) : (
        <button onClick={openMenu} className="shrink-0" aria-label="Open menu">
          <Menu size={22} strokeWidth={1.75} />
        </button>
      )}

      <span className="flex-1 font-medium text-[16px] truncate">
        {title}
      </span>

      <div className="flex items-center gap-3 shrink-0">
        {rightAction}

        {showNotification && (
          <button onClick={openNotifications}>
            <Bell size={22} strokeWidth={1.75} />
          </button>
        )}
      </div>
    </div>
  );
}