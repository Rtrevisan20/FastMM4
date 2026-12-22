program FastMM4DebugModeTest;

{ Testes do FullDebugMode. Compilar com
  -DFullDebugMode;LoadDebugDLLDynamically e com a DLL de FullDebugMode junto
  do executavel. }

{$APPTYPE CONSOLE}
{ As pilhas de chamadas precisam dos stack frames e das chamadas intactas }
{$OPTIMIZATION OFF}
{$STACKFRAMES ON}

{$IFNDEF FullDebugMode}
  {$MESSAGE ERROR 'Este teste exige o define FullDebugMode'}
{$ENDIF}

uses
  FastMM4,
  Winapi.Windows,
  System.SysUtils;

var
  FailCount: Integer = 0;
  GBlock: Pointer;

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

function HeaderOf(ABlock: Pointer): PFullDebugBlockHeader;
begin
  Result := PFullDebugBlockHeader(NativeUInt(ABlock) - SizeOf(TFullDebugBlockHeader));
end;

function AllocationTraceDepth(ABlock: Pointer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := Low(TStackTrace) to High(TStackTrace) do
    if HeaderOf(ABlock).AllocationStackTrace[I] <> 0 then
      Inc(Result);
end;

procedure AllocateDeep(ADepth: Integer);
begin
  if ADepth > 0 then
    AllocateDeep(ADepth - 1)
  else
    GetMem(GBlock, 5000);
end;

{ O bloco reaproveitado nao pode manter chamadas da alocacao anterior }
procedure TestStackTraceReuse;
var
  LShallow, LDeep, LReused: Integer;
begin
  WriteLn('-- Teste 1: Pilha de chamadas de um bloco reaproveitado');
  GetMem(GBlock, 5000);
  LShallow := AllocationTraceDepth(GBlock);
  FreeMem(GBlock);
  AllocateDeep(20);
  LDeep := AllocationTraceDepth(GBlock);
  FreeMem(GBlock);
  GetMem(GBlock, 5000);
  LReused := AllocationTraceDepth(GBlock);
  FreeMem(GBlock);
  Check((LShallow > 0) and (LDeep > LShallow),
    Format('A pilha funda (%d) e maior que a rasa (%d)', [LDeep, LShallow]));
  Check(LReused = LShallow,
    Format('Bloco reaproveitado tem %d niveis (esperado: %d)', [LReused, LShallow]));
end;

{ Um cabecalho corrompido deve ser detectado, sem Access Violation }
procedure TestCorruptedHeader;
var
  P, Q: Pointer;
  LSavedSize: NativeUInt;
  LResult: string;
begin
  WriteLn('-- Teste 2: Cabecalho corrompido em bloco liberado');
  GetMem(P, 100);
  FreeMem(P);
  LSavedSize := HeaderOf(P).UserSize;
  HeaderOf(P).UserSize := $10000000;
  LResult := 'nenhuma excecao';
  try
    GetMem(Q, 100);
    FreeMem(Q);
  except
    on E: Exception do
      LResult := E.ClassName;
  end;
  HeaderOf(P).UserSize := LSavedSize;
  Check(LResult = 'EOutOfMemory', 'GetMem recusa o bloco corrompido (' + LResult + ')');
end;

procedure TestRegisteredLeaks;
var
  LLeaks: TRegisteredMemoryLeaks;
  P: Pointer;
  I, LByAddress, LWithoutAddress: Integer;
begin
  WriteLn('-- Teste 3: GetRegisteredMemoryLeaks');
  GetMem(P, 64);
  RegisterExpectedMemoryLeak(P);
  RegisterExpectedMemoryLeak(TObject, 1);
  RegisterExpectedMemoryLeak(1234, 1);
  LLeaks := GetRegisteredMemoryLeaks;
  LByAddress := 0;
  LWithoutAddress := 0;
  for I := 0 to High(LLeaks) do
    if LLeaks[I].LeakAddress = P then
      Inc(LByAddress)
    else if LLeaks[I].LeakAddress = nil then
      Inc(LWithoutAddress);
  Check(LByAddress = 1, 'Vazamento por endereco devolve o ponteiro registrado');
  Check(LWithoutAddress = 2, 'Vazamentos por classe e por tamanho devolvem nil');
  UnregisterExpectedMemoryLeak(1234, 1);
  UnregisterExpectedMemoryLeak(TObject, 1);
  UnregisterExpectedMemoryLeak(P);
  FreeMem(P);
end;

{ O caminho do log e lido na inicializacao, por isso exige outro processo }
function RunChildWithLogPath(ALength: Integer): Cardinal;
var
  LStartupInfo: TStartupInfo;
  LProcessInfo: TProcessInformation;
  LCommand: string;
begin
  Result := Cardinal(-1);
  SetEnvironmentVariable('FastMMLogFilePath', PChar('C:\' + StringOfChar('x', ALength - 3)));
  FillChar(LStartupInfo, SizeOf(LStartupInfo), 0);
  LStartupInfo.cb := SizeOf(LStartupInfo);
  LCommand := '"' + ParamStr(0) + '" child';
  UniqueString(LCommand);
  if CreateProcess(nil, PChar(LCommand), nil, nil, False, 0, nil, nil, LStartupInfo, LProcessInfo) then
  begin
    if WaitForSingleObject(LProcessInfo.hProcess, 20000) = WAIT_OBJECT_0 then
      GetExitCodeProcess(LProcessInfo.hProcess, Result)
    else
      TerminateProcess(LProcessInfo.hProcess, 1);
    CloseHandle(LProcessInfo.hThread);
    CloseHandle(LProcessInfo.hProcess);
  end;
  SetEnvironmentVariable('FastMMLogFilePath', nil);
end;

procedure TestLongLogPath;
const
  CLengths: array[0..5] of Integer = (20, 1000, 1022, 1023, 1500, 6000);
var
  I: Integer;
begin
  WriteLn('-- Teste 4: FastMMLogFilePath longo');
  for I := Low(CLengths) to High(CLengths) do
    Check(RunChildWithLogPath(CLengths[I]) = 0,
      Format('Processo inicia e termina com caminho de %d caracteres', [CLengths[I]]));
end;

begin
  SuppressMessageBoxes := True;
  if ParamStr(1) = 'child' then
    Halt(0);
  TestStackTraceReuse;
  TestCorruptedHeader;
  TestRegisteredLeaks;
  TestLongLogPath;
  if FailCount = 0 then
    WriteLn('RESULTADO: TODOS OS TESTES PASSARAM')
  else
    WriteLn('RESULTADO: ' + IntToStr(FailCount) + ' TESTE(S) FALHARAM');
  Halt(Ord(FailCount <> 0));
end.
