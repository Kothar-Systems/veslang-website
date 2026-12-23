with Ada.Text_IO;

procedure Bug is
   Sector_Bytes : constant := 16_384;
   Record_Bytes : constant := 8;
   type Side is mod 2;
   Erases : array (Side) of Natural := [others => 0];
   Sector : Side := 0;
   Used   : Natural := 0;
   Total  : Natural := 0;

   procedure Save (Value : Natural) is
      pragma Unreferenced (Value);
   begin
      if Used + Record_Bytes > Sector_Bytes then
         Sector := Sector + 1;
         Erases (Sector) := Erases (Sector) + 1;
         Used := 0;
      end if;

      Used := Used + Record_Bytes;
   end Save;
begin
   while Erases (Sector) < 10_000 loop
      Total := Total + 1;
      Save (Total);
   end loop;

   Ada.Text_IO.Put_Line
     ("day" & Integer'Image (Total / 86_400) & ": the flash is worn out");
end Bug;
