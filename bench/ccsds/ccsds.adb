package body Ccsds is

   Payload : constant := 48;
   Size    : constant := 6 + Payload + 2;
   Apid    : constant := 16#123#;

   Packet : array (Unsigned_8 range 0 .. Size - 1) of Unsigned_8;

   function Crc16 (Count : Unsigned_8) return Unsigned_16 is
      Crc : Unsigned_16 := 16#FFFF#;
   begin
      for I in 0 .. Count - 1 loop
         Crc := Crc xor Shift_Left (Unsigned_16 (Packet (I)), 8);

         for K in 1 .. 8 loop
            if (Crc and 16#8000#) /= 0 then
               Crc := Shift_Left (Crc, 1) xor 16#1021#;
            else
               Crc := Shift_Left (Crc, 1);
            end if;
         end loop;
      end loop;

      return Crc;
   end Crc16;

   procedure Put (I : Unsigned_8; V : Unsigned_16) is
   begin
      Packet (I) := Unsigned_8 (Shift_Right (V, 8));
      Packet (I + 1) := Unsigned_8 (V and 16#FF#);
   end Put;

   function Get (I : Unsigned_8) return Unsigned_16 is
     (Shift_Left (Unsigned_16 (Packet (I)), 8) or Unsigned_16 (Packet (I + 1)));

   procedure Build (Sequence : Unsigned_16; Seed : Unsigned_8) is
   begin
      Put (0, 16#0800# or Apid);
      Put (2, 16#C000# or (Sequence and 16#3FFF#));
      Put (4, Payload + 1);

      for I in Unsigned_8 range 0 .. Payload - 1 loop
         Packet (6 + I) := I * 5 + Seed;
      end loop;

      Put (Size - 2, Crc16 (Size - 2));
   end Build;

   function Accepted (Sequence : Unsigned_16) return Unsigned_16 is
     (if Crc16 (Size) = 0
        and then Shift_Right (Packet (0), 5) = 0
        and then (Get (0) and 16#7FF#) = Apid
        and then (Get (2) and 16#3FFF#) = (Sequence and 16#3FFF#)
        and then Get (4) = Payload + 1
      then Get (Size - 2) else 0);

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Sum      : Unsigned_32 := 0;
      Sequence : Unsigned_16 := 0;
   begin
      for R in 1 .. Reps loop
         Build (Sequence, Unsigned_8 (Sum and 16#FF#));
         Sum := Sum * 31 + Unsigned_32 (Accepted (Sequence));
         Sequence := Sequence + 1;
      end loop;

      return Sum;
   end Bench;

end Ccsds;
