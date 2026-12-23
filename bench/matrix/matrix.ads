with Interfaces; use Interfaces;

package Matrix is

   function Bench (Rounds : Unsigned_32) return Unsigned_32
     with Export, Convention => C, External_Name => "bench";

end Matrix;
