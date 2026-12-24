package body Cobs is

   type Bytes is array (Natural range <>) of Unsigned_8;

   Data    : Bytes (0 .. 127);
   Coded   : Bytes (0 .. 129);
   Decoded : Bytes (0 .. 127);

   function Encode_Data return Natural is
      Count_Place : Natural := 0;
      Count       : Unsigned_8 := 1;
   begin
      for I in Data'Range loop
         if Data (I) = 0 then
            Coded (Count_Place) := Count;
            Count_Place := I + 1;
            Count := 1;
         else
            Coded (I + 1) := Data (I);
            Count := Count + 1;
         end if;
      end loop;

      Coded (Count_Place) := Count;
      Coded (Coded'Last) := 0;

      return Coded'Last;
   end Encode_Data;

   function Decode_Data return Natural is
      Read_Place  : Natural := 0;
      Write_Place : Natural := 0;
      Count       : Unsigned_8;
   begin
      while Coded (Read_Place) /= 0 loop
         Count := Coded (Read_Place);
         Read_Place := Read_Place + 1;

         for I in 2 .. Count loop
            Decoded (Write_Place) := Coded (Read_Place);
            Write_Place := Write_Place + 1;
            Read_Place := Read_Place + 1;
         end loop;

         if Coded (Read_Place) /= 0 then
            Decoded (Write_Place) := 0;
            Write_Place := Write_Place + 1;
         end if;
      end loop;

      return Write_Place;
   end Decode_Data;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Seed   : Unsigned_32 := 1;
      Answer : Unsigned_32 := 0;
   begin
      for Round in 1 .. Rounds loop
         for Byte of Data loop
            Seed := Seed * 1_103_515_245 + 12_345;
            Byte := Unsigned_8 (Shift_Right (Seed, 16) and 16#0F#);
         end loop;

         Answer := Answer * 31 + Unsigned_32 (Encode_Data);
         Answer := Answer * 31 + Unsigned_32 (Decode_Data);

         for I in Data'Range loop
            Answer := Answer + Unsigned_32 (Coded (I) xor Decoded (I));
         end loop;
      end loop;

      return Answer;
   end Bench;

end Cobs;
