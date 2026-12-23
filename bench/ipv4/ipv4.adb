package body Ipv4 is

   type Packet is array (Unsigned_8 range 0 .. 19) of Unsigned_8;

   Packets : array (Unsigned_8 range 0 .. 7) of Packet;

   function Get (P : Packet; I : Unsigned_8) return Unsigned_16 is
     (Shift_Left (Unsigned_16 (P (I)), 8) or Unsigned_16 (P (I + 1)));

   procedure Put (P : in out Packet; I : Unsigned_8; V : Unsigned_16) is
   begin
      P (I) := Unsigned_8 (Shift_Right (V, 8));
      P (I + 1) := Unsigned_8 (V and 16#FF#);
   end Put;

   function Checksum (P : Packet) return Unsigned_16 is
      Sum : Unsigned_32 := 0;
   begin
      for I in Unsigned_8 range 0 .. 9 loop
         Sum := Sum + Unsigned_32 (Get (P, I * 2));
      end loop;

      Sum := (Sum and 16#FFFF#) + Shift_Right (Sum, 16);
      Sum := (Sum and 16#FFFF#) + Shift_Right (Sum, 16);

      return not Unsigned_16 (Sum);
   end Checksum;

   procedure Seal (P : in out Packet) is
   begin
      Put (P, 10, 0);
      Put (P, 10, Checksum (P));
   end Seal;

   procedure Forward (P : in out Packet; Sent : out Boolean) is
   begin
      Sent := P (0) = 16#45# and then Get (P, 2) >= 20 and then Checksum (P) = 0
        and then P (8) >= 2;
      if Sent then
         P (8) := P (8) - 1;
         Seal (P);
      end if;
   end Forward;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Sum  : Unsigned_32 := 0;
      Sent : Boolean;
   begin
      for R in 1 .. Reps loop
         for I in Packets'Range loop
            for J in Packet'Range loop
               Packets (I) (J) := J * 13 + I;
            end loop;

            Packets (I) (0) := 16#45#;
            Put (Packets (I), 4, Unsigned_16 (Sum and 16#FFFF#));
            Packets (I) (8) := (if I = 5 then 1 else 64);
            Seal (Packets (I));
         end loop;

         for P of Packets loop
            Forward (P, Sent);
            Sum := Sum * 31 + (if Sent then 1 else 0);
            Sum := Sum + Unsigned_32 (Get (P, 10));
         end loop;
      end loop;

      return Sum;
   end Bench;

end Ipv4;
