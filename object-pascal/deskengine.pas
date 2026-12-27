unit DeskEngine;

{$mode delphi}{$H+}{$codepage utf8}

interface

type
  TCommand = (cNone, c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, cPoint,
    cSign, cBack, cCE, cAC, cAdd, cSub, cMul, cDiv, cPower, cEqual,
    cSquare, cRoot, cInv, cFact, cPi, cEuler, cLn, cLog, cExp,
    cSin, cCos, cTan, cAsin, cAcos, cAtan, cMPlus, cMR, cMC, cDeg, cRad);
  TAngle = (Degrees, Radians);

const
  Legend: array[TCommand] of string = ('', '0','1','2','3','4','5','6','7','8','9','.',
    '±', '⌫', 'CE', 'AC', '+', '−', '×', '÷', 'xʸ', '=',
    'x²', '√x', '1/x', 'n!', 'π', 'e', 'ln', 'log₁₀', 'eˣ',
    'sin', 'cos', 'tan', 'asin', 'acos', 'atan', 'M+', 'MR', 'MC', 'DEG', 'RAD');

type
  TDesk = class
  private type
    TRegisters = record
      X, Left, Memory: Double;
      Pending: TCommand;
      Waiting: Boolean;
      Angle: TAngle;
      Entry, Receipt: string;
    end;
  private
    R: TRegisters;
    FError: string;
    procedure Apply(C: TCommand);
    procedure PutValue(Value: Double);
    procedure Edit(const S: string);
    procedure Calculate;
    function Unary(C: TCommand): Double;
    function GetDisplay: string;
    function GetLine: string;
  public
    procedure Press(C: TCommand);
    property Value: Double read R.X;
    property Memory: Double read R.Memory;
    property Pending: TCommand read R.Pending;
    property Angle: TAngle read R.Angle;
    property Display: string read GetDisplay;
    property Line: string read GetLine;
    property Error: string read FError;
  end;

function Readout(Value: Double): string;

implementation

uses SysUtils, Math;

type ECalculation = class(Exception);

var NumericFormat: TFormatSettings;

procedure Require(Valid: Boolean; const Msg: string);
begin
  if not Valid then raise ECalculation.Create(Msg);
end;

function Checked(X: Extended): Double;
const
  Largest: Double = 1e300;
  Smallest: Double = 1e-300;
begin
  Require(not (IsNan(X) or IsInfinite(X)) and (Abs(X) <= MaxDouble), 'Overflow');
  // Compare at register precision so a rounded endpoint can be used again.
  Result := X;
  Require(Abs(Result) <= Largest, 'Overflow');
  Require((X = 0) or (Abs(Result) >= Smallest), 'Underflow');
end;

function Readout(Value: Double): string;
begin
  if Value = 0 then Exit('0');
  Result := FloatToStrF(Value, ffGeneral, 14, 0, NumericFormat);
end;

function TDesk.GetDisplay: string;
begin
  if R.Entry <> '' then Result := R.Entry else Result := Readout(R.X);
end;

function TDesk.GetLine: string;
begin
  if R.Pending = cNone then Exit(R.Receipt);
  Result := Readout(R.Left) + ' ';
  if R.Pending = cPower then Result := Result + '^'
  else Result := Result + Legend[R.Pending];
end;

procedure TDesk.PutValue(Value: Double);
begin
  R.X := Checked(Value);
  R.Entry := '';
  R.Waiting := False;
end;

procedure TDesk.Edit(const S: string);
var
  Value: Double;
begin
  Require(TryStrToFloat(S, Value, NumericFormat), 'Invalid number');
  PutValue(Value);
  R.Entry := S;
  R.Receipt := '';
end;

function RealPower(Base, Exponent: Double): Double;
var
  Magnitude: Extended;
begin
  if Base = 0 then
  begin
    Require(Exponent > 0, 'Zero requires a positive exponent');
    Exit(0);
  end;
  Require((Base > 0) or (Frac(Exponent) = 0), 'Negative base needs a whole exponent');
  Magnitude := Ln(Abs(Base)) * Exponent;
  Require(Magnitude < 691, 'Power overflow');
  Require(Magnitude > -691, 'Power underflow');
  Result := Checked(Power(Abs(Base), Exponent));
  if (Base < 0) and (Abs(Frac(Exponent / 2)) = 0.5) then Result := -Result;
end;

procedure TDesk.Calculate;
var
  A, B: Extended;
  V: Double;
begin
  if (R.Pending = cNone) or R.Waiting then Exit;
  A := R.Left;
  B := R.X;
  case R.Pending of
    cAdd: V := Checked(A + B);
    cSub: V := Checked(A - B);
    cMul: V := Checked(A * B);
    cDiv:
      begin
        Require(B <> 0, 'Cannot divide by zero');
        V := Checked(A / B);
      end;
    cPower: V := RealPower(A, B);
    else Exit;
  end;
  R.Receipt := GetLine + ' ' + Readout(B) + ' =';
  R.Pending := cNone;
  PutValue(V);
end;

function Circular(C: TCommand; X: Double; Mode: TAngle): Double;
var
  Quarter, Offset: Double;
  N: Int64;
begin
  Require(Abs(X) <= 1e7, 'Angle exceeds 10 million');
  if Mode = Degrees then Quarter := 90 else Quarter := Pi / 2;
  N := Round(X / Quarter);
  Offset := X - N * Quarter;
  // Evaluate exact axes separately, including odd quarter-turn poles.
  if Abs(Offset) <= 4e-16 * Abs(X) then
    case C of
      cSin: if not Odd(N) then Exit(0);
      cCos: if Odd(N) then Exit(0);
      cTan:
        begin
          Require(not Odd(N), 'Tangent undefined at this angle');
          Exit(0);
        end;
    end;
  if Mode = Degrees then X := DegToRad(X);
  case C of
    cSin: Result := Sin(X);
    cCos: Result := Cos(X);
    else Result := Tan(X);
  end;
end;

function TDesk.Unary(C: TCommand): Double;
var
  X: Extended;
  I: Integer;
begin
  X := R.X;
  case C of
    cSquare: Result := Checked(Sqr(X));
    cRoot:
      begin
        Require(X >= 0, 'Square root needs a nonnegative number');
        Result := Sqrt(X);
      end;
    cInv:
      begin
        Require(X <> 0, 'Cannot divide by zero');
        Result := Checked(1 / X);
      end;
    cFact:
      begin
        Require((X >= 0) and (Frac(X) = 0), 'Factorial needs a nonnegative integer');
        Require(X <= 166, 'Factorial overflow above 166');
        Result := 1;
        for I := 2 to Trunc(X) do Result := Result * I;
      end;
    cLn, cLog:
      begin
        Require(X > 0, 'Logarithm needs a positive number');
        if C = cLn then Result := Ln(X) else Result := Log10(X);
      end;
    cExp:
      begin
        Require(X < 691, 'Exponential overflow');
        Require(X > -691, 'Exponential underflow');
        Result := Checked(Exp(X));
      end;
    cSin..cTan: Result := Circular(C, X, R.Angle);
    cAsin..cAtan:
      begin
        Require((C = cAtan) or (Abs(X) <= 1), 'Input must be between -1 and 1');
        case C of
          cAsin: Result := ArcSin(X);
          cAcos: Result := ArcCos(X);
          else Result := ArcTan(X);
        end;
        if R.Angle = Degrees then Result := RadToDeg(Result);
      end;
    else Result := X;
  end;
end;

procedure TDesk.Apply(C: TCommand);
var
  S: string;
begin
  case C of
    c0..cPoint:
      begin
        S := R.Entry;
        if C = cPoint then
        begin
          if Pos('.', S) > 0 then Exit;
          if S = '' then S := '0';
        end
        else
        begin
          if S = '0' then S := '';
          if S = '-0' then S := '-';
          Require(Length(S) - Ord(Pos('-', S) > 0) - Ord(Pos('.', S) > 0) < 15,
            'Entry limit of 15 digits');
        end;
        Edit(S + Legend[C]);
      end;
    cSign:
      begin
        S := R.Entry;
        if R.Waiting then Edit('-0')
        else if S = '' then
        begin
          PutValue(-R.X);
          R.Receipt := '';
        end
        else if S[1] = '-' then Edit(Copy(S, 2, MaxInt))
        else Edit('-' + S);
      end;
    cBack:
      if R.Entry <> '' then
      begin
        S := Copy(R.Entry, 1, Length(R.Entry) - 1);
        if (S = '') or (S = '-') then S := '0';
        Edit(S);
      end;
    cAC, cCE:
      begin
        if C = cAC then R.Pending := cNone;
        PutValue(0);
        R.Receipt := '';
      end;
    cAdd..cPower:
      begin
        Calculate;
        R.Left := R.X;
        R.Pending := C;
        R.Waiting := True;
        R.Entry := '';
      end;
    cEqual:
      begin
        Calculate;
        if R.Pending = cNone then R.Entry := '';
      end;
    cPi, cEuler, cMR:
      begin
        case C of
          cPi: PutValue(Pi);
          cEuler: PutValue(Exp(1));
          cMR: PutValue(R.Memory);
        end;
        R.Receipt := Legend[C];
      end;
    cSquare..cFact, cLn..cAtan:
      begin
        R.Receipt := Legend[C] + ' (' + Readout(R.X) + ')';
        if C in [cSin..cAtan] then
          if R.Angle = Degrees then R.Receipt := R.Receipt + ' DEG'
          else R.Receipt := R.Receipt + ' RAD';
        PutValue(Unary(C));
      end;
    cMPlus: R.Memory := Checked(R.Memory + R.X);
    cMC: R.Memory := 0;
    cDeg: R.Angle := Degrees;
    cRad: R.Angle := Radians;
  end;
end;

procedure TDesk.Press(C: TCommand);
var
  Before: TRegisters;
begin
  Before := R;
  FError := '';
  try
    Apply(C);
  except
    on E: ECalculation do FError := E.Message;
    on E: EMathError do FError := 'Arithmetic range error';
  end;
  if FError <> '' then R := Before;
end;

initialization
  NumericFormat := DefaultFormatSettings;
  NumericFormat.DecimalSeparator := '.';
  NumericFormat.ThousandSeparator := #0;
end.
