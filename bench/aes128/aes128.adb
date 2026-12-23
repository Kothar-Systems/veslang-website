package body Aes128 is

   type Bytes is array (Unsigned_8 range <>) of Unsigned_8;

   Sbox : constant Bytes (0 .. 255) :=
     [16#63#, 16#7C#, 16#77#, 16#7B#, 16#F2#, 16#6B#, 16#6F#, 16#C5#, 16#30#, 16#01#,
      16#67#, 16#2B#, 16#FE#, 16#D7#, 16#AB#, 16#76#, 16#CA#, 16#82#, 16#C9#, 16#7D#,
      16#FA#, 16#59#, 16#47#, 16#F0#, 16#AD#, 16#D4#, 16#A2#, 16#AF#, 16#9C#, 16#A4#,
      16#72#, 16#C0#, 16#B7#, 16#FD#, 16#93#, 16#26#, 16#36#, 16#3F#, 16#F7#, 16#CC#,
      16#34#, 16#A5#, 16#E5#, 16#F1#, 16#71#, 16#D8#, 16#31#, 16#15#, 16#04#, 16#C7#,
      16#23#, 16#C3#, 16#18#, 16#96#, 16#05#, 16#9A#, 16#07#, 16#12#, 16#80#, 16#E2#,
      16#EB#, 16#27#, 16#B2#, 16#75#, 16#09#, 16#83#, 16#2C#, 16#1A#, 16#1B#, 16#6E#,
      16#5A#, 16#A0#, 16#52#, 16#3B#, 16#D6#, 16#B3#, 16#29#, 16#E3#, 16#2F#, 16#84#,
      16#53#, 16#D1#, 16#00#, 16#ED#, 16#20#, 16#FC#, 16#B1#, 16#5B#, 16#6A#, 16#CB#,
      16#BE#, 16#39#, 16#4A#, 16#4C#, 16#58#, 16#CF#, 16#D0#, 16#EF#, 16#AA#, 16#FB#,
      16#43#, 16#4D#, 16#33#, 16#85#, 16#45#, 16#F9#, 16#02#, 16#7F#, 16#50#, 16#3C#,
      16#9F#, 16#A8#, 16#51#, 16#A3#, 16#40#, 16#8F#, 16#92#, 16#9D#, 16#38#, 16#F5#,
      16#BC#, 16#B6#, 16#DA#, 16#21#, 16#10#, 16#FF#, 16#F3#, 16#D2#, 16#CD#, 16#0C#,
      16#13#, 16#EC#, 16#5F#, 16#97#, 16#44#, 16#17#, 16#C4#, 16#A7#, 16#7E#, 16#3D#,
      16#64#, 16#5D#, 16#19#, 16#73#, 16#60#, 16#81#, 16#4F#, 16#DC#, 16#22#, 16#2A#,
      16#90#, 16#88#, 16#46#, 16#EE#, 16#B8#, 16#14#, 16#DE#, 16#5E#, 16#0B#, 16#DB#,
      16#E0#, 16#32#, 16#3A#, 16#0A#, 16#49#, 16#06#, 16#24#, 16#5C#, 16#C2#, 16#D3#,
      16#AC#, 16#62#, 16#91#, 16#95#, 16#E4#, 16#79#, 16#E7#, 16#C8#, 16#37#, 16#6D#,
      16#8D#, 16#D5#, 16#4E#, 16#A9#, 16#6C#, 16#56#, 16#F4#, 16#EA#, 16#65#, 16#7A#,
      16#AE#, 16#08#, 16#BA#, 16#78#, 16#25#, 16#2E#, 16#1C#, 16#A6#, 16#B4#, 16#C6#,
      16#E8#, 16#DD#, 16#74#, 16#1F#, 16#4B#, 16#BD#, 16#8B#, 16#8A#, 16#70#, 16#3E#,
      16#B5#, 16#66#, 16#48#, 16#03#, 16#F6#, 16#0E#, 16#61#, 16#35#, 16#57#, 16#B9#,
      16#86#, 16#C1#, 16#1D#, 16#9E#, 16#E1#, 16#F8#, 16#98#, 16#11#, 16#69#, 16#D9#,
      16#8E#, 16#94#, 16#9B#, 16#1E#, 16#87#, 16#E9#, 16#CE#, 16#55#, 16#28#, 16#DF#,
      16#8C#, 16#A1#, 16#89#, 16#0D#, 16#BF#, 16#E6#, 16#42#, 16#68#, 16#41#, 16#99#,
      16#2D#, 16#0F#, 16#B0#, 16#54#, 16#BB#, 16#16#];

   Keys  : Bytes (0 .. 175);
   State : Bytes (0 .. 15);

   function Twice (X : Unsigned_8) return Unsigned_8 is
     (Shift_Left (X, 1) xor Shift_Right (X, 7) * 16#1B#);

   procedure Expand is
      Rcon  : Unsigned_8 := 1;
      T     : Bytes (0 .. 3);
      First : Unsigned_8;
      Place : Unsigned_8 := 16;
   begin
      for I in Unsigned_8 range 0 .. 15 loop
         Keys (I) := I;
      end loop;

      while Place < 176 loop
         for J in T'Range loop
            T (J) := Keys (Place - 4 + J);
         end loop;

         if Place mod 16 = 0 then
            First := T (0);
            T (0) := Sbox (T (1)) xor Rcon;
            T (1) := Sbox (T (2));
            T (2) := Sbox (T (3));
            T (3) := Sbox (First);
            Rcon := Twice (Rcon);
         end if;

         for J in T'Range loop
            Keys (Place + J) := Keys (Place + J - 16) xor T (J);
         end loop;

         Place := Place + 4;
      end loop;
   end Expand;

   procedure Add_Key (Round : Unsigned_8) is
   begin
      for I in State'Range loop
         State (I) := State (I) xor Keys (Round * 16 + I);
      end loop;
   end Add_Key;

   procedure Shift_And_Substitute is
      From : constant Bytes (0 .. 15) := State;
   begin
      for I in State'Range loop
         State (I) := Sbox (From (I * 5 mod 16));
      end loop;
   end Shift_And_Substitute;

   procedure Mix_Columns is
      A, B, D, E, Whole : Unsigned_8;
      C : Unsigned_8 := 0;
   begin
      while C < 16 loop
         A := State (C);
         B := State (C + 1);
         D := State (C + 2);
         E := State (C + 3);
         Whole := A xor B xor D xor E;
         State (C) := A xor Whole xor Twice (A xor B);
         State (C + 1) := B xor Whole xor Twice (B xor D);
         State (C + 2) := D xor Whole xor Twice (D xor E);
         State (C + 3) := E xor Whole xor Twice (E xor A);
         C := C + 4;
      end loop;
   end Mix_Columns;

   procedure Encrypt is
   begin
      Add_Key (0);

      for Round in Unsigned_8 range 1 .. 9 loop
         Shift_And_Substitute;
         Mix_Columns;
         Add_Key (Round);
      end loop;

      Shift_And_Substitute;
      Add_Key (10);
   end Encrypt;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Result : Unsigned_32 := 0;
   begin
      Expand;

      for I in State'Range loop
         State (I) := I * 17;
      end loop;

      for R in 1 .. Reps loop
         Encrypt;
      end loop;

      for I in Unsigned_8 range 0 .. 3 loop
         Result := Shift_Left (Result, 8) or Unsigned_32 (State (I));
      end loop;

      return Result;
   end Bench;

end Aes128;
