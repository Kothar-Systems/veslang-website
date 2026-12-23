with Ada.Command_Line; use Ada.Command_Line;
with Ada.Text_IO;

procedure Bug is
   Key   : constant String := (if Argument_Count > 0 then Argument (1) else "tulip42");
   Steps : Natural := 0;

   function Opens (Guess : String) return Boolean is
   begin
      for Place in Guess'Range loop
         Steps := Steps + 1;

         if Guess (Place) /= Key (Place) then
            return False;
         end if;
      end loop;

      return True;
   end Opens;

   procedure Try (Guess : String) is
      Open : constant Boolean := Opens (Guess);
   begin
      Ada.Text_IO.Put_Line (Guess & Steps'Image & " steps" & (if Open then ", open" else ""));
      Steps := 0;
   end Try;
begin
   Try ("aaaaaaa");
   Try ("taaaaaa");
   Try ("tulaaaa");
end Bug;
