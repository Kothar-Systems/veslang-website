with Ada.Text_IO;

procedure Bug is
   Key : constant String := "tulip42";

   function Opens (Guess : String) return Boolean is (Guess = Key);
begin
   Ada.Text_IO.Put_Line (if Opens ("tulaaaa") then "open" else "shut");
end Bug;
