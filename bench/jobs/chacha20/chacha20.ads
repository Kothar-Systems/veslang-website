with Interfaces; use Interfaces;

package Chacha20 is

   function Bench (Rounds : Unsigned_32) return Unsigned_32
     with Export, Convention => C, External_Name => "bench";

end Chacha20;
