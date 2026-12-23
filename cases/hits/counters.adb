with Interfaces.C; use Interfaces.C;

package body Counters is
   type Beat is record
      Every_Seconds      : long := 0;
      Every_Microseconds : long := 0;
      First_Seconds      : long := 0;
      First_Microseconds : long := 0;
   end record with Convention => C;

   function Set_Timer (Which : int; Now : Beat; Before : access Beat) return int with
     Import, Convention => C, External_Name => "setitimer";

   protected body Handler is
      procedure Handle_Interrupt is
      begin
         Happened := Happened + 1;
         Hits := Hits + 1;
      end Handle_Interrupt;
   end Handler;

   procedure Start is
      Status : constant int := Set_Timer (0, (0, 50, 0, 50), null);
   begin
      if Status /= 0 then
         raise Program_Error;
      end if;
   end Start;
end Counters;
