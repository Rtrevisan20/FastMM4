library DllUnloadTestLib;

{ DLL carregada e descarregada pelo DllUnloadTest }

uses
  {$IFDEF AnotherMM}
  AnotherMemoryManager in 'AnotherMemoryManager.pas',
  {$ENDIF}
  FastMM4;

procedure DoWork; stdcall;
var
  LSmall, LMedium, LLarge: Pointer;
begin
  GetMem(LSmall, 100);
  GetMem(LMedium, 10000);
  GetMem(LLarge, 1000000);
  FreeMem(LSmall);
  FreeMem(LMedium);
  FreeMem(LLarge);
end;

exports
  DoWork;

begin
end.
