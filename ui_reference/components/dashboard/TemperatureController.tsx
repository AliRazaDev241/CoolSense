import type { Dispatch, SetStateAction } from "react";
import { Power, Thermometer, Droplets } from "lucide-react";


type TemperatureControllerProps = {
  temp: number;
  minT: number;
  maxT: number;
  powered: boolean;

  setTemp: Dispatch<SetStateAction<number>>;
  setPowered: Dispatch<SetStateAction<boolean>>;
};



export default function TemperatureController({
  temp,
  minT,
  maxT,
  powered,
  setTemp,
  setPowered,
}: TemperatureControllerProps) {


  const percentage =
    ((temp - minT) / (maxT - minT)) * 100;


  return (

    <div className="px-4 pt-5 pb-2 flex flex-col items-center gap-4">


      {/* Temperature Card */}

      <div
        className="w-full rounded-2xl bg-card border border-black/20 px-6 py-5 flex flex-col items-center gap-1"
        style={{
          boxShadow: "0 2px 12px rgba(0,0,0,0.06)",
        }}
      >


        <span className="text-[11px] font-medium text-muted-foreground uppercase tracking-widest mb-1">

          Set Temperature

        </span>




        <div className="flex items-start leading-none">


          <span
            className="font-bold text-foreground"
            style={{
              fontSize: 72,
              letterSpacing: -2,
            }}
          >

            {temp}

          </span>



          <span
            className="font-medium text-muted-foreground mt-4 ml-1"
            style={{
              fontSize: 24,
            }}
          >

            °C

          </span>


        </div>





        {/* Temperature progress */}

        <div className="w-full mt-3 h-1 rounded-full bg-black/10 overflow-hidden">

          <div
            className="h-full rounded-full bg-foreground transition-all duration-200"
            style={{
              width: `${percentage}%`,
            }}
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






      {/* Temperature Controls */}


      <div className="flex items-center justify-between w-full">


        {/* Minus */}

        <button

          onClick={() =>
            setTemp((t) => Math.max(minT, t - 1))
          }

          className="w-[72px] h-[52px] rounded-2xl border-2 border-black/10 bg-card flex items-center justify-center font-light text-3xl"

          style={{
            boxShadow:"0 1px 6px rgba(0,0,0,0.06)",
          }}

        >

          −

        </button>







        {/* Power */}


        <button

          onClick={() =>
            setPowered((p) => !p)
          }


          className={`w-[58px] h-[58px] rounded-2xl border-2 flex items-center justify-center transition-all ${
            
            powered

            ? "bg-foreground border-foreground text-white"

            : "border-black/20 bg-card text-muted-foreground"

          }`}


          style={{
            boxShadow: powered
              ? "0 4px 14px rgba(0,0,0,0.15)"
              : "0 1px 6px rgba(0,0,0,0.06)",
          }}

        >

          <Power size={22}/>

        </button>







        {/* Plus */}

        <button

          onClick={() =>
            setTemp((t) => Math.min(maxT, t + 1))
          }


          className="w-[72px] h-[52px] rounded-2xl border-2 border-black/10 bg-card flex items-center justify-center font-light text-3xl"


          style={{
            boxShadow:"0 1px 6px rgba(0,0,0,0.06)",
          }}

        >

          +

        </button>


      </div>







      {/* Room Information */}


      <div className="flex items-center gap-6">


        <div className="flex flex-col items-center gap-0.5">


          <span className="flex items-center gap-1 text-[11px] text-muted-foreground">

            <Thermometer size={12}/>

            Room Temp

          </span>



          <span className="font-medium text-[14px]">

            24°C

          </span>


        </div>





        <div className="w-px h-8 bg-black/10"/>





        <div className="flex flex-col items-center gap-0.5">


          <span className="flex items-center gap-1 text-[11px] text-muted-foreground">


            <Droplets size={12}/>

            Humidity


          </span>



          <span className="font-medium text-[14px]">

            62%

          </span>


        </div>


      </div>




    </div>

  );
}