package body Cordic is

   type Int32 is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   pragma Provide_Shift_Operators (Int32);

   Gain : constant := 163008219;

   Angles : constant array (0 .. 23) of Int32 :=
     [210828714, 124459457, 65760959, 33381290, 16755422, 8385879,
      4193963, 2097109, 1048571, 524287, 262144, 131072,
      65536, 32768, 16384, 8192, 4096, 2048,
      1024, 512, 256, 128, 64, 32];

   function Compute_Sine (Start : Int32) return Int32 is
      X        : Int32 := Gain;
      Y        : Int32 := 0;
      Angle    : Int32 := Start;
      X_Change : Int32;
      Y_Change : Int32;
   begin
      for I in Angles'Range loop
         X_Change := Shift_Right_Arithmetic (Y, I);
         Y_Change := Shift_Right_Arithmetic (X, I);

         if Angle >= 0 then
            X := X - X_Change;
            Y := Y + Y_Change;
            Angle := Angle - Angles (I);
         else
            X := X + X_Change;
            Y := Y - Y_Change;
            Angle := Angle + Angles (I);
         end if;
      end loop;

      return Y;
   end Compute_Sine;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Answer : Unsigned_32 := 0;
      Angle  : Int32;
   begin
      for Round in 1 .. Rounds loop
         Angle := -400_000_000 + Int32 (Answer and 16#FFFF#);

         for I in 1 .. 16 loop
            Answer := Answer * 31 + Unsigned_32'Mod (Compute_Sine (Angle));
            Angle := Angle + 50_000_000;
         end loop;
      end loop;

      return Answer;
   end Bench;

end Cordic;
