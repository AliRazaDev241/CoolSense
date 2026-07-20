import type { Dispatch, SetStateAction } from "react";
import { ChevronDown, Plus, X } from "lucide-react";

import Card from "../Card";
import Checkbox from "../Checkbox";


type Props = {
  groups: string[];
  selGroups: string[];
  toggleG: (g: string) => void;

  groupsOpen: boolean;
  setGroupsOpen: Dispatch<SetStateAction<boolean>>;

  floorsOpen: boolean;
  setFloorsOpen: Dispatch<SetStateAction<boolean>>;

  floor1Open: boolean;
  setFloor1Open: Dispatch<SetStateAction<boolean>>;

  acList: string[];
  selACs: string[];
  toggleAC: (ac: string) => void;
  selAll: () => void;

  clearAll: () => void;

  onAddGroup: () => void;

  setDeleteGroup: (g: string | null) => void;
};


export default function FilterSection({

  groups,
  selGroups,
  toggleG,

  groupsOpen,
  setGroupsOpen,

  floorsOpen,
  setFloorsOpen,

  floor1Open,
  setFloor1Open,

  acList,
  selACs,
  toggleAC,
  selAll,

  clearAll,

  onAddGroup,

  setDeleteGroup,

}: Props) {


return (

<div className="px-4 pb-6">


<p className="text-[11px] font-bold uppercase tracking-[1.5px] text-muted-foreground mb-3">
Filter AC Devices
</p>



{/* GROUPS */}

<Card className="mb-3 !p-0 overflow-hidden">


<button
onClick={() => setGroupsOpen(prev => !prev)}
className="w-full flex items-center justify-between px-4 py-3.5"
>

<span className="font-medium text-[16px]">
Groups
</span>


<ChevronDown
size={16}
className={`transition-transform ${
groupsOpen ? "rotate-180" : ""
}`}
/>

</button>




{groupsOpen && (

<div className="border-t border-black/10 px-4 pt-3 pb-3 flex flex-col gap-2.5">


{groups.map((g)=>(

<div
key={g}
className="flex items-center gap-3 text-[14px]"
>


<Checkbox
checked={selGroups.includes(g)}
onToggle={() => toggleG(g)}
/>



<span className="flex-1">
{g}
</span>




<button
onClick={() => setDeleteGroup(g)}
className="text-muted-foreground hover:text-foreground"
>

<X size={14}/>

</button>


</div>

))}





<button

onClick={onAddGroup}

className="mt-1 flex items-center gap-2 text-[12px] font-medium border border-dashed border-black/30 rounded-xl px-3 py-2 text-muted-foreground"

>

<Plus size={14}/>

Add Group

</button>



</div>

)}


</Card>







{/* FLOORS */}


<Card className="mb-3 !p-0 overflow-hidden">


<button

onClick={() => setFloorsOpen(prev => !prev)}

className="w-full flex items-center justify-between px-4 py-3.5"

>


<span className="font-medium text-[16px]">
Floors
</span>



<ChevronDown

size={16}

className={`transition-transform ${
floorsOpen ? "rotate-180" : ""
}`}

/>


</button>






{floorsOpen && (

<div className="border-t border-black/10 px-4 pt-3 pb-3">



<div className="flex items-center gap-3 text-[14px]">


<Checkbox

checked={floor1Open}

onToggle={() => setFloor1Open(prev => !prev)}

/>



<span className="flex-1 font-medium">
Floor 1
</span>




<ChevronDown

size={14}

className={`transition-transform ${
floor1Open ? "rotate-180" : ""
}`}

onClick={() => setFloor1Open(prev => !prev)}

/>


</div>







{floor1Open && (


<div className="ml-9 mt-2.5 flex flex-col gap-2.5 border-l-2 border-black/10 pl-3">



<div className="flex items-center gap-3 text-[14px]">


<Checkbox

checked={
selACs.length === acList.length &&
acList.length > 0
}

onToggle={selAll}

/>



<span className="font-medium">
Select All ACs
</span>



</div>







{acList.map((ac)=>(


<div

key={ac}

className="flex items-center gap-3 text-[14px]"

>


<Checkbox

checked={selACs.includes(ac)}

onToggle={() => toggleAC(ac)}

/>



<span>
{ac}
</span>



</div>


))}





</div>


)}



</div>

)}


</Card>







{/* SELECTED */}



{(selGroups.length > 0 || selACs.length > 0) && (


<Card className="flex items-center justify-between">


<div>

<p className="text-[11px] text-muted-foreground">
AC Selected
</p>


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

);

}