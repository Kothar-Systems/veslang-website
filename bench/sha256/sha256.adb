package body Sha256 is

   type Words is array (Unsigned_8 range <>) of Unsigned_32;

   K : constant Words (0 .. 63) :=
     [16#428A_2F98#, 16#7137_4491#, 16#B5C0_FBCF#, 16#E9B5_DBA5#, 16#3956_C25B#,
      16#59F1_11F1#, 16#923F_82A4#, 16#AB1C_5ED5#, 16#D807_AA98#, 16#1283_5B01#,
      16#2431_85BE#, 16#550C_7DC3#, 16#72BE_5D74#, 16#80DE_B1FE#, 16#9BDC_06A7#,
      16#C19B_F174#, 16#E49B_69C1#, 16#EFBE_4786#, 16#0FC1_9DC6#, 16#240C_A1CC#,
      16#2DE9_2C6F#, 16#4A74_84AA#, 16#5CB0_A9DC#, 16#76F9_88DA#, 16#983E_5152#,
      16#A831_C66D#, 16#B003_27C8#, 16#BF59_7FC7#, 16#C6E0_0BF3#, 16#D5A7_9147#,
      16#06CA_6351#, 16#1429_2967#, 16#27B7_0A85#, 16#2E1B_2138#, 16#4D2C_6DFC#,
      16#5338_0D13#, 16#650A_7354#, 16#766A_0ABB#, 16#81C2_C92E#, 16#9272_2C85#,
      16#A2BF_E8A1#, 16#A81A_664B#, 16#C24B_8B70#, 16#C76C_51A3#, 16#D192_E819#,
      16#D699_0624#, 16#F40E_3585#, 16#106A_A070#, 16#19A4_C116#, 16#1E37_6C08#,
      16#2748_774C#, 16#34B0_BCB5#, 16#391C_0CB3#, 16#4ED8_AA4A#, 16#5B9C_CA4F#,
      16#682E_6FF3#, 16#748F_82EE#, 16#78A5_636F#, 16#84C8_7814#, 16#8CC7_0208#,
      16#90BE_FFFA#, 16#A450_6CEB#, 16#BEF9_A3F7#, 16#C671_78F2#];

   Start : constant Words (0 .. 7) :=
     [16#6A09_E667#, 16#BB67_AE85#, 16#3C6E_F372#, 16#A54F_F53A#,
      16#510E_527F#, 16#9B05_688C#, 16#1F83_D9AB#, 16#5BE0_CD19#];

   W : Words (0 .. 63);
   H : Words (0 .. 7) := [others => 0];

   procedure Compress is
      V      : Words (0 .. 7) := H;
      A, B   : Unsigned_32;
      S0, S1 : Unsigned_32;
      Choose : Unsigned_32;
      Major  : Unsigned_32;
      T      : Unsigned_32;
   begin
      for I in Unsigned_8 range 16 .. 63 loop
         A := W (I - 15);
         B := W (I - 2);
         S0 := Rotate_Right (A, 7) xor Rotate_Right (A, 18) xor Shift_Right (A, 3);
         S1 := Rotate_Right (B, 17) xor Rotate_Right (B, 19) xor Shift_Right (B, 10);
         W (I) := W (I - 16) + S0 + W (I - 7) + S1;
      end loop;

      for I in W'Range loop
         S1 := Rotate_Right (V (4), 6) xor Rotate_Right (V (4), 11) xor Rotate_Right (V (4), 25);
         Choose := (V (4) and V (5)) xor ((not V (4)) and V (6));
         T := V (7) + S1 + Choose + K (I) + W (I);
         S0 := Rotate_Right (V (0), 2) xor Rotate_Right (V (0), 13) xor Rotate_Right (V (0), 22);
         Major := (V (0) and V (1)) xor (V (0) and V (2)) xor (V (1) and V (2));

         for J in reverse Unsigned_8 range 1 .. 7 loop
            V (J) := V (J - 1);
         end loop;

         V (4) := V (4) + T;
         V (0) := T + S0 + Major;
      end loop;

      for I in H'Range loop
         H (I) := H (I) + V (I);
      end loop;
   end Compress;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
   begin
      for R in 1 .. Reps loop
         for I in H'Range loop
            W (I) := H (I);
            W (I + 8) := 0;
            H (I) := Start (I);
         end loop;

         W (8) := 16#8000_0000#;
         W (15) := 256;
         Compress;
      end loop;

      return H (0);
   end Bench;

end Sha256;
