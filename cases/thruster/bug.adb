with Ada.Text_IO;

procedure Bug is
   Is_Done : Boolean := False with Volatile, Export;
begin
   Ada.Text_IO.Put_Line ("thruster on");

   while not Is_Done loop
      null;
   end loop;

   Ada.Text_IO.Put_Line ("thruster off");
end Bug;
