package body Heapsort is

   Data : array (Unsigned_8 range 0 .. 127) of Unsigned_16;

   procedure Sift_Down (First, Last : Unsigned_8) is
      Root  : Unsigned_8 := First;
      Child : Unsigned_8;
      Value : constant Unsigned_16 := Data (First);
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
   end Sift_Down;

   procedure Sort_Data is
      Largest : Unsigned_16;
   begin
      for I in reverse Unsigned_8 range 0 .. 63 loop
         Sift_Down (I, 127);
      end loop;

      for Last in reverse Unsigned_8 range 1 .. 127 loop
         Largest := Data (0);
         Data (0) := Data (Last);
         Data (Last) := Largest;

         Sift_Down (0, Last - 1);
      end loop;
   end Sort_Data;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Seed   : Unsigned_32 := 1;
      Answer : Unsigned_32 := 0;
   begin
      for Round in 1 .. Rounds loop
         for Item of Data loop
            Seed := Seed * 1_103_515_245 + 12_345;
            Item := Unsigned_16 (Shift_Right (Seed, 16));
         end loop;

         Sort_Data;

         for I in Unsigned_8 range 0 .. 7 loop
            Answer := Answer * 31 + Unsigned_32 (Data (I * 16));
         end loop;
      end loop;

      return Answer;
   end Bench;

end Heapsort;
