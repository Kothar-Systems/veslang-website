with Ada.Text_IO;

procedure Bug is
   type Newton_Seconds is new Long_Float;
   type Pound_Seconds is new Long_Float;

   type Firing is record
      Impulse : Pound_Seconds;
   end record;

   Total : Newton_Seconds := 0.0;
   Burn  : constant Firing := (Impulse => 100.0);
begin
   Total := Total + Burn.Impulse;
   Ada.Text_IO.Put_Line ("counted" & Total'Image);
end Bug;
