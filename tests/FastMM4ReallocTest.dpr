program FastMM4ReallocTest;

{ Testes de ReallocMem. Compilar com as opcoes padrao e tambem com
  -DLogLockContention;NoMessageBoxes, que exige a DLL de FullDebugMode junto
  do executavel. }

{$APPTYPE CONSOLE}

uses
  FastMM4,
  Winapi.Windows,
  System.SysUtils,
  System.Classes;

const
  CThreadCount = 8;
  CIterations = 60000;
  CLargeBlockSize = 64 * 1024 * 1024;

type
  TReallocThread = class(TThread)
  public
    Error: string;
  protected
    procedure Execute; override;
  end;

  TJobLimits = record
    PerProcessUserTimeLimit, PerJobUserTimeLimit: Int64;
    LimitFlags: DWORD;
    MinimumWorkingSetSize, MaximumWorkingSetSize: NativeUInt;
    ActiveProcessLimit: DWORD;
    Affinity: NativeUInt;
    PriorityClass, SchedulingClass: DWORD;
    IoInfo: array[0..5] of UInt64;
    ProcessMemoryLimit, JobMemoryLimit, PeakProcessMemoryUsed, PeakJobMemoryUsed: NativeUInt;
  end;

const
  CJobExtendedLimitInformation = 9;
  CJobLimitProcessMemory = $100;

function CreateJobObjectW(ASecurity: Pointer; AName: PWideChar): THandle; stdcall; external kernel32;
function AssignProcessToJobObject(AJob, AProcess: THandle): BOOL; stdcall; external kernel32;
function SetInformationJobObject(AJob: THandle; AClass: Integer; AInfo: Pointer; ALength: DWORD): BOOL;
  stdcall; external kernel32;

var
  FailCount: Integer = 0;

procedure Check(ACondition: Boolean; const AMsg: string);
begin
  if ACondition then
    WriteLn('OK:   ' + AMsg)
  else
  begin
    WriteLn('FAIL: ' + AMsg);
    Inc(FailCount);
  end;
end;

procedure TReallocThread.Execute;
var
  I: Integer;
  P: Pointer;
begin
  try
    for I := 1 to CIterations do
    begin
      GetMem(P, 60000);
      ReallocMem(P, 9000);
      ReallocMem(P, 30000);
      FreeMem(P);
    end;
  except
    on E: Exception do
      Error := E.ClassName + ': ' + E.Message;
  end;
end;

{ Com LogLockContention, a disputa pelos blocos medios era registrada num
  endereco nao inicializado }
procedure TestConcurrentMediumRealloc;
var
  LThreads: array[1..CThreadCount] of TReallocThread;
  I: Integer;
begin
  WriteLn('-- Teste 1: ReallocMem concorrente em blocos medios');
  for I := 1 to CThreadCount do
    LThreads[I] := TReallocThread.Create(False);
  for I := 1 to CThreadCount do
  begin
    LThreads[I].WaitFor;
    Check(LThreads[I].Error = '', Format('Thread %d sem excecao %s', [I, LThreads[I].Error]));
    LThreads[I].Free;
  end;
end;

{ Se o bloco grande nao puder crescer no lugar por falta de memoria, os
  enderecos reservados depois dele devem ser devolvidos }
procedure TestLargeReallocWithoutMemory;
var
  LJob: THandle;
  LLimits: TJobLimits;
  LInfo: TMemoryBasicInformation;
  LBlocks: array[0..7] of Pointer;
  I, J, LFound: Integer;
  P, LNext: Pointer;
  LRaised: Boolean;
begin
  WriteLn('-- Teste 2: ReallocMem de bloco grande sem memoria disponivel');
  { Procura dois blocos vizinhos e libera o segundo, para que haja espaco
    livre logo depois do primeiro }
  for I := Low(LBlocks) to High(LBlocks) do
    GetMem(LBlocks[I], CLargeBlockSize);
  LFound := -1;
  P := nil;
  LNext := nil;
  for I := Low(LBlocks) to High(LBlocks) do
  begin
    VirtualQuery(LBlocks[I], LInfo, SizeOf(LInfo));
    for J := Low(LBlocks) to High(LBlocks) do
      if (LFound < 0) and (NativeUInt(LBlocks[J]) and not NativeUInt($FFFF)
        = NativeUInt(LInfo.AllocationBase) + LInfo.RegionSize) then
      begin
        LFound := J;
        P := LBlocks[I];
        LNext := Pointer(NativeUInt(LInfo.AllocationBase) + LInfo.RegionSize);
      end;
  end;
  for I := Low(LBlocks) to High(LBlocks) do
    if LBlocks[I] <> P then
      FreeMem(LBlocks[I]);
  if LFound < 0 then
  begin
    Check(False, 'Nao ha dois blocos vizinhos para fazer o teste');
    Exit;
  end;
  PByte(P)^ := 123;

  FillChar(LLimits, SizeOf(LLimits), 0);
  LLimits.LimitFlags := CJobLimitProcessMemory;
  LLimits.ProcessMemoryLimit := CLargeBlockSize + CLargeBlockSize div 4;
  LJob := CreateJobObjectW(nil, nil);
  Check(SetInformationJobObject(LJob, CJobExtendedLimitInformation, @LLimits, SizeOf(LLimits))
    and AssignProcessToJobObject(LJob, GetCurrentProcess), 'Limite de memoria aplicado ao processo');

  LRaised := False;
  try
    ReallocMem(P, CLargeBlockSize + CLargeBlockSize div 2);
  except
    on EOutOfMemory do
      LRaised := True;
  end;

  LLimits.LimitFlags := 0;
  LLimits.ProcessMemoryLimit := 0;
  SetInformationJobObject(LJob, CJobExtendedLimitInformation, @LLimits, SizeOf(LLimits));

  Check(LRaised, 'ReallocMem levanta EOutOfMemory');
  Check(PByte(P)^ = 123, 'O bloco original continua intacto');
  VirtualQuery(LNext, LInfo, SizeOf(LInfo));
  Check(LInfo.State = MEM_FREE, 'Os enderecos depois do bloco foram devolvidos');
  FreeMem(P);
  CloseHandle(LJob);
end;

begin
  TestConcurrentMediumRealloc;
  TestLargeReallocWithoutMemory;
  if FailCount = 0 then
    WriteLn('RESULTADO: TODOS OS TESTES PASSARAM')
  else
    WriteLn('RESULTADO: ' + IntToStr(FailCount) + ' TESTE(S) FALHARAM');
  Halt(Ord(FailCount <> 0));
end.
