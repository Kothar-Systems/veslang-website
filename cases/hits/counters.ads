with Ada.Interrupts.Names;

package Counters is
   Hits     : Natural := 0 with Volatile;
   Happened : Natural := 0 with Volatile;

   procedure Start;

   protected Handler is
      procedure Handle_Interrupt with
        Interrupt_Handler,
        Attach_Handler => Ada.Interrupts.Names.SIGALRM;
   end Handler;
end Counters;
