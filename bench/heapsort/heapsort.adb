package body Heapsort is

   Data : array (Unsigned_8 range 0 .. 127) of Unsigned_16;

   procedure Sift (From, Last : Unsigned_8) is
      Root  : Unsigned_8 := From;
      Child : Unsigned_8;
      Value : constant Unsigned_16 := Data (From);
   begin
      while Root * 2 + 1 <= Last loop
         Child := Root * 2 + 1;

         if Child < Last and then Data (Child + 1) > Data (Child) then
            Child := Child + 1;
         end if;

         exit when Data (Child) <= Value;
         Data (Root) := Data (Child);
         Root := Child;
      end loop;

      Data (Root) := Value;
   end Sift;

   procedure Sort is
      Top : Unsigned_16;
   begin
      for I in reverse Unsigned_8 range 0 .. 63 loop
         Sift (I, 127);
      end loop;

      for Last in reverse Unsigned_8 range 1 .. 127 loop
         Top := Data (0);
         Data (0) := Data (Last);
         Data (Last) := Top;
         Sift (0, Last - 1);
      end loop;
   end Sort;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Seed : Unsigned_32 := 1;
      Sum  : Unsigned_32 := 0;
   begin
      for R in 1 .. Reps loop
         for V of Data loop
            Seed := Seed * 1_103_515_245 + 12_345;
            V := Unsigned_16 (Shift_Right (Seed, 16));
         end loop;

         Sort;

         for I in Unsigned_8 range 0 .. 7 loop
            Sum := Sum * 31 + Unsigned_32 (Data (I * 16));
         end loop;
      end loop;

      return Sum;
   end Bench;

end Heapsort;
