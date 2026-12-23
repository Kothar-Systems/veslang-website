package body Chacha20 is

   type Words is array (Unsigned_8 range 0 .. 15) of Unsigned_32;

   Input : Words :=
     [16#6170_7865#, 16#3320_646E#, 16#7962_2D32#, 16#6B20_6574#,
      16#0302_0100#, 16#0706_0504#, 16#0B0A_0908#, 16#0F0E_0D0C#,
      16#1312_1110#, 16#1716_1514#, 16#1B1A_1918#, 16#1F1E_1D1C#,
      16#0000_0001#, 16#0900_0000#, 16#4A00_0000#, 16#0000_0000#];

   X : Words;

   procedure Quarter (A, B, C, D : in out Unsigned_32) with Inline is
   begin
      A := A + B;
      D := Rotate_Left (D xor A, 16);
      C := C + D;
      B := Rotate_Left (B xor C, 12);
      A := A + B;
      D := Rotate_Left (D xor A, 8);
      C := C + D;
      B := Rotate_Left (B xor C, 7);
   end Quarter;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
   begin
      for R in 1 .. Reps loop
         X := Input;

         for Double_Round in 1 .. 10 loop
            Quarter (X (0), X (4), X (8), X (12));
            Quarter (X (1), X (5), X (9), X (13));
            Quarter (X (2), X (6), X (10), X (14));
            Quarter (X (3), X (7), X (11), X (15));
            Quarter (X (0), X (5), X (10), X (15));
            Quarter (X (1), X (6), X (11), X (12));
            Quarter (X (2), X (7), X (8), X (13));
            Quarter (X (3), X (4), X (9), X (14));
         end loop;

         for I in X'Range loop
            X (I) := X (I) + Input (I);
         end loop;

         for I in Unsigned_8 range 0 .. 7 loop
            Input (I + 4) := X (I);
         end loop;
      end loop;

      return X (0);
   end Bench;

end Chacha20;
