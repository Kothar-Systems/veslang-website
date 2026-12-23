with Ada.Text_IO;

procedure Bug is
   type Text_Access is access String;
   Text : constant Text_Access := new String'(1 .. 10_000_000 => '[');

   function Skip_Pair (Start : Positive) return Positive is
      Place : Positive := Start + 1;
   begin
      if Text (Start) /= '[' then
         return Place;
      end if;

      while Place <= Text'Last and then Text (Place) /= ']' loop
         Place := Skip_Pair (Place);
      end loop;

      return Place + 1;
   end Skip_Pair;
begin
   Ada.Text_IO.Put_Line ("read" & Skip_Pair (1)'Image);
end Bug;
