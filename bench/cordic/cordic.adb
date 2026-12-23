package body Cordic is

   type Int32 is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   pragma Provide_Shift_Operators (Int32);

   Gain : constant := 163008219;

   Angles : constant array (0 .. 23) of Int32 :=
     [210828714, 124459457, 65760959, 33381290, 16755422, 8385879,
      4193963, 2097109, 1048571, 524287, 262144, 131072,
      65536, 32768, 16384, 8192, 4096, 2048,
      1024, 512, 256, 128, 64, 32];

   function Sine (Start : Int32) return Int32 is
      X      : Int32 := Gain;
      Y      : Int32 := 0;
      Angle  : Int32 := Start;
      Dx, Dy : Int32;
   begin
      for I in Angles'Range loop
         Dx := Shift_Right_Arithmetic (Y, I);
         Dy := Shift_Right_Arithmetic (X, I);

         if Angle >= 0 then
            X := X - Dx;
            Y := Y + Dy;
            Angle := Angle - Angles (I);
         else
            X := X + Dx;
            Y := Y - Dy;
            Angle := Angle + Angles (I);
         end if;
      end loop;

      return Y;
   end Sine;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Sum   : Unsigned_32 := 0;
      Angle : Int32;
   begin
      for R in 1 .. Reps loop
         Angle := -400_000_000 + Int32 (Sum and 16#FFFF#);

         for I in 1 .. 16 loop
            Sum := Sum * 31 + Unsigned_32'Mod (Sine (Angle));
            Angle := Angle + 50_000_000;
         end loop;
      end loop;

      return Sum;
   end Bench;

end Cordic;
