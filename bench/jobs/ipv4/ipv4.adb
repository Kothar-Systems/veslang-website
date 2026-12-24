package body Ipv4 is

   type Packet_Bytes is array (Unsigned_8 range 0 .. 19) of Unsigned_8;

   Packets : array (Unsigned_8 range 0 .. 7) of Packet_Bytes;

   function Read_Word (Packet : Packet_Bytes; Place : Unsigned_8) return Unsigned_16 is
     (Shift_Left (Unsigned_16 (Packet (Place)), 8) or Unsigned_16 (Packet (Place + 1)));

   procedure Write_Word
     (Packet : in out Packet_Bytes;
      Place  : Unsigned_8;
      Value  : Unsigned_16)
   is
   begin
      Packet (Place) := Unsigned_8 (Shift_Right (Value, 8));
      Packet (Place + 1) := Unsigned_8 (Value and 16#FF#);
   end Write_Word;

   function Compute_Checksum (Packet : Packet_Bytes) return Unsigned_16 is
      Sum_Of_Words : Unsigned_32 := 0;
   begin
      for I in Unsigned_8 range 0 .. 9 loop
         Sum_Of_Words := Sum_Of_Words + Unsigned_32 (Read_Word (Packet, I * 2));
      end loop;

      Sum_Of_Words := (Sum_Of_Words and 16#FFFF#) + Shift_Right (Sum_Of_Words, 16);
      Sum_Of_Words := (Sum_Of_Words and 16#FFFF#) + Shift_Right (Sum_Of_Words, 16);

      return not Unsigned_16 (Sum_Of_Words);
   end Compute_Checksum;

   procedure Seal_Header (Packet : in out Packet_Bytes) is
   begin
      Write_Word (Packet, 10, 0);
      Write_Word (Packet, 10, Compute_Checksum (Packet));
   end Seal_Header;

   procedure Forward_Packet (Packet : in out Packet_Bytes; Is_Sent : out Boolean) is
   begin
      Is_Sent := Packet (0) = 16#45#
        and then Read_Word (Packet, 2) >= 20
        and then Compute_Checksum (Packet) = 0
        and then Packet (8) >= 2;

      if Is_Sent then
         Packet (8) := Packet (8) - 1;
         Seal_Header (Packet);
      end if;
   end Forward_Packet;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Answer  : Unsigned_32 := 0;
      Is_Sent : Boolean;
   begin
      for Round in 1 .. Rounds loop
         for I in Packets'Range loop
            for J in Packet_Bytes'Range loop
               Packets (I) (J) := J * 13 + I + Unsigned_8 (Answer and 16#FF#);
            end loop;

            Packets (I) (0) := 16#45#;
            Write_Word (Packets (I), 4, Unsigned_16 (Answer and 16#FFFF#));
            Packets (I) (8) := (if I = 5 then 1 else 64);

            Seal_Header (Packets (I));
         end loop;

         for Packet of Packets loop
            Forward_Packet (Packet, Is_Sent);
            Answer := Answer * 31 + (if Is_Sent then 1 else 0);
            Answer := Answer + Unsigned_32 (Read_Word (Packet, 10));
         end loop;
      end loop;

      return Answer;
   end Bench;

end Ipv4;
