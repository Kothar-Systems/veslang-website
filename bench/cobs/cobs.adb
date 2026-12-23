package body Cobs is

   type Bytes is array (Unsigned_8 range <>) of Unsigned_8;

   Data    : Bytes (0 .. 127);
   Coded   : Bytes (0 .. 129);
   Decoded : Bytes (0 .. 127);

   function Encode_Data return Unsigned_8 is
      Count_Place : Unsigned_8 := 0;
      Write_Place : Unsigned_8 := 1;
      Count       : Unsigned_8 := 1;
   begin
      for Byte of Data loop
         if Byte = 0 then
            Coded (Count_Place) := Count;
            Count_Place := Write_Place;
            Count := 1;
         else
            Coded (Write_Place) := Byte;
            Count := Count + 1;
         end if;

         Write_Place := Write_Place + 1;
      end loop;

      Coded (Count_Place) := Count;
      Coded (Write_Place) := 0;

      return Write_Place;
   end Encode_Data;

   function Decode_Data return Unsigned_8 is
      Read_Place  : Unsigned_8 := 0;
      Write_Place : Unsigned_8 := 0;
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
      Answer : Unsigned_32 := 0;
      First  : Unsigned_8;
   begin
      for Round in 1 .. Rounds loop
         First := Unsigned_8 (Answer and 16#FF#);

         for I in Data'Range loop
            Data (I) := (I * 37 + First) and 16#1F#;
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
