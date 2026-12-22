with Ada.Text_IO;
with Interfaces; use Interfaces;

procedure Bug is
   Velocity : Long_Float := 20_000.0;
   Bias     : Integer_16;
begin
   for Second in 1 .. 40 loop
      Velocity := Velocity + 500.0;
      Bias := Integer_16 (Velocity);
      Ada.Text_IO.Put_Line ("second" & Second'Image & Bias'Image);
   end loop;
end Bug;
