with Ada.Command_Line; use Ada.Command_Line;
with Ada.Text_IO;

procedure Bug is
   Key   : constant String := (if Argument_Count > 0 then Argument (1) else "tulip42");
   Steps : Natural := 0;

   function Opens_Lock (Guess : String) return Boolean is
   begin
      for Place in Guess'Range loop
         Steps := Steps + 1;

         if Guess (Place) /= Key (Place) then
            return False;
         end if;
      end loop;

      return True;
   end Opens_Lock;

   procedure Try_Guess (Guess : String) is
      Is_Open : constant Boolean := Opens_Lock (Guess);
   begin
      Ada.Text_IO.Put_Line (Guess & Steps'Image & " steps" & (if Is_Open then ", open" else ""));
      Steps := 0;
   end Try_Guess;
begin
   Try_Guess ("aaaaaaa");
   Try_Guess ("taaaaaa");
   Try_Guess ("tulaaaa");
end Bug;
