unit AnotherMemoryManager;

{ Instala outro gerenciador de memoria antes do FastMM4, que por isso nao se
  instala. Usada pela DllUnloadTestLib com o define AnotherMM. }

interface

implementation

var
  GMemoryManager: TMemoryManagerEx;

initialization
  GetMemoryManager(GMemoryManager);
  SetMemoryManager(GMemoryManager);

end.
