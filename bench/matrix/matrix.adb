package body Matrix is

   type Int64 is range -2 ** 63 .. 2 ** 63 - 1 with Size => 64;
   pragma Provide_Shift_Operators (Int64);
   type Fixed is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   type Index is range 0 .. 5;
   type Square is array (Index, Index) of Fixed;

   One : constant Fixed := 2 ** 16;

   A, B, C : Square;

   procedure Multiply is
      Sum : Int64;
   begin
      for I in Index loop
         for J in Index loop
            Sum := 0;

            for K in Index loop
               Sum := Sum + Int64 (A (I, K)) * Int64 (B (K, J));
            end loop;

            C (I, J) := Fixed (Shift_Right_Arithmetic (Sum, 16));
         end loop;
      end loop;
   end Multiply;

   function Bench (Reps : Unsigned_32) return Unsigned_32 is
      Sum : Unsigned_32 := 0;
   begin
      for I in Index loop
         for J in Index loop
            A (I, J) := ((Fixed (I) * 5 + Fixed (J) * 3) mod 11 - 5) * 1800;
            B (I, J) := (if I = J then One else 0);
         end loop;
      end loop;

      for R in 1 .. Reps loop
         Multiply;

         for I in Index loop
            for J in Index loop
               B (I, J) := C (I, J) + (if I = J then One else 0);
               Sum := Sum * 31 + Unsigned_32'Mod (C (I, J));
            end loop;
         end loop;
      end loop;

      return Sum;
   end Bench;

end Matrix;
