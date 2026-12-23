with Ada.Text_IO;

procedure Bug is
   Memory  : constant String := "bird password: tulip42";
   Claimed : constant Positive := Character'Pos (' ');

   function Make_Reply (Message : String; Length : Positive) return String is
     (Message (Message'First .. Message'First + Length - 1));
begin
   Ada.Text_IO.Put_Line (Make_Reply (Memory (1 .. 4), Claimed));
end Bug;
