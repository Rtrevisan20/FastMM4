program DllUnloadTest;

{ Carrega e descarrega a DllUnloadTestLib.dll, que usa o FastMM4. Compilar a
  DLL com as opcoes padrao, com -DUseReleaseStack;NoMessageBoxes e com
  -DUseReleaseStack;NoMessageBoxes;AnotherMM. }

{$APPTYPE CONSOLE}

uses
  Winapi.Windows;

const
  CTimeoutMS = 15000;

function Watchdog(AParameter: Pointer): DWORD; stdcall;
begin
  Sleep(CTimeoutMS);
  WriteLn('FAIL: o processo travou ao descarregar a DLL');
  Flush(Output);
  TerminateProcess(GetCurrentProcess, 1);
  Result := 0;
end;

procedure Fail(const AMsg: string);
begin
  WriteLn('FAIL: ' + AMsg);
  Halt(1);
end;

type
  TThreads = array[0..7] of THandle;

var
  LModule: HMODULE;
  LDoWork: procedure; stdcall;
  I, J, LDelay: Integer;
  LThreadID: DWORD;

function Worker(AParameter: Pointer): DWORD; stdcall;
var
  K: Integer;
begin
  for K := 1 to 5000 do
    LDoWork;
  Result := 0;
end;

procedure RunWorkers;
var
  LThreads: TThreads;
begin
  for J := Low(LThreads) to High(LThreads) do
    LThreads[J] := CreateThread(nil, 0, @Worker, nil, 0, LThreadID);
  for J := Low(LThreads) to High(LThreads) do
  begin
    WaitForSingleObject(LThreads[J], INFINITE);
    CloseHandle(LThreads[J]);
  end;
end;

begin
  CloseHandle(CreateThread(nil, 0, @Watchdog, nil, 0, LThreadID));
  for I := 1 to 6 do
  begin
    LModule := LoadLibrary('DllUnloadTestLib.dll');
    if LModule = 0 then
      Fail('DllUnloadTestLib.dll nao foi carregada');
    @LDoWork := GetProcAddress(LModule, 'DoWork');
    if ParamStr(1) = 'threads' then
      RunWorkers
    else
      LDoWork;
    { Alterna entre descarregar logo e esperar mais que o ciclo de 100 ms da
      thread de limpeza }
    LDelay := (I and 1) * 250;
    Sleep(LDelay);
    if not FreeLibrary(LModule) then
      Fail('FreeLibrary');
    if GetModuleHandle('DllUnloadTestLib.dll') <> 0 then
      Fail('A DLL continua carregada');
    Sleep(250);
  end;
  WriteLn('OK:   DLL carregada e descarregada 6 vezes');
end.
