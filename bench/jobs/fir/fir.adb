package body Fir is

   type Int32 is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   pragma Provide_Shift_Operators (Int32);
   type Int16 is range -2 ** 15 .. 2 ** 15 - 1 with Size => 16;
   type Samples is array (Unsigned_8 range <>) of Int16;

   Taps : constant Samples (0 .. 15) :=
     [-120, -310, -280, 410, 1890, 3950, 5870, 6970,
      6970, 5870, 3950, 1890, 410, -280, -310, -120];

   Input    : Samples (0 .. 79);
   Filtered : Samples (0 .. 63);

   procedure Filter_Samples is
      Weighted_Sum : Int32;
   begin
      for I in Filtered'Range loop
         Weighted_Sum := 2 ** 14;

         for J in Taps'Range loop
            Weighted_Sum := Weighted_Sum + Int32 (Taps (J)) * Int32 (Input (I + J));
         end loop;

         Weighted_Sum := Shift_Right_Arithmetic (Weighted_Sum, 15);
         Filtered (I) := Int16 (Int32'Max (-32768, Int32'Min (32767, Weighted_Sum)));
      end loop;
   end Filter_Samples;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Seed   : Unsigned_32 := 1;
      Answer : Unsigned_32 := 0;
   begin
      for Sample of Input loop
         Seed := Seed * 1_103_515_245 + 12_345;
         Sample := Int16 (Int32 (Shift_Right (Seed, 16) and 16#7FFF#) - 16_384);
      end loop;

      for Round in 1 .. Rounds loop
         Filter_Samples;

         for Sample of Filtered loop
            Answer := Answer * 31 + Unsigned_32 (Unsigned_16'Mod (Sample));
         end loop;

         Input (Unsigned_8 ((Round - 1) mod 64)) := Filtered (Unsigned_8 ((Round + 6) mod 64));
      end loop;

      return Answer;
   end Bench;

end Fir;
