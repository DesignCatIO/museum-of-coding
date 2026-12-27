program Meridian;
{$mode delphi}{$H+}

uses
  cthreads, Interfaces, Forms, DeskForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Meridian';
  Application.CreateForm(TInstrument, Instrument);
  Application.Run;
end.
