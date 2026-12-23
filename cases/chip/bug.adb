with Interfaces; use Interfaces;

procedure Bug is
   type Buffer is array (0 .. 63) of Unsigned_8 with Volatile_Components;

   Frame     : aliased Buffer := [others => 0];
   Is_Done   : Boolean := True with Volatile, Export;
   Last_Byte : Unsigned_8;

   procedure Start_Receive (Target : access Buffer; Count : Unsigned_16) is null;
begin
   Start_Receive (Frame'Access, 64);
   Last_Byte := Frame (63);

   while not Is_Done loop
      null;
   end loop;

   if Last_Byte = 1 then
      raise Program_Error;
   end if;
end Bug;
