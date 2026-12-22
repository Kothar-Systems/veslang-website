with Ada.Text_IO;

procedure Bug is
   type Axle_Count is range 0 .. 255;
   Axles : Axle_Count := 0;
begin
   for Axle in 1 .. 256 loop
      Axles := Axles + 1;
   end loop;
   Ada.Text_IO.Put_Line ("axles:" & Axles'Image);
end Bug;
