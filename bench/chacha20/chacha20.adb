package body Chacha20 is

   type Words is array (Unsigned_8 range 0 .. 15) of Unsigned_32;

   Input : Words :=
     [16#6170_7865#, 16#3320_646E#, 16#7962_2D32#, 16#6B20_6574#,
      16#0302_0100#, 16#0706_0504#, 16#0B0A_0908#, 16#0F0E_0D0C#,
      16#1312_1110#, 16#1716_1514#, 16#1B1A_1918#, 16#1F1E_1D1C#,
      16#0000_0001#, 16#0900_0000#, 16#4A00_0000#, 16#0000_0000#];

   Block : Words;

   procedure Run_Quarter_Round (A, B, C, D : in out Unsigned_32) with Inline is
   begin
      A := A + B;
      D := Rotate_Left (D xor A, 16);

      C := C + D;
      B := Rotate_Left (B xor C, 12);

      A := A + B;
      D := Rotate_Left (D xor A, 8);

      C := C + D;
      B := Rotate_Left (B xor C, 7);
   end Run_Quarter_Round;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
   begin
      for Round in 1 .. Rounds loop
         Block := Input;

         for Double_Round in 1 .. 10 loop
            Run_Quarter_Round (Block (0), Block (4), Block (8), Block (12));
            Run_Quarter_Round (Block (1), Block (5), Block (9), Block (13));
            Run_Quarter_Round (Block (2), Block (6), Block (10), Block (14));
            Run_Quarter_Round (Block (3), Block (7), Block (11), Block (15));

            Run_Quarter_Round (Block (0), Block (5), Block (10), Block (15));
            Run_Quarter_Round (Block (1), Block (6), Block (11), Block (12));
            Run_Quarter_Round (Block (2), Block (7), Block (8), Block (13));
            Run_Quarter_Round (Block (3), Block (4), Block (9), Block (14));
         end loop;

         for I in Block'Range loop
            Block (I) := Block (I) + Input (I);
         end loop;

         for I in Unsigned_8 range 0 .. 7 loop
            Input (I + 4) := Block (I);
         end loop;
      end loop;

      return Block (0);
   end Bench;

end Chacha20;
