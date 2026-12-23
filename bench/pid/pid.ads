with Interfaces; use Interfaces;

package Pid is

   function Bench (Rounds : Unsigned_32) return Unsigned_32
     with Export, Convention => C, External_Name => "bench";

end Pid;
