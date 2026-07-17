// import TemperatureController from "../components/dashboard/TemperatureController";
// import ControlCards from "../components/dashboard/ControlCards";
// import FilterSection from "../components/dashboard/FilterSection";
// import DeleteGroupModal from "../components/dashboard/DeleteGroupModal";
// import BottomSheet from "../components/dashboard/BottomSheet";

// // ─── Screen 3 — Dashboard / Remote ───────────────────────────────────────────
// function DashboardScreen({ onAddGroup }: { onAddGroup: () => void }) {
//   const openNotifications = useNotifications();
//   const openMenu = useAppMenu();
//   const [temp, setTemp] = useState(24);
//   const [powered, setPowered] = useState(true);
//   const [mode, setMode] = useState<Mode>('Cool');
//   const [fan, setFan] = useState<FanSpeed>('Auto');
//   const [swing, setSwing] = useState(false);
//   const [eco, setEco] = useState(false);
//   const [sheet, setSheet] = useState<'mode' | 'fan' | null>(null);
//   const [groupsOpen, setGroupsOpen] = useState(false);
//   const [floorsOpen, setFloorsOpen] = useState(false);
//   const [floor1Open, setFloor1Open] = useState(false);
//   const [selGroups, setSelGroups] = useState<string[]>([]);
//   const [selACs, setSelACs] = useState<string[]>([]);
//   const [groups, setGroups] = useState(['G1', 'G2', 'G3']);
//   const [deleteGroup, setDeleteGroup] = useState<string | null>(null);
//   const acList = ['Living Room AC', 'Bedroom AC', 'Hall AC'];
//   const minT = 16,
//     maxT = 32;

//   const toggleG = (g: string) =>
//     setSelGroups((p) => (p.includes(g) ? p.filter((x) => x !== g) : [...p, g]));
//   const confirmDeleteGroup = () => {
//     setGroups((gs) => gs.filter((g) => g !== deleteGroup));
//     setSelGroups((s) => s.filter((g) => g !== deleteGroup));
//     setDeleteGroup(null);
//   };
//   const toggleAC = (a: string) =>
//     setSelACs((p) => (p.includes(a) ? p.filter((x) => x !== a) : [...p, a]));
//   const selAll = () =>
//     setSelACs((p) => (p.length === acList.length ? [] : [...acList]));
//   const clearAll = () => {
//     setSelGroups([]);
//     setSelACs([]);
//   };

//   return (
//     <div className="flex flex-col flex-1 min-h-0 relative">
//       <div className="flex items-center h-14 px-4 border-b border-black/10 bg-card shrink-0 gap-2">
//         <button onClick={openMenu} aria-label="Open menu">
//           <Menu size={22} strokeWidth={1.75} />
//         </button>
//         <span className="flex-1 font-medium text-[16px]">Smart AC Remote</span>
//         <button onClick={openNotifications} aria-label="Notifications">
//           <Bell size={22} strokeWidth={1.75} />
//         </button>
//       </div>

//       <div className="flex-1 overflow-y-auto bg-background pb-6">
//         {/* Temp controller */}
//         <TemperatureController
//   temp={temp}
//   minT={minT}
//   maxT={maxT}
//   powered={powered}
//   setTemp={setTemp}
//   setPowered={setPowered}
// />

//         {/* Control cards */}
//         <ControlCards
//   mode={mode}
//   fan={fan}
//   swing={swing}
//   eco={eco}
//   setSheet={setSheet}
//   setSwing={setSwing}
//   setEco={setEco}
// />
       
        

//         {/* Filter section */}
//         <FilterSection

// groups={groups}

// selGroups={selGroups}
// toggleG={toggleG}

// groupsOpen={groupsOpen}
// setGroupsOpen={setGroupsOpen}

// floorsOpen={floorsOpen}
// setFloorsOpen={setFloorsOpen}

// floor1Open={floor1Open}
// setFloor1Open={setFloor1Open}

// acList={acList}

// selACs={selACs}
// toggleAC={toggleAC}
// selAll={selAll}

// clearAll={clearAll}

// onAddGroup={onAddGroup}

// setDeleteGroup={setDeleteGroup}

// />

// <DeleteGroupModal

// deleteGroup={deleteGroup}

// setDeleteGroup={setDeleteGroup}

// confirmDeleteGroup={confirmDeleteGroup}

// />

// <BottomSheet

// sheet={sheet}

// setSheet={setSheet}

// mode={mode}

// setMode={setMode}

// fan={fan}

// setFan={setFan}

// />
// </div>
// </div>
// );
// }

import { useState } from "react";
import { Menu, Bell } from "lucide-react";

import { useNotifications } from "../context/NotificationContext";
import { useAppMenu } from "../context/MenuContext";

import TemperatureController from "../components/dashboard/TemperatureController";
import ControlCards from "../components/dashboard/ControlCards";
import FilterSection from "../components/dashboard/FilterSection";
import DeleteGroupModal from "../components/dashboard/DeleteGroupModal";
import BottomSheet from "../components/dashboard/BottomSheet";


type Mode = "Cool" | "Heat" | "Fan" | "Dry" | "Auto";

type FanSpeed = "Auto" | "Low" | "Medium" | "High";



// ─── Dashboard Screen ─────────────────────────────────────────────

function DashboardScreen({
  onAddGroup,
}: {
  onAddGroup: () => void;
}) {


  const openNotifications = useNotifications();
  const openMenu = useAppMenu();



  // Temperature
  const [temp, setTemp] = useState(24);
  const [powered, setPowered] = useState(true);



  // AC Controls
  const [mode, setMode] = useState<Mode>("Cool");
  const [fan, setFan] = useState<FanSpeed>("Auto");

  const [swing, setSwing] = useState(false);
  const [eco, setEco] = useState(false);



  // Bottom sheet
  const [sheet, setSheet] =
    useState<"mode" | "fan" | null>(null);



  // Filter states

  const [groupsOpen, setGroupsOpen] = useState(false);

  const [floorsOpen, setFloorsOpen] = useState(false);

  const [floor1Open, setFloor1Open] = useState(false);



  const [groups, setGroups] =
    useState(["G1", "G2", "G3"]);



  const [selGroups, setSelGroups] =
    useState<string[]>([]);



  const [selACs, setSelACs] =
    useState<string[]>([]);



  const [deleteGroup, setDeleteGroup] =
    useState<string | null>(null);



  const acList = [
    "Living Room AC",
    "Bedroom AC",
    "Hall AC",
  ];



  const minT = 16;
  const maxT = 32;




  // Functions


  const toggleG = (g:string)=>{

    setSelGroups(prev =>
      prev.includes(g)
        ? prev.filter(x=>x!==g)
        : [...prev,g]
    );

  };




  const toggleAC = (ac:string)=>{

    setSelACs(prev =>
      prev.includes(ac)
      ? prev.filter(x=>x!==ac)
      : [...prev,ac]
    );

  };





  const selAll = ()=>{

    setSelACs(prev =>
      prev.length === acList.length
      ? []
      : acList
    );

  };





  const clearAll = ()=>{

    setSelGroups([]);
    setSelACs([]);

  };





  const confirmDeleteGroup = ()=>{


    setGroups(prev =>
      prev.filter(g=>g!==deleteGroup)
    );


    setSelGroups(prev =>
      prev.filter(g=>g!==deleteGroup)
    );


    setDeleteGroup(null);


  };





return (

<div className="flex flex-col flex-1 min-h-0 relative">


{/* Top Bar */}

<div className="flex items-center h-14 px-4 border-b border-black/10 bg-card shrink-0 gap-2">


<button
onClick={openMenu}
aria-label="Open menu"
>

<Menu size={22}/>

</button>



<span className="flex-1 font-medium text-[16px]">

Smart AC Remote

</span>




<button
onClick={openNotifications}
aria-label="Notifications"
>

<Bell size={22}/>

</button>



</div>






<div className="flex-1 overflow-y-auto bg-background pb-6">



{/* Temperature */}

<TemperatureController

temp={temp}

minT={minT}

maxT={maxT}

powered={powered}

setTemp={setTemp}

setPowered={setPowered}

/>







{/* Controls */}

<ControlCards

mode={mode}

fan={fan}

swing={swing}

eco={eco}

setSheet={setSheet}

setSwing={setSwing}

setEco={setEco}

/>








{/* Filters */}


<FilterSection

groups={groups}

selGroups={selGroups}

toggleG={toggleG}


groupsOpen={groupsOpen}

setGroupsOpen={setGroupsOpen}



floorsOpen={floorsOpen}

setFloorsOpen={setFloorsOpen}



floor1Open={floor1Open}

setFloor1Open={setFloor1Open}



acList={acList}



selACs={selACs}

toggleAC={toggleAC}

selAll={selAll}



clearAll={clearAll}



onAddGroup={onAddGroup}



setDeleteGroup={setDeleteGroup}

/>








{/* Delete Modal */}


<DeleteGroupModal

deleteGroup={deleteGroup}

setDeleteGroup={setDeleteGroup}

confirmDeleteGroup={confirmDeleteGroup}

/>









{/* Bottom Sheet */}


<BottomSheet

sheet={sheet}

setSheet={setSheet}

mode={mode}

setMode={setMode}

fan={fan}

setFan={setFan}

/>






</div>


</div>

);

}


export default DashboardScreen;