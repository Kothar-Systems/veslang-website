with Counters;
with Ada.Text_IO;

procedure Bug is
   Counted : Natural := 0;
begin
   Counters.Start;

   while Counters.Happened < 20_000 loop
      Counted := Counted + Counters.Hits;
      Counters.Hits := 0;
   end loop;

   Ada.Text_IO.Put_Line ("happened" & Counters.Happened'Image);
   Ada.Text_IO.Put_Line ("counted" & Counted'Image);
end Bug;
