with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;

procedure Bug is
   package Lights is
      type Light is new Ada.Finalization.Limited_Controlled with null record;
      overriding procedure Initialize (Self : in out Light);
      overriding procedure Finalize (Self : in out Light);
   end Lights;

   package body Lights is
      overriding procedure Initialize (Self : in out Light) is
         pragma Unreferenced (Self);
      begin
         Put_Line ("light on");
      end Initialize;

      overriding procedure Finalize (Self : in out Light) is
         pragma Unreferenced (Self);
      begin
         Put_Line ("light off");
      end Finalize;
   end Lights;

   function Read_Pulse (Sample : Natural) return Natural is
      Lamp : Lights.Light;
      pragma Unreferenced (Lamp);
   begin
      if Sample = 0 then
         return 0;
      end if;

      return Sample;
   end Read_Pulse;

   Pulse : constant Natural := Read_Pulse (0);
begin
   Put_Line ("pulse" & Pulse'Image);
end Bug;
