package body Fir is

   type Int32 is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   pragma Provide_Shift_Operators (Int32);
   type Int16 is range -2 ** 15 .. 2 ** 15 - 1 with Size => 16;
   type Samples is array (Unsigned_8 range <>) of Int16;

   Taps : constant Samples (0 .. 15) :=
     [-120, -310, -280, 410, 1890, 3950, 5870, 6970,
      6970, 5870, 3950, 1890, 410, -280, -310, -120];

   Input  : Samples (0 .. 79);
   Output : Samples (0 .. 63);

   procedure Filter is
      Sum : Int32;
   begin
      for N in Output'Range loop
         Sum := 2 ** 14;

         for T in Taps'Range loop
            Sum := Sum + Int32 (Taps (T)) * Int32 (Input (N + T));
         end loop;

         Sum := Shift_Right_Arithmetic (Sum, 15);
         Output (N) := Int16 (Int32'Max (-32768, Int32'Min (32767, Sum)));
      end loop;
   end Filter;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Seed : Unsigned_32 := 1;
      Sum  : Unsigned_32 := 0;
   begin
      for S of Input loop
         Seed := Seed * 1_103_515_245 + 12_345;
         S := Int16 (Int32 (Shift_Right (Seed, 16) and 16#7FFF#) - 16_384);
      end loop;

      for R in 1 .. Reps loop
         Filter;

         for V of Output loop
            Sum := Sum * 31 + Unsigned_32 (Unsigned_16'Mod (V));
         end loop;

         Input (Unsigned_8 ((R - 1) mod 64)) := Output (Unsigned_8 ((R + 6) mod 64));
      end loop;

      return Sum;
   end Bench;

end Fir;
