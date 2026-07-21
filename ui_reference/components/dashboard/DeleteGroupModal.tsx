import React from "react";


type Props = {
  deleteGroup: string | null;
  setDeleteGroup: (value: string | null) => void;
  confirmDeleteGroup: () => void;
};


export default function DeleteGroupModal({

  deleteGroup,
  setDeleteGroup,
  confirmDeleteGroup,

}: Props) {


  if (!deleteGroup) return null;


  return (

    <div className="absolute inset-0 bg-black/40 flex items-end justify-center z-50">


      <div className="bg-card w-full rounded-t-3xl p-6 flex flex-col gap-4">


        <p className="font-medium text-[16px] text-center">

          Delete "{deleteGroup}"?

        </p>



        <p className="text-[13px] text-muted-foreground text-center">

          This group will be permanently removed.

        </p>



        <div className="flex gap-3">


          <button

            onClick={() => setDeleteGroup(null)}

            className="flex-1 h-11 rounded-xl border-2 border-black/20 text-[14px] font-medium"

          >

            Cancel

          </button>




          <button

            onClick={confirmDeleteGroup}

            className="flex-1 h-11 rounded-xl bg-foreground text-white text-[14px] font-medium"

          >

            Delete

          </button>



        </div>


      </div>


    </div>

  );

}