with Ada.Text_IO;

procedure Bug is
   type Tick_Count is range 0 .. 2**31 - 1;
   Ticks : Tick_Count := 0;
begin
   loop
      Ticks := Ticks + 1;

      if Ticks mod 864_000_000 = 0 then
         Ada.Text_IO.Put_Line ("day" & Tick_Count'Image (Ticks / 8_640_000));
      end if;
   end loop;
end Bug;
