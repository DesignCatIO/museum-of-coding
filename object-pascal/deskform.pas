unit DeskForm;
{$mode delphi}{$H+}{$codepage utf8}

interface

uses Classes, SysUtils, Controls, Graphics, Forms, StdCtrls, Buttons, ExtCtrls,
  ComCtrls, LCLType, DeskEngine;

type
  TInstrumentKey = class(TSpeedButton)
  protected
    procedure Paint; override;
  public
    Command: TCommand;
    Lit: Boolean;
  end;

  TInstrument = class(TForm)
    Maker, Model, Receipt: TLabel;
    ScreenPanel: TPanel;
    ValueBox: TEdit;
    UnitsBox: TGroupBox;
    Degree, Radian: TRadioButton;
    Status: TStatusBar;
    Flash: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyPress(Sender: TObject; var Key: Char);
    procedure FocusChange(Sender: TObject);
    procedure ModeClick(Sender: TObject);
    procedure Arrange(Sender: TObject);
    procedure ReleaseKey(Sender: TObject);
  private
    Desk: TDesk;
    Keys: array[TCommand] of TInstrumentKey;
    ActiveKey: TInstrumentKey;
    procedure KeyClick(Sender: TObject);
    procedure Execute(C: TCommand);
  end;

var Instrument: TInstrument;

implementation

{$R *.lfm}

const
  Layout: array[0..5, 0..6] of TCommand = (
    (cNone, cNone, cNone, cMC, cMR, cMPlus, cBack),
    (cSin,  cCos,  cTan,  cPower, cCE, cAC, cDiv),
    (cAsin, cAcos, cAtan, c7,   c8,   c9, cMul),
    (cLn,   cLog,  cExp,  c4,   c5,   c6, cSub),
    (cSquare,cRoot,cInv,  c1,   c2,   c3, cAdd),
    (cPi,   cEuler,cFact, cSign,c0, cPoint,cEqual));

procedure TInstrumentKey.Paint;
var
  Face, Highlight, Shadow: TColor;
  Pressed: Boolean;
  Offset: Integer;
begin
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := $003F3320;
  case Command of
    c0..cSign: Face := $00FCFDFE;
    cEqual:
      begin
        Face := $00625117;
        Canvas.Font.Color := clWhite;
      end;
    cCE,cAC:
      begin
        Face := $00D2E2FF;
        Canvas.Font.Color := $001B3589;
      end;
    cAdd..cPower, cAsin..cAtan: Face := $00DCE7CB;
    else Face := $00EAE9E5;
  end;
  Pressed := Lit or (FState = bsDown);
  if Pressed then
  begin
    Highlight := $00655A50;
    Shadow := clWhite;
    Offset := 1;
  end
  else
  begin
    Highlight := clWhite;
    Shadow := $0085786C;
    Offset := 0;
  end;
  Canvas.Pen.Color := $006F645B;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Face;
  Canvas.Rectangle(ClientRect);
  Canvas.Pen.Color := Highlight;
  Canvas.Polyline([Point(1, Height-2), Point(1, 1), Point(Width-2, 1)]);
  Canvas.Pen.Color := Shadow;
  Canvas.Polyline([Point(Width-2, 1), Point(Width-2, Height-2), Point(1, Height-2)]);
  if MouseInControl or Lit then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := Canvas.Font.Color;
    Canvas.Rectangle(3, 3, Width-3, Height-3);
  end;
  Canvas.TextOut((Width - Canvas.TextWidth(Caption)) div 2 + Offset,
    (Height - Canvas.TextHeight(Caption)) div 2 + Offset, Caption);
end;

procedure TInstrument.FormCreate(Sender: TObject);
var C: TCommand;
    B: TInstrumentKey;
begin
  for C := c0 to cMC do
  begin
    B := TInstrumentKey.Create(Self);
    Keys[C] := B;
    B.Parent := Self;
    B.Command := C;
    B.Caption := Legend[C];
    B.Font.Name := 'DejaVu Sans';
    if C in [c0..cSign, cAdd..cEqual] then
    begin
      B.Font.Height := -Scale96ToForm(21);
      B.Font.Style := [fsBold];
    end
    else B.Font.Height := -Scale96ToForm(16);
    B.OnClick := KeyClick;
  end;
  Desk := TDesk.Create;
  Arrange(Self);
  Execute(cNone);
  ActiveControl := ValueBox;
end;

procedure TInstrument.FormDestroy(Sender: TObject);
begin
  FreeAndNil(Desk);
end;

procedure TInstrument.Arrange(Sender: TObject);
var
  Gap, Side, Split, Pitch, H, YStart, X, Y, Offset: Integer;
  C: TCommand;
begin
  if Desk = nil then Exit;
  Gap := Scale96ToForm(6);
  Side := ScreenPanel.Left;
  Split := Scale96ToForm(10);
  Pitch := ClientWidth - 2*Side - Split + Gap;
  UnitsBox.Width := Pitch * 3 div 7 - Gap;
  Degree.Left := UnitsBox.Width div 8;
  Radian.Left := UnitsBox.Width * 9 div 16;
  YStart := UnitsBox.Top + UnitsBox.Height + Gap;
  H := ClientHeight - Status.Height - YStart - Gap;
  for Y := 0 to 5 do
    for X := 0 to 6 do
    begin
      C := Layout[Y,X];
      if C = cNone then Continue;
      Offset := Side + X * Pitch div 7;
      if X >= 3 then Inc(Offset, Split);
      if Y = 0 then
        Keys[C].SetBounds(Offset, UnitsBox.Top + Scale96ToForm(14),
          Pitch div 7 - Gap, UnitsBox.Height - Scale96ToForm(14))
      else
        Keys[C].SetBounds(Offset, YStart + (Y-1) * H div 5,
          Pitch div 7 - Gap, H div 5 - Gap);
    end;
end;

procedure TInstrument.FocusChange(Sender: TObject);
begin
  if ValueBox.Focused then ScreenPanel.BevelInner := bvRaised
  else ScreenPanel.BevelInner := bvNone;
end;

procedure TInstrument.ReleaseKey(Sender: TObject);
begin
  Flash.Enabled := False;
  if ActiveKey <> nil then
  begin
    ActiveKey.Lit := False;
    ActiveKey.Invalidate;
    ActiveKey := nil;
  end;
end;

procedure TInstrument.Execute(C: TCommand);
var Mode: string;
begin
  Desk.Press(C);
  ValueBox.Text := Desk.Display;
  Receipt.Caption := Desk.Line;
  Receipt.Font.Color := $00CCDFC2;
  if Desk.Angle = Degrees then Mode := 'DEG' else Mode := 'RAD';
  if Desk.Memory = 0 then Status.Panels[0].Text := 'Memory empty'
  else Status.Panels[0].Text := 'M   ' + Readout(Desk.Memory);
  if Desk.Error <> '' then
  begin
    Receipt.Font.Color := $0092C2FF;
    Receipt.Caption := Desk.Error;
    Status.Panels[1].Text := 'Error     CE clears this entry';
    Caption := 'Meridian   /   ' + Mode + '   /   Error';
  end
  else
  begin
    if Desk.Pending = cNone then Status.Panels[1].Text := Mode + '     Ready'
    else Status.Panels[1].Text := Mode + '     Pending   ' + Legend[Desk.Pending];
    Caption := 'Meridian   /   ' + Mode + '   /   ' + Desk.Display;
  end;
  ReleaseKey(Self);
  ActiveKey := Keys[C];
  if ActiveKey <> nil then
  begin
    ActiveKey.Lit := True;
    ActiveKey.Invalidate;
    Flash.Enabled := True;
  end;
end;

procedure TInstrument.ModeClick(Sender: TObject);
begin
  if Desk = nil then Exit;
  if Degree.Checked and (Desk.Angle <> Degrees) then Execute(cDeg);
  if Radian.Checked and (Desk.Angle <> Radians) then Execute(cRad);
end;

procedure TInstrument.KeyClick(Sender: TObject);
begin
  Execute(TInstrumentKey(Sender).Command);
end;

procedure TInstrument.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var C: TCommand;
begin
  if (Shift = [ssCtrl]) and (Key = Ord('Q')) then
  begin
    Key := 0;
    Close;
    Exit;
  end;
  if (Shift * [ssCtrl,ssAlt,ssMeta]) <> [] then Exit;
  if (Degree.Focused or Radian.Focused) and (Key in [VK_LEFT,VK_RIGHT,VK_UP,VK_DOWN]) then
    if Degree.Checked then Key := VK_F3 else Key := VK_F2;
  case Key of
    VK_RETURN: C := cEqual;
    VK_ESCAPE: C := cAC;
    VK_DELETE: C := cCE;
    VK_BACK: C := cBack;
    VK_F9: C := cSign;
    VK_F2, VK_F3:
      begin
        if Key = VK_F2 then
        begin
          Degree.Checked := True;
          Degree.SetFocus;
        end
        else
        begin
          Radian.Checked := True;
          Radian.SetFocus;
        end;
        ModeClick(Self);
        Key := 0;
        Exit;
      end;
    else Exit;
  end;
  Key := 0;
  Execute(C);
end;

procedure TInstrument.FormKeyPress(Sender: TObject; var Key: Char);
var C: TCommand;
begin
  if (GetKeyShiftState * [ssCtrl,ssAlt,ssMeta]) <> [] then Exit;
  case UpCase(Key) of
    '0'..'9': C := TCommand(Ord(c0) + Ord(Key) - Ord('0'));
    '.', ',': C := cPoint;
    '+': C := cAdd;
    '-': C := cSub;
    '*': C := cMul;
    '/': C := cDiv;
    '^': C := cPower;
    '=': C := cEqual;
    'M': C := cMPlus;
    'R': C := cMR;
    'K': C := cMC;
    'P': C := cPi;
    'E': C := cEuler;
    '!': C := cFact;
    else Exit;
  end;
  Key := #0;
  Execute(C);
end;

end.
