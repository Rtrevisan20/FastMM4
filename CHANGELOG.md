# Changelog — FastMM4

## 4.995.3 (23 December 2026)

- Demo `Usage Tracker` em Win64: mostra endereços completos e os nomes das DLLs,
  ordena regiões acima de 2 GB sem erro, aceita contagens acima de 2 GB e volta a
  exibir a seção de informações do sistema.
- Os projetos `UsageTrackerDemo`, `TestApplication`, `TestDLL` e `BorlndMM` usam o
  formato atual de `.dproj` e compilam no Delphi 12, também pelo MSBuild. Os três
  primeiros aceitam Win32 e Win64. A saída fica em `<plataforma>\<configuração>`.
  Os novos `.dproj` não abrem no Delphi 2007.
- macOS: a data no log de erros sai com o ano e o mês corretos, e a falta de memória
  é informada ao gerenciador em vez de causar uma falha de acesso. Correção sem
  teste em macOS.
- Removidos defines e variáveis sem uso.

## 4.995.2 (22 December 2026)

### Correções

- `FullDebugMode` em Win64: a pilha de chamadas de um bloco reaproveitado não
  traz mais linhas de uma alocação anterior.
- `FullDebugMode`: um bloco liberado com o cabeçalho corrompido gera o relatório
  de erro, em vez de Access Violation durante a verificação.
- `FullDebugMode`: `GetRegisteredMemoryLeaks` devolve `LeakAddress = nil` para
  vazamentos registrados por classe ou tamanho.
- `FastMMLogFilePath` longo demais não estoura mais a pilha: o caminho é ignorado
  e o log fica no local padrão.
- `LogLockContention`: `ReallocMem` concorrente em blocos médios não corrompe
  mais a memória, e o título do relatório aceita caminhos longos.
- `UseReleaseStack` em DLL: `FreeLibrary` não trava mais. Em DLLs a thread de
  limpeza não é criada; os blocos pendentes são liberados nas próximas chamadas a
  `FreeMem` ou ao descarregar a DLL.
- `ReallocMem` de bloco grande devolve os endereços reservados quando falta
  memória para aumentar o bloco no lugar.

### Testes

- Novos `FastMM4DebugModeTest`, `FastMM4ReallocTest` e `dll/DllUnloadTest`.

## 4.995.1 (22 December 2026)

O gerenciador de memória em si não mudou nesta versão.

- O projeto Delphi da `BorlndMM.dll` aponta para `src/` e compila sem configurar
  o search path.
- Os binários pré-compilados saíram do repositório e estão em
  [GitHub Releases](https://github.com/Rtrevisan20/FastMM4/releases/tag/precompiled-1).
- O demo `Replacement borlndmm DLL` tem um `build.bat` que compila a própria
  `BorlndMM.dll`.
- As releases trazem as DLLs de FullDebugMode e o arquivo `SHA256SUMS.txt`.

## 4.995.0 (22 December 2026)

> **Atenção:** os arquivos de runtime passaram da raiz para `src/`. Quem usa o
> Boss não precisa mudar nada; quem aponta para a raiz do repositório deve ver o
> [guia de migração](MIGRATION.md).

### Correções

- Corrigida corrupção de dados em `ReallocMem` no Win32 quando quem chama já
  tem valores na pilha x87 (issue 85 do upstream). `Move36`, `Move44`,
  `Move52`, `Move60`, `Move68`, `MoveX16LP` e `MoveX8LP` não usam mais a FPU.
  A opção `EnableMMX`, desligada por padrão, continua usando MMX.
- Corrigido `AllocMem` no Win32, que devolvia memória não zerada quando as 8
  posições da pilha x87 estavam ocupadas.
- Corrigido o `FpuStackTest`, que carregava 8 valores e esperava 7. Ele agora
  testa mais tamanhos e também o `AllocMem`.
- Corrigido o teste de tamanhos negativos da regressão, que esperava uma exceção
  em `GetMem(-1)`; a RTL do Delphi devolve `nil`.
- Linux (FPC): `GetMem` rejeita tamanhos que estouravam o cálculo do bloco, e o
  tamanho pedido ao sistema não é mais truncado para 32 bits. Antes, o bloco
  devolvido podia ser menor que o pedido.
- Linux (FPC): `AllocMem` sempre devolve blocos grandes zerados.
- FPC 32 bits: usa a versão em Pascal das rotinas principais. A versão em assembly
  terminava com `Runtime error 216`.
- `FastMM4.pas` usa `Winapi.Windows` no Delphi XE2 ou superior, para compilar por
  linha de comando sem configurar unit scope names.
- Adicionadas a todas as traduções as constantes que faltavam. Nas duas alemãs,
  11 delas estão em inglês.

### Projeto

- Runtime movido para `src/`; `boss.json` declara `"mainsrc": "src"`.
- Adicionados testes de regressão, stress e segurança, e CI com FPC em Linux de
  32 e 64 bits.
- Removido o `MediumSafeUnlinkingTest`: ele testava uma proteção que só existe no
  FastMM4-AVX e não compilava.
- Adicionados `LICENSE`, `NOTICE`, `SECURITY.md`, `CONTRIBUTING.md` e
  `MIGRATION.md`.

## 4.994.0 (2 November 2026)

- Corrigida compatibilidade com Delphi 7 e compiladores mais antigos.
- Corrigido o tipo de dado de `LFileHandle` em `AppendEventLog`.
- Sincronizada fonte e binários pré-compilados do `FastMM_FullDebugMode` com
  o FastMM5.
- Corrigida compilação no Delphi 2007.
- Corrigido possível overflow inteiro no Usage Tracker em 64-bit.
- Clamp da calibração do lock-free stack no intervalo [1, 10000].
- Guardas nos handlers de `GetMem`/`ReallocMem` do modo debug para rejeitar
  tamanhos de bloco negativos (importante porque o Assembly x86
  `System.AllocMem` e `System._ReallocMem` não bloqueiam valores negativos
  como o caminho PurePascal/x64).
- Suporte a compiladores Delphi baseados em LLVM (Windows ARM64EC).

### Consumo via Boss

Este repositório agora inclui `boss.json` (SemVer `4.994.0`) para consumo via
[Boss](https://github.com/HashLoad/boss):

```sh
boss init -q
boss install github.com/Rtrevisan20/FastMM4
```

Para fixar a versão, declare no `boss.json` do seu projeto:

```json
{
  "dependencies": {
    "github.com/Rtrevisan20/FastMM4": "^4.994.0"
  }
}
```

> Nota: o Boss `v3.0.17` tem um bug onde `boss install <pkg>@<versão>` não
> resolve. Use o nome do pacote sem versão ou edite `boss.json` diretamente.

## 4.993 (10 August 2021)

- Adicionado "address space slack" sob FullDebugMode.
- Adicionada a opção `RestrictDebugDLLLoadPath`.
- Melhorias na geração de call stack (obrigado Andreas Hausladen).
- Adicionada arte do FastMM (obrigado Jim McKeeth).
- Adicionada a função `FastMM_GetInstallationState`.

## 4.992 (21 October 2016)

- FullDebugMode para OS X (obrigado Sebastian Zierer).
- Tamanho médio de bloco no log de estado de memória (obrigado Hallvard Vassbotn).
- Suporte para Free Pascal OS X e Linux, i386 e x86-64.
- Opção `LogLockContention` para rastrear contentões de lock.
- Suporte a release stacks (obrigado Primoz Gabrijelcic).

## 4.991 (3 September 2012)

- Chamada `LogMemoryManagerStateToFile`.
- Suporte a OS X (obrigado Sebastian Zierer).
- Compatível com Delphi XE3.

## 4.99 (6 November 2011)

- Correção de crash no código BASM 64-bit com mais de 4GB de memória.
- Correção de alinhamento de registro em 64-bit.
- Correção de erros de compilação em compiladores mais antigos.

Versões anteriores (4.0–4.98) estão documentadas no cabeçalho de
`FastMM4.pas`.
