package body Pid is

   type Int32 is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   pragma Provide_Shift_Operators (Int32);

   function Limit_Value (Value, Limit : Int32) return Int32 is
     (if Value > Limit then Limit elsif Value < -Limit then -Limit else Value);

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Position   : Int32 := 0;
      Velocity   : Int32 := 0;
      Integral   : Int32 := 0;
      Last_Error : Int32 := 0;
      Target     : Int32;
      Error      : Int32;
      Drive      : Int32;
      Answer     : Unsigned_32 := 0;
   begin
      for Round in 1 .. Rounds loop
         Target := (if Round mod 2 = 1 then 8000 else -8000);

         for Step in 1 .. 100 loop
            Error := Target - Position;
            Integral := Limit_Value (Integral + Error, 200_000);
            Drive := 600 * Error + 10 * Integral + 900 * (Error - Last_Error);
            Drive := Limit_Value (Shift_Right_Arithmetic (Drive, 10), 4000);
            Last_Error := Error;

            Velocity := Velocity + Shift_Right_Arithmetic (Drive - Velocity, 3);
            Position := Limit_Value (Position + Shift_Right_Arithmetic (Velocity, 4), 20_000);

            Answer := Answer * 31 + Unsigned_32'Mod (Position);
         end loop;
      end loop;

      return Answer;
   end Bench;

end Pid;
