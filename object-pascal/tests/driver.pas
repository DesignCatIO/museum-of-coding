program Driver;
{$mode delphi}{$H+}

uses SysUtils, Math, DeskEngine;

var
  D: TDesk;
  Count: Integer;

procedure Check(OK: Boolean; const Detail: string);
begin
  Inc(Count);
  if not OK then
  begin
    WriteLn(StdErr, 'Check ', Count, ' failed: ', Detail, '. Display ', D.Display,
      ' | ', D.Line, ' | ', D.Error);
    Halt(1);
  end;
end;

procedure Keys(const Sequence: array of TCommand);
var C: TCommand;
begin
  for C in Sequence do
  begin
    D.Press(C);
    Check(D.Error = '', 'press ' + Legend[C]);
  end;
end;

procedure Expect(Expected: Double; const Sequence: array of TCommand);
begin
  Keys(Sequence);
  Check(Abs(Expected - D.Value) <= 1e-13 * Max(1.0, Abs(Expected)),
    'expected ' + Readout(Expected));
end;

procedure Reject(C: TCommand);
var
  Before, Saved: Double;
  Op: TCommand;
begin
  Before := D.Value;
  Saved := D.Memory;
  Op := D.Pending;
  D.Press(C);
  Check((D.Error <> '') and (D.Value = Before) and (D.Memory = Saved)
    and (D.Pending = Op), 'reject ' + Legend[C] + ' and preserve state');
end;

begin
  D := TDesk.Create;
  Expect(2, [c6,cEqual,c2,cEqual]);
  Expect(20, [c2,cAdd,c3,cMul,c4,cEqual]);
  Expect(20, [cEqual,cEqual]);
  Expect(15, [cSub,c5,cEqual]);
  Expect(8, [c2,cPower,c3,cEqual]);
  Expect(8, [c2,cAdd,cMul,c4,cEqual]);
  Expect(10, [c9,cAdd,c5,cCE,c1,cEqual]);
  Expect(-0.5, [c0,cPoint,cPoint,c5,cSign]);
  Expect(0.25, [cSign,cBack,c2,c5]);
  Expect(5, [cAC,c2,cAdd,c9,cRoot,cEqual]);
  Expect(0.5, [c3,c0,cSin]);
  Expect(30, [cAsin]);
  Expect(60, [cPoint,c5,cAcos]);
  Expect(45, [c1,cAtan]);
  Expect(1, [cTan]);
  Expect(-1, [cRad,cPi,cCos]);
  Expect(Pi/6, [cPoint,c5,cAsin]);
  Expect(3, [c1,c0,c0,c0,cLog]);
  Expect(1, [cEuler,cLn]);
  Expect(Exp(1), [cExp]);
  Expect(1, [c0,cFact]);
  Expect(120, [c5,cFact]);
  Expect(1, [c3,cInv,cMul,c3,cEqual]);
  Check(D.Value = 1, 'do not parse rounded display');
  Expect(14, [c7,cMPlus,cMPlus,cCE,cMR]);
  Expect(7, [cDiv,c2,cEqual]);
  Expect(14, [cAC,cMR]);
  Expect(0, [cMC,cMR]);
  Reject(cLn);
  Reject(cInv);
  Expect(-9, [c9,cSign]);
  Reject(cRoot);
  Reject(cFact);
  Reject(cAsin);
  Reject(cAcos);
  Expect(3, [cSign,cRoot]);
  Keys([c1,cPoint,c5]);
  Reject(cFact);
  Expect(1, [cBack,cFact]);
  Keys([c1,c6,c7]);
  Reject(cFact);
  Keys([cAC,c8,cDiv,c0]);
  Reject(cEqual);
  Reject(cAdd);
  Expect(4, [cCE,c2,cEqual]);
  Keys([cPi,cDiv,c2,cEqual]);
  Reject(cTan);
  Keys([cDeg,c2,c7,c0,cSign]);
  Reject(cTan);
  Expect(0, [cAC,c1,c8,c0,cSin]);
  Check(D.Display = '0', 'no negative zero');
  Keys([c9,c9,c9]);
  Reject(cExp);
  Expect(81, [cBack,cBack,cSquare]);
  Keys([cAC,c1,c0,cPower,c3,c0,c1]);
  Reject(cEqual);
  Expect(1000, [cCE,c3,cEqual]);
  Expect(1e300, [c1,c0,cPower,c3,c0,c0,cEqual]);
  Keys([cMPlus]);
  Reject(cMPlus);
  Keys([cInv]);
  Check((D.Value > 0) and (Abs(D.Value / 1e-300 - 1) < 1e-13), 'smallest register');
  Reject(cSquare);
  Expect(1e300, [cInv]);
  Reject(cSquare);
  Keys([c2,cSign,cPower,cPoint,c5]);
  Reject(cEqual);
  Expect(-8, [cCE,c3,cEqual]);
  Keys([c1,c6,c6,cFact]);
  Check(Pos('E', D.Display) > 0, 'scientific notation');
  Reject(cSquare);
  D.Free;
  WriteLn(Count, ' checks passed');
end.
