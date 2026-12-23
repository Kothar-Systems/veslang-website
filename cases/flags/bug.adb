with Ada.Text_IO;
with Interfaces; use Interfaces;

procedure Bug is
   function Is_Ready (Flags : Unsigned_8) return Boolean is
     (Flags and 16#80# /= 0);
begin
   Ada.Text_IO.Put_Line ("ready: " & Is_Ready (16#80#)'Image);
end Bug;
