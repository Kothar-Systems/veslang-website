package body Ccsds is

   Payload_Size : constant := 48;
   Packet_Size  : constant := 6 + Payload_Size + 2;
   Apid         : constant := 16#123#;

   Packet : array (Unsigned_8 range 0 .. Packet_Size - 1) of Unsigned_8;

   function Compute_Crc16 (Count : Unsigned_8) return Unsigned_16 is
      Crc : Unsigned_16 := 16#FFFF#;
   begin
      for I in 0 .. Count - 1 loop
         Crc := Crc xor Shift_Left (Unsigned_16 (Packet (I)), 8);

         for Bit in 1 .. 8 loop
            if (Crc and 16#8000#) /= 0 then
               Crc := Shift_Left (Crc, 1) xor 16#1021#;
            else
               Crc := Shift_Left (Crc, 1);
            end if;
         end loop;
      end loop;

      return Crc;
   end Compute_Crc16;

   procedure Write_Word (Place : Unsigned_8; Value : Unsigned_16) is
   begin
      Packet (Place) := Unsigned_8 (Shift_Right (Value, 8));
      Packet (Place + 1) := Unsigned_8 (Value and 16#FF#);
   end Write_Word;

   function Read_Word (Place : Unsigned_8) return Unsigned_16 is
     (Shift_Left (Unsigned_16 (Packet (Place)), 8) or Unsigned_16 (Packet (Place + 1)));

   procedure Build_Packet (Sequence : Unsigned_16; Seed : Unsigned_8) is
   begin
      Write_Word (0, 16#0800# or Apid);
      Write_Word (2, 16#C000# or (Sequence and 16#3FFF#));
      Write_Word (4, Payload_Size + 1);

      for I in Unsigned_8 range 0 .. Payload_Size - 1 loop
         Packet (6 + I) := I * 5 + Seed;
      end loop;

      Write_Word (Packet_Size - 2, Compute_Crc16 (Packet_Size - 2));
   end Build_Packet;

   function Accept_Packet (Sequence : Unsigned_16) return Unsigned_16 is
     (if Compute_Crc16 (Packet_Size) = 0
        and then Shift_Right (Packet (0), 5) = 0
        and then (Read_Word (0) and 16#7FF#) = Apid
        and then (Read_Word (2) and 16#3FFF#) = (Sequence and 16#3FFF#)
        and then Read_Word (4) = Payload_Size + 1
      then Read_Word (Packet_Size - 2) else 0);

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Answer   : Unsigned_32 := 0;
      Sequence : Unsigned_16 := 0;
   begin
      for Round in 1 .. Rounds loop
         Build_Packet (Sequence, Unsigned_8 (Answer and 16#FF#));
         Answer := Answer * 31 + Unsigned_32 (Accept_Packet (Sequence));
         Sequence := Sequence + 1;
      end loop;

      return Answer;
   end Bench;

end Ccsds;
