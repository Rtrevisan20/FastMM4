# Demo: Dynamically Loaded DLL

Este demo demonstra como carregar dinamicamente uma DLL que usa o FastMM4
como gerenciador de memória, compartilhando memória entre a aplicação
principal e a DLL.

## Estrutura

| Arquivo | Descrição |
|---------|-----------|
| `TestApplication.dpr` / `.dproj` | Aplicação principal (VCL) |
| `TestDLL.dpr` / `.dproj` | DLL que compartilha memória com a aplicação |
| `ApplicationForm.pas` / `.dfm` | Formulário principal da aplicação |
| `DLLForm.pas` / `.dfm` | Formulário exibido pela DLL |

## Como construir

1. Abra `DynamicallyLoadedDLLDemo.groupproj` no Delphi 12. Os projetos já apontam
   para `src/`.
2. Compile os projetos `TestApplication` e `TestDLL` para a mesma plataforma
   (Win32 ou Win64) e configuração.
3. Execute `TestApplication.exe`, criado junto com a DLL em
   `<plataforma>\<configuração>`, por exemplo `Win32\Debug`.

## Observações

- Ambos (aplicação e DLL) devem usar o FastMM4 com as mesmas opções
  condicionais definidas em `FastMM4Options.inc`.
- Para depuração com `FullDebugMode`, coloque `FastMM_FullDebugMode.dll`
  ao lado do executável e defina `LoadDebugDLLDynamically`.
