package body Pid is

   type Int32 is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   pragma Provide_Shift_Operators (Int32);

   function Clamp (V, Limit : Int32) return Int32 is
     (if V > Limit then Limit elsif V < -Limit then -Limit else V);

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Position, Velocity, Integral, Last : Int32 := 0;
      Target, Error, Drive : Int32;
      Sum : Unsigned_32 := 0;
   begin
      for R in 1 .. Reps loop
         Target := (if R mod 2 = 1 then 8000 else -8000);

         for Step in 1 .. 100 loop
            Error := Target - Position;
            Integral := Clamp (Integral + Error, 200_000);
            Drive := 600 * Error + 10 * Integral + 900 * (Error - Last);
            Drive := Clamp (Shift_Right_Arithmetic (Drive, 10), 4000);
            Last := Error;
            Velocity := Velocity + Shift_Right_Arithmetic (Drive - Velocity, 3);
            Position := Clamp (Position + Shift_Right_Arithmetic (Velocity, 4), 20_000);
            Sum := Sum * 31 + Unsigned_32'Mod (Position);
         end loop;
      end loop;

      return Sum;
   end Bench;

end Pid;
