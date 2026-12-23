with Ada.Text_IO;

procedure Bug is
   type Command is (Stop, Forward, Brake);

   function Find_Power (Given : Command) return Natural is
     (case Given is
         when Stop    => 0,
         when Forward => 200);
begin
   Ada.Text_IO.Put_Line ("power:" & Find_Power (Brake)'Image);
end Bug;
