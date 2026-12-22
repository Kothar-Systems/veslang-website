with Interfaces; use Interfaces;

package Crc32 is

   function Bench (Reps : Unsigned_32) return Unsigned_32
     with Export, Convention => C, External_Name => "bench";

end Crc32;
