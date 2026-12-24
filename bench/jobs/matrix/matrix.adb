package body Matrix is

   type Int64 is range -2 ** 63 .. 2 ** 63 - 1 with Size => 64;
   pragma Provide_Shift_Operators (Int64);
   type Fixed is range -2 ** 31 .. 2 ** 31 - 1 with Size => 32;
   type Index is range 0 .. 5;
   type Square is array (Index, Index) of Fixed;

   One : constant Fixed := 2 ** 16;

   Left    : Square;
   Right   : Square;
   Product : Square;

   procedure Multiply_Matrices is
      Dot_Product : Int64;
   begin
      for I in Index loop
         for J in Index loop
            Dot_Product := 0;

            for K in Index loop
               Dot_Product := Dot_Product + Int64 (Left (I, K)) * Int64 (Right (K, J));
            end loop;

            Product (I, J) := Fixed (Shift_Right_Arithmetic (Dot_Product, 16));
         end loop;
      end loop;
   end Multiply_Matrices;

   function Bench (Rounds : Unsigned_32) return Unsigned_32 is
      Answer : Unsigned_32 := 0;
   begin
      for I in Index loop
         for J in Index loop
            Left (I, J) := ((Fixed (I) * 5 + Fixed (J) * 3) mod 11 - 5) * 1800;
            Right (I, J) := (if I = J then One else 0);
         end loop;
      end loop;

      for Round in 1 .. Rounds loop
         Multiply_Matrices;

         for I in Index loop
            for J in Index loop
               Right (I, J) := Product (I, J) + (if I = J then One else 0);
               Answer := Answer * 31 + Unsigned_32'Mod (Product (I, J));
               Left (I, J) := Fixed (Answer and 16#3FFF#) - 16#2000#;
            end loop;
         end loop;
      end loop;

      return Answer;
   end Bench;

end Matrix;
