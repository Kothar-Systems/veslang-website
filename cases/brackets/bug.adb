with Ada.Text_IO;

procedure Bug is
   type Text_Access is access String;
   Text : constant Text_Access := new String'(1 .. 1_000_000 => '[');

   function Depth (At_Index : Positive) return Natural is
      Name : String (1 .. 64) := [others => ' '];
   begin
      if At_Index > Text'Last or else Text (At_Index) /= '[' then
         return 0;
      end if;
      Name (1) := Text (At_Index);
      return Depth (At_Index + 1) + (if Name (1) = '[' then 1 else 0);
   end Depth;
begin
   Ada.Text_IO.Put_Line ("depth:" & Depth (1)'Image);
end Bug;
