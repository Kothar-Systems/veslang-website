package body Sha256 is

   type Words is array (Unsigned_8 range <>) of Unsigned_32;

   Round_Constants : constant Words (0 .. 63) :=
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

   First_Hash : constant Words (0 .. 7) :=
     [16#6A09_E667#, 16#BB67_AE85#, 16#3C6E_F372#, 16#A54F_F53A#,
      16#510E_527F#, 16#9B05_688C#, 16#1F83_D9AB#, 16#5BE0_CD19#];

   Schedule : Words (0 .. 63);
   Hash     : Words (0 .. 7) := [others => 0];

   procedure Compress_Block is
      Working  : Words (0 .. 7) := Hash;
      Early    : Unsigned_32;
      Late     : Unsigned_32;
      Sigma0   : Unsigned_32;
      Sigma1   : Unsigned_32;
      Choice   : Unsigned_32;
      Majority : Unsigned_32;
      T1       : Unsigned_32;
   begin
      for I in Unsigned_8 range 16 .. 63 loop
         Early := Schedule (I - 15);
         Late := Schedule (I - 2);
         Sigma0 := Rotate_Right (Early, 7) xor Rotate_Right (Early, 18) xor Shift_Right (Early, 3);
         Sigma1 := Rotate_Right (Late, 17) xor Rotate_Right (Late, 19) xor Shift_Right (Late, 10);

         Schedule (I) := Schedule (I - 16) + Sigma0 + Schedule (I - 7) + Sigma1;
      end loop;

      for I in Schedule'Range loop
         Sigma1 := Rotate_Right (Working (4), 6)
           xor Rotate_Right (Working (4), 11)
           xor Rotate_Right (Working (4), 25);
         Choice := (Working (4) and Working (5)) xor ((not Working (4)) and Working (6));
         T1 := Working (7) + Sigma1 + Choice + Round_Constants (I) + Schedule (I);

         Sigma0 := Rotate_Right (Working (0), 2)
           xor Rotate_Right (Working (0), 13)
           xor Rotate_Right (Working (0), 22);
         Majority := (Working (0) and Working (1))
           xor (Working (0) and Working (2))
           xor (Working (1) and Working (2));

         for J in reverse Unsigned_8 range 1 .. 7 loop
            Working (J) := Working (J - 1);
         end loop;

         Working (4) := Working (4) + T1;
         Working (0) := T1 + Sigma0 + Majority;
      end loop;

      for I in Hash'Range loop
         Hash (I) := Hash (I) + Working (I);
      end loop;
   end Compress_Block;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
   begin
      for Round in 1 .. Rounds loop
         for I in Hash'Range loop
            Schedule (I) := Hash (I);
            Schedule (I + 8) := 0;
            Hash (I) := First_Hash (I);
         end loop;

         Schedule (8) := 16#8000_0000#;
         Schedule (15) := 256;

         Compress_Block;
      end loop;

      return Hash (0);
   end Bench;

end Sha256;
