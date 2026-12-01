# Banco do Balcao — notas

## Registo do dump

| Item | Valor |
|---|---|
| Fonte | dump enviado pelo usuario (schema apenas) |
| Recebido em | 2026-11-24 |
| Tabelas | 11 |
| Inclui RLS/policies | Nao |
| Inclui indices | Nao (apenas os implicitos de PK/UNIQUE) |
| Inclui migrations | Nao |

## Tabelas no dump

`users`, `medicamentos_diversos`, `encomendas`, `auditoria_encomendas`, `rupturas`,
`feriados`, `escalas_feriados`, `escala_feriados_membros`, `urgencias`, `bairros`, `clientes`.

## Confirmacoes face aos documentos

- `users.pin` e `users.login` sem UNIQUE; `users.role` sem CHECK (default `balconista`). Confirmado.
- `encomendas.quantidade` e `text` com default `'1'`. Confirmado.
- `escala_feriados_membros.motoboy_id` sem FK declarada (referencia o Supabase do Caixa). Confirmado.
- `bairros.nome_oficial` UNIQUE. Confirmado.
- `clientes.bairro_id` FK para `bairros(id)`. Confirmado.

## Lacunas / a confirmar no banco

- ~~Policies RLS~~ Registradas em `rls.md` (2026-11-24), com USING/WITH CHECK.
- ~~Indices~~ Registrados em `indices.txt` e analisados em `rls.md` (5 redundantes,
  6 lacunas de indice).
- ~~Constraints~~ Registradas em `constraints.txt`.
- Risco critico em aberto: `auditoria_encomendas` com RLS desabilitado.
- Codigo-fonte das funcoes (`pg_get_functiondef`), grants e tamanho das tabelas.
- Escrita em `feriados`/`escalas*` so via `service_role` — confirmar dependencia.
- Versao do dump e data de referencia do banco nao informadas.
