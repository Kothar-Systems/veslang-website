package body Cobs is

   type Bytes is array (Unsigned_8 range <>) of Unsigned_8;

   Data    : Bytes (0 .. 127);
   Coded   : Bytes (0 .. 129);
   Decoded : Bytes (0 .. 127);

   function Encode return Unsigned_8 is
      Mark : Unsigned_8 := 0;
      To   : Unsigned_8 := 1;
      Run  : Unsigned_8 := 1;
   begin
      for Byte of Data loop
         if Byte = 0 then
            Coded (Mark) := Run;
            Mark := To;
            Run := 1;
         else
            Coded (To) := Byte;
            Run := Run + 1;
         end if;

         To := To + 1;
      end loop;

      Coded (Mark) := Run;
      Coded (To) := 0;

      return To;
   end Encode;

   function Decode return Unsigned_8 is
      From : Unsigned_8 := 0;
      To   : Unsigned_8 := 0;
      Run  : Unsigned_8;
   begin
      while Coded (From) /= 0 loop
         Run := Coded (From);
         From := From + 1;

         for I in 2 .. Run loop
            Decoded (To) := Coded (From);
            To := To + 1;
            From := From + 1;
         end loop;

         if Coded (From) /= 0 then
            Decoded (To) := 0;
            To := To + 1;
         end if;
      end loop;

      return To;
   end Decode;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Sum   : Unsigned_32 := 0;
      First : Unsigned_8;
   begin
      for R in 1 .. Reps loop
         First := Unsigned_8 (Sum and 16#FF#);

         for I in Data'Range loop
            Data (I) := (I * 37 + First) and 16#1F#;
         end loop;

         Sum := Sum * 31 + Unsigned_32 (Encode);
         Sum := Sum * 31 + Unsigned_32 (Decode);

         for I in Data'Range loop
            Sum := Sum + Unsigned_32 (Coded (I) xor Decoded (I));
         end loop;
      end loop;

      return Sum;
   end Bench;

end Cobs;
