# Demo: Replacement borlndmm DLL

Este demo mostra uma aplicação que usa `ShareMem` com uma `BorlndMM.dll` baseada
no FastMM4 em FullDebugMode, no lugar da DLL padrão do Delphi.

## Estrutura

| Arquivo | Descrição |
|---------|-----------|
| `FullDebugModeDemo.dpr` | Aplicação de demonstração (VCL, Win32) |
| `DemoForm.pas` / `.dfm` | Formulário principal |
| `build.bat` | Compila a aplicação e a `BorlndMM.dll` |

A `BorlndMM.dll` é compilada a partir de `Replacement BorlndMM DLL/Delphi/`.

## Como construir

1. Baixe a `FastMM_FullDebugMode.dll` em
   [GitHub Releases](https://github.com/Rtrevisan20/FastMM4/releases) e salve-a em
   `FullDebugMode DLL/Precompiled/`, a partir da raiz do repositório.
2. Abra o "RAD Studio Command Prompt" e execute `build.bat` nesta pasta.
3. Execute `bin\FullDebugModeDemo.exe`.

## Observações

- O demo é somente Win32.
- A `BorlndMM.dll`, a `FastMM_FullDebugMode.dll` e o executável precisam ficar na mesma pasta; o `build.bat` já faz
  isso em `bin\`.
- O relatório de vazamentos ao fechar só aparece com o Delphi aberto.
