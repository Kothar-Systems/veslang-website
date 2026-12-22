with Interfaces; use Interfaces;

package Chacha20 is

   function Bench (Reps : Unsigned_32) return Unsigned_32
     with Export, Convention => C, External_Name => "bench";

end Chacha20;
