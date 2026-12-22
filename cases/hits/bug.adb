with Ada.Text_IO;
with Interfaces; use Interfaces;

procedure Bug is
   Hits : Unsigned_32 := 0 with Volatile;

   task Interrupt;

   task body Interrupt is
   begin
      for Beat in 1 .. 2_000_000 loop
         Hits := Hits + 1;
      end loop;
   end Interrupt;

   Counted : Unsigned_32 := 0;
begin
   while not Interrupt'Terminated loop
      Counted := Counted + Hits;
      Hits := 0;
   end loop;
   Counted := Counted + Hits;
   Ada.Text_IO.Put_Line ("happened 2000000");
   Ada.Text_IO.Put_Line ("counted" & Counted'Image);
end Bug;
