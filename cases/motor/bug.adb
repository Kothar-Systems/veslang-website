with Ada.Text_IO;

procedure Bug is
   type Pin is limited record
      High : Boolean := False;
   end record;

   PA5   : aliased Pin;
   Motor : constant access Pin := PA5'Access;
   Lamp  : constant access Pin := PA5'Access;
begin
   Motor.High := True;
   Lamp.High := False;
   Ada.Text_IO.Put_Line ("motor pin: " & Motor.High'Image);
end Bug;
