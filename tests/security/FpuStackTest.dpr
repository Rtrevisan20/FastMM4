program FpuStackTest;

{$IFDEF FPC}
  {$MODE DELPHI}
  {$ASMMODE INTEL}
{$ENDIF}
{$APPTYPE CONSOLE}

{Regression test for the FPU stack corruption in the 32-bit move routines
 Move36, Move44, Move52, Move60, Move68, MoveX16LP and MoveX8LP
 (pleriche/FastMM4 issue 85). Those routines copied through the x87 stack with
 fild and fistp. A caller that already held values there overflowed the eight
 register stack, which corrupted the moved data and raised an invalid
 operation. They now use integer registers only.

 FastAllocMem had a related defect: It cleared the block by storing st(0), so it
 returned memory that was not zeroed if all eight registers were in use.

 What this checks is that an upsize of a block keeps its contents and leaves
 the x87 stack exactly as it found it.

 Build with and without -DAlign16Bytes to cover both MoveX16LP and MoveX8LP.
 The EnableMMX option is not covered: MMX shares its registers with the x87
 stack, so that option destroys the caller's values by design.}

uses
  FastMM4 in '..\..\src\FastMM4.pas',
  FastMM4Messages in '..\..\src\FastMM4Messages.pas';

const
  TEST_PASSED = 0;
  TEST_FAILED = 1;

type
  TByteArray = array[0..32767] of Byte;
  PByteArray = ^TByteArray;

var
  GFailures: Integer = 0;

procedure Say(const AText: string);
begin
  WriteLn(AText);
  Flush(Output);
end;

procedure IntToShortStr(AValue: Integer; var AText: ShortString);
begin
  Str(AValue, AText);
end;

procedure SayValue(const APrefix: ShortString; AValue: Integer);
var
  LDigits: ShortString;
begin
  IntToShortStr(AValue, LDigits);
  WriteLn(APrefix, LDigits);
  Flush(Output);
end;

procedure Check(ACondition: Boolean; const AWhat: string);
begin
  if ACondition then
    Say('  ok    ' + AWhat)
  else
  begin
    Say('  FAIL  ' + AWhat);
    Inc(GFailures);
  end;
end;

{$IFDEF CPU386}

function FpuControlWord: Word; assembler;
asm
  push  eax
  fnstcw word ptr [esp]
  pop   eax
end;

procedure FpuSetControlWord(AValue: Word); assembler;
asm
  push  eax
  fldcw word ptr [esp]
  pop   eax
end;

procedure FpuInitAndPushSeven; assembler;
asm
  fninit
  fldz
  fldz
  fldz
  fldz
  fldz
  fldz
  fldz
end;

procedure FpuInitAndPushEight; assembler;
asm
  fninit
  fldz
  fldz
  fldz
  fldz
  fldz
  fldz
  fldz
  fldz
end;

function FpuStatusWord: Word; assembler;
asm
  fstsw ax
end;

procedure FpuReset; assembler;
asm
  fninit
end;

procedure TestFpuStackAcrossUpsize;
const
  CLowSize = 33;
  CHighSize = 4096;
var
  LBlock: Pointer;
  LBytes: PByteArray;
  LSize, LIndex: Integer;
  LDataKept: Boolean;
  LBefore, LAfter: Word;
  LTopBefore, LTopAfter: Integer;
  LSavedControlWord: Word;
  LUpsizeCount: ShortString;
begin
  Say('the x87 stack across block upsizes');
  LDataKept := True;
  LAfter := 0;
  LSavedControlWord := FpuControlWord;
  FpuInitAndPushSeven;
  LBefore := FpuStatusWord;
  try
    for LSize := CLowSize to CHighSize do
    begin
      GetMem(LBlock, LSize);
      try
        LBytes := LBlock;
        for LIndex := 0 to LSize - 1 do
          LBytes^[LIndex] := Byte((LIndex + LSize) and $FF);
        ReallocMem(LBlock, LSize * 2 + 256);
        LBytes := LBlock;
        for LIndex := 0 to LSize - 1 do
          if LBytes^[LIndex] <> Byte((LIndex + LSize) and $FF) then
            LDataKept := False;
      finally
        FreeMem(LBlock);
      end;
    end;
    LAfter := FpuStatusWord;
  finally
    FpuReset;
    FpuSetControlWord(LSavedControlWord);
  end;
  LTopBefore := (LBefore shr 11) and 7;
  LTopAfter := (LAfter shr 11) and 7;
  Check(LTopBefore = 1, 'seven values loaded, so the stack pointer reads one');
  IntToShortStr(CHighSize - CLowSize + 1, LUpsizeCount);
  Check(LTopAfter = LTopBefore, 'the stack pointer is where it was after ' + LUpsizeCount + ' upsizes');
  Check((LAfter and $0040) = 0, 'no stack fault is flagged');
  Check((LAfter and $0001) = 0, 'no invalid operation is flagged');
  Check(LDataKept, 'every upsized block kept its contents');
  Check(FpuControlWord = LSavedControlWord, 'the control word is back as the runtime set it');
end;

procedure TestAllocMemWithFullFpuStack;
const
  {Covers small and medium blocks, and both ways of clearing them}
  CSizeCount = 4100;
var
  LBlock: Pointer;
  LBytes: PByteArray;
  LSize, LIndex, LTest: Integer;
  LAllZero, LStackKept, LNoFault: Boolean;
  LBefore, LAfter: Word;
  LSavedControlWord: Word;
begin
  Say('AllocMem with a full x87 stack');
  LAllZero := True;
  LStackKept := True;
  LNoFault := True;
  LSavedControlWord := FpuControlWord;
  try
    for LTest := 1 to CSizeCount do
    begin
      LSize := LTest;
      if LTest > 4090 then
        LSize := (LTest - 4090) * 3001;
      {Leave garbage in the block that AllocMem is about to reuse}
      GetMem(LBlock, LSize);
      LBytes := LBlock;
      for LIndex := 0 to LSize - 1 do
        LBytes^[LIndex] := $AA;
      FreeMem(LBlock);
      {Fill the stack for every block: The defect freed a register, so it hid
       itself from the calls that followed}
      FpuInitAndPushEight;
      LBefore := FpuStatusWord;
      LBlock := AllocMem(LSize);
      LAfter := FpuStatusWord;
      if ((LAfter xor LBefore) and $3800) <> 0 then
        LStackKept := False;
      if (LAfter and $0041) <> 0 then
        LNoFault := False;
      LBytes := LBlock;
      for LIndex := 0 to LSize - 1 do
        if LBytes^[LIndex] <> 0 then
          LAllZero := False;
      FreeMem(LBlock);
    end;
  finally
    FpuReset;
    FpuSetControlWord(LSavedControlWord);
  end;
  Check(LAllZero, 'every block was zero filled');
  Check(LStackKept, 'the stack pointer is where it was');
  Check(LNoFault, 'no stack fault or invalid operation is flagged');
end;

{$ENDIF CPU386}

begin
{$IFDEF CPU386}
  Say('FPU stack across the 32-bit move and clear routines');
  TestFpuStackAcrossUpsize;
  TestAllocMemWithFullFpuStack;
  if GFailures = 0 then
  begin
    Say('all checks passed');
    ExitCode := TEST_PASSED;
  end
  else
  begin
    SayValue('failures: ', GFailures);
    ExitCode := TEST_FAILED;
  end;
{$ELSE}
  Say('skipped: the move routines that used the x87 stack exist only in the 32-bit code path');
  ExitCode := TEST_PASSED;
{$ENDIF}
end.
