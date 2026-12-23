with Interfaces; use Interfaces;

procedure Bug is
   type Buffer is array (0 .. 63) of Unsigned_8 with Volatile_Components;
   Frame : aliased Buffer := [others => 0];
   Done  : Boolean := True with Volatile, Export;
   Last  : Unsigned_8;

   procedure Start_Receive (To : access Buffer; Count : Unsigned_16) is null;
begin
   Start_Receive (Frame'Access, 64);
   Last := Frame (63);

   while not Done loop
      null;
   end loop;

   if Last = 1 then
      raise Program_Error;
   end if;
end Bug;
