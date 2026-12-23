# Demo: Usage Tracker

Este demo demonstra o `Usage Tracker` do FastMM4, que rastreia alocações
de memória e gera relatórios de uso.

## Estrutura

| Arquivo | Descrição |
|---------|-----------|
| `UsageTrackerDemo.dpr` / `.dproj` | Aplicação de demonstração (VCL) |
| `FastMMUsageTracker.pas` / `.dfm` | Unit do rastreador de uso |
| `DemoForm.pas` / `.dfm` | Formulário principal |

## Como construir

1. Abra `UsageTrackerDemo.dproj` no Delphi 12. O projeto já aponta para `src/`.
2. Compile para Win32 ou Win64.
3. Execute `UsageTrackerDemo.exe`, criado em `<plataforma>\<configuração>`, por
   exemplo `Win32\Debug`.

## Observações

- O Usage Tracker funciona com as opções padrão do `FastMM4Options.inc`.
- Em Win64, o mapa da aba gráfica mostra só os primeiros 4 GB de endereços. O
  dump de memória mostra todos.
