package body Crc32 is

   type Bytes is array (Unsigned_8 range <>) of Unsigned_8;

   Table : constant array (Unsigned_32 range 0 .. 15) of Unsigned_32 :=
     [16#0000_0000#, 16#1DB7_1064#, 16#3B6E_20C8#, 16#26D9_30AC#, 16#76DC_4190#,
      16#6B6B_51F4#, 16#4DB2_6158#, 16#5005_713C#, 16#EDB8_8320#, 16#F00F_9344#,
      16#D6D6_A3E8#, 16#CB61_B38C#, 16#9B64_C2B0#, 16#86D3_D2D4#, 16#A00A_E278#,
      16#BDBD_F21C#];

   Data : Bytes (0 .. 255);

   function Compute_Crc32 (Data : Bytes) return Unsigned_32 is
      Crc : Unsigned_32 := 16#FFFF_FFFF#;
   begin
      for Byte of Data loop
         Crc := Crc xor Unsigned_32 (Byte);

         for Half in 1 .. 2 loop
            Crc := Shift_Right (Crc, 4) xor Table (Crc and 15);
         end loop;
      end loop;

      return not Crc;
   end Compute_Crc32;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Crc : Unsigned_32 := 0;
   begin
      for I in Data'Range loop
         Data (I) := I * 7 + 3;
      end loop;

      for Round in 1 .. Rounds loop
         Data (0) := Unsigned_8 (Crc and 16#FF#);
         Crc := Compute_Crc32 (Data);
      end loop;

      return Crc;
   end Bench;

end Crc32;
