import { Check } from "lucide-react";


type Mode = "Cool" | "Heat" | "Fan" | "Dry" | "Auto";

type FanSpeed = "Auto" | "Low" | "Medium" | "High";


type Props = {

  sheet: "mode" | "fan" | null;

  setSheet: (value: "mode" | "fan" | null) => void;


  mode: Mode;

  setMode: (value: Mode) => void;


  fan: FanSpeed;

  setFan: (value: FanSpeed) => void;

};



export default function BottomSheet({

  sheet,

  setSheet,

  mode,

  setMode,

  fan,

  setFan,

}: Props) {



  if (!sheet) return null;



  const options =
    sheet === "mode"
      ? (["Cool", "Heat", "Fan", "Dry", "Auto"] as Mode[])
      : (["Auto", "Low", "Medium", "High"] as FanSpeed[]);



  return (

    <div

      className="absolute inset-0 bg-black/40 flex flex-col justify-end"

      onClick={() => setSheet(null)}

    >


      <div

        className="bg-card rounded-t-2xl p-6"

        onClick={(e)=>e.stopPropagation()}

      >


        <div className="w-10 h-1 bg-black/20 rounded-full mx-auto mb-5"/>



        <h3 className="font-medium text-[22px] mb-4">

          {sheet === "mode" ? "Select Mode" : "Fan Speed"}

        </h3>




        {options.map((opt)=>{


          const selected =
            sheet === "mode"
              ? mode === opt
              : fan === opt;



          return (

            <button

              key={opt}

              onClick={()=>{


                if(sheet==="mode"){

                  setMode(opt as Mode);

                }
                else{

                  setFan(opt as FanSpeed);

                }


                setSheet(null);


              }}


              className={`w-full flex items-center justify-between px-4 py-3.5 rounded-xl text-[16px] font-medium ${
                
                selected 
                ? "bg-muted text-foreground"
                : "hover:bg-muted"

              }`}

            >


              {opt}


              {selected && (

                <Check size={16} strokeWidth={2.5}/>

              )}



            </button>

          );


        })}



      </div>


    </div>

  );

}