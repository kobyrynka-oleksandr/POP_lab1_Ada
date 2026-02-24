with Ada.Text_IO;
with Ada.Numerics.Discrete_Random;

procedure Main is

   Thread_Count : constant Integer := 20;


   type Flag_Array is array (1 .. Thread_Count) of Boolean;

   protected Stop_Flags is
      procedure Allow_Stop (Id : Integer);
      function Should_Stop (Id : Integer) return Boolean;
   private
      Flags : Flag_Array := (others => False);
   end Stop_Flags;

   protected body Stop_Flags is
      procedure Allow_Stop (Id : Integer) is
      begin
         Flags (Id) := True;
      end Allow_Stop;

      function Should_Stop (Id : Integer) return Boolean is
      begin
         return Flags (Id);
      end Should_Stop;
   end Stop_Flags;

   protected Finish_Counter is
      procedure Done;
      entry Wait_All;
   private
      Finished : Integer := 0;
   end Finish_Counter;

   protected body Finish_Counter is
      procedure Done is
      begin
         Finished := Finished + 1;
      end Done;

      entry Wait_All when Finished = Thread_Count is
      begin
         null;
      end Wait_All;
   end Finish_Counter;

   protected Printer is
      procedure Print_Line (S : String);
   end Printer;

   protected body Printer is
      procedure Print_Line (S : String) is
      begin
         Ada.Text_IO.Put_Line (S);
      end Print_Line;
   end Printer;

   task type Calculator (Id : Integer);
   type Calculator_Access is access Calculator;

   task body Calculator is
      Sum     : Long_Long_Integer := 0;
      Count   : Long_Long_Integer := 0;
      Step    : constant Long_Long_Integer := Long_Long_Integer (Id);
      Current : Long_Long_Integer := 0;
   begin
      loop
         Sum := Sum + Current;
         Count := Count + 1;
         Current := Current + Step;

         exit when Stop_Flags.Should_Stop (Id);
      end loop;

      Printer.Print_Line
        ("Thread" & Integer'Image (Id) &
         ": sum=" & Long_Long_Integer'Image (Sum) &
         ", elements=" & Long_Long_Integer'Image (Count));

      Finish_Counter.Done;
   end Calculator;

   task Stopper;

   task body Stopper is
      subtype Delay_Range is Integer range 2 .. 5;
      package Rand_Int is new Ada.Numerics.Discrete_Random (Delay_Range);
      Gen : Rand_Int.Generator;
      Delay_Time : Integer;
   begin
      Rand_Int.Reset (Gen);

      for I in 1 .. Thread_Count loop
         Delay_Time := Rand_Int.Random (Gen);
         delay Duration (Delay_Time);

         Stop_Flags.Allow_Stop (I);

         Printer.Print_Line
           ("Permission for thread" &
            Integer'Image (I) &
            " (delay=" &
            Integer'Image (Delay_Time) & "s)");
      end loop;
   end Stopper;

   Workers : array (1 .. Thread_Count) of Calculator_Access;

begin
   for I in Workers'Range loop
      Workers (I) := new Calculator (I);
   end loop;

   Finish_Counter.Wait_All;

end Main;