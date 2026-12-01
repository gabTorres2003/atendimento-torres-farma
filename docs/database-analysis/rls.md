# Balcao — RLS, policies, indices e constraints

Registrado em 2026-11-24, a partir do painel do Supabase e de consultas ao catalogo
(`pg_policies`, `pg_indexes`, `pg_constraint`). Nenhuma alteracao foi feita.

## RLS por tabela

| Tabela | RLS | Policies | Acesso efetivo |
|---|---|---|---|
| `auditoria_encomendas` | **DESABILITADO** | 0 | qualquer um via Data API, sem policy |
| `users` | ativo | 1 (ALL, public) | leitura e escrita sem login |
| `encomendas` | ativo | 1 (ALL, public) | leitura e escrita sem login |
| `clientes` | ativo | 1 (ALL, public) | leitura e escrita sem login — dados pessoais |
| `bairros` | ativo | 1 (ALL, public) | leitura e escrita sem login |
| `medicamentos_diversos` | ativo | 1 (ALL, public) | leitura e escrita sem login |
| `rupturas` | ativo | 1 (ALL, public) | leitura e escrita sem login — dados pessoais |
| `feriados` | ativo | 1 (SELECT, public) | leitura publica; escrita bloqueada |
| `escalas_feriados` | ativo | 1 (SELECT, public) | leitura publica; escrita bloqueada |
| `escala_feriados_membros` | ativo | 1 (SELECT, public) | leitura publica; escrita bloqueada |
| `urgencias` | ativo | 3 (SELECT/INSERT/DELETE, anon + authenticated) | sem UPDATE; apagar e inserir sem login |

Todas as policies sao `PERMISSIVE` e nenhuma tem filtro por usuario.

## Texto das policies

| Tabela | Policy | cmd | USING | WITH CHECK |
|---|---|---|---|---|
| `bairros` | `acesso_livre_bairros` | ALL | `true` | `true` |
| `clientes` | `acesso_livre_clientes` | ALL | `true` | `true` |
| `encomendas` | `Permitir acesso total as encomendas` | ALL | `true` | null (= `true`) |
| `medicamentos_diversos` | `Permitir acesso total aos medicamentos` | ALL | `true` | null (= `true`) |
| `rupturas` | `Permitir acesso total as rupturas` | ALL | `true` | `true` |
| `users` | `Permitir leitura e escrita para controle de login` | ALL | `true` | null (= `true`) |
| `feriados` | `Usuarios podem visualizar feriados` | SELECT | `true` | — |
| `escalas_feriados` | `Usuarios podem visualizar escalas` | SELECT | `true` | — |
| `escala_feriados_membros` | `Usuarios podem visualizar membros das escalas` | SELECT | `true` | — |
| `urgencias` | `Permitir leitura das urgencias` | SELECT | `true` | — |
| `urgencias` | `Permitir cadastro das urgencias` | INSERT | — | `true` |
| `urgencias` | `Permitir exclusao das urgencias` | DELETE | `true` | — |

`WITH CHECK` null numa policy `ALL`/`INSERT` herda o `USING`, ou seja, tambem `true`.

## Riscos

1. **`auditoria_encomendas` sem RLS** (0 policies): auditoria de encomendas pode ser
   lida, inserida, alterada e apagada por qualquer portador da anon key — afeta
   rastreabilidade e integridade historica.
2. **Policies `ALL` para `public`** incluem `anon`: `users`, `encomendas`, `clientes`,
   `bairros`, `medicamentos_diversos`, `rupturas` estao abertos sem autenticacao.
3. `users` aceita INSERT/UPDATE/DELETE anonimos: permite criar ou alterar usuario,
   `role` e `pin`.
4. `clientes` e `rupturas` expoem nome, telefone e endereco (LGPD).
5. `urgencias` permite DELETE sem login.
6. Escrita em `feriados`/`escalas*` so existe com `service_role` (nenhuma policy de
   INSERT/UPDATE/DELETE) — confirmar se o frontend nao depende disso.

## Indices — redundantes

| Tabela | Manter | Remover (candidato) | Motivo |
|---|---|---|---|
| `bairros` | `bairros_nome_oficial_key` (UNIQUE) | `idx_bairros_nome` | mesmo btree da UNIQUE |
| `escalas_feriados` | `idx_escalas_feriados_feriado_id` | `idx_escalas_feriados_feriado` | mesmo btree |
| `escala_feriados_membros` | `idx_escala_membros_escala_id` | `idx_escala_feriados_membros_escala_id` | mesmo btree |
| `escala_feriados_membros` | `idx_escala_membros_balconista_id` | `idx_escala_feriados_membros_balconista_id` | mesmo btree |
| `feriados` | `idx_feriados_ativo_data` | `idx_feriados_ativo` | prefixo esquerdo do composto |

`idx_feriados_data` e util (consulta so por data); nao remover junto.

## Indices — ausentes (candidatos, avaliar com `EXPLAIN` antes)

- `users(login)`: o login usa `ilike` em `login` + `pin`; sem indice, varredura total.
  `ilike` nao usa btree — exigiria `pg_trgm` (GIN) para acelerar.
- `encomendas`: so a PK; sem indice em `status`, `data_encomenda`, `cliente` ou `telefone`.
- `auditoria_encomendas`: so a PK; sem indice em `data_hora` ou `produto`.
- `clientes`: sem indice em `telefone` (busca provavel por telefone).
- `medicamentos_diversos`: sem indice em `produto` ou `codigo_diversos`.
- `rupturas`: tem indices bons; falta `nome_cliente` se houver busca por cliente.

## Constraints relevantes

- `escala_feriados_membros.escala_membros_pessoa_check`: exige exatamente um entre
  `balconista_id` (para BALCONISTA/CAIXA) e `motoboy_id` (para MOTOBOY). Bom.
- `escala_feriados_membros.escala_membros_escala_fk` com `ON DELETE CASCADE`.
- `feriados.feriados_created_by_fk` com `ON DELETE SET NULL`.
- `feriados` UNIQUE (`data`, `nome`).
- `escalas_feriados.escalas_feriados_horario_check`: `fim > inicio` quando ambos preenchidos.
- `users` nao tem UNIQUE em `pin` nem em `login`; `role` sem CHECK.
- `encomendas.status` sem CHECK (aceita qualquer texto).

## Triggers e funcoes

| Trigger | Tabela | Funcao | Evento |
|---|---|---|---|
| `trg_escala_membros_updated_at` | `escala_feriados_membros` | `atualizar_updated_at` | BEFORE UPDATE ROW |
| `trg_escalas_feriados_updated_at` | `escalas_feriados` | `atualizar_updated_at` | BEFORE UPDATE ROW |
| `trg_feriados_updated_at` | `feriados` | `update_updated_at_column` | BEFORE UPDATE ROW |

Funcoes `atualizar_updated_at` e `update_updated_at_column`: trigger, SECURITY INVOKER.

## Consultas adicionais no SQL Editor (2026-11-24)

- Policies: 12. Todas as condições visíveis usam `true` em `USING` e/ou `WITH CHECK`;
  não há isolamento por usuário. `urgencias` permite SELECT/DELETE a `anon` e
  `authenticated`; `users` tem ALL liberado a `public`.
- Tamanhos estimados: `auditoria_encomendas` 2,328 kB/13.939 linhas; `escala_feriados_membros`
  144 kB/96; `rupturas` 96 kB/24; `feriados` 96 kB/8; `escalas_feriados` 96 kB/8;
  `medicamentos_diversos` 80 kB/273; `encomendas` 80 kB/89; `bairros` 64 kB/95;
  `urgencias` 48 kB/0; `clientes` 32 kB/0; `users` 32 kB/12.
- Catálogo de funções e grants coletados no SQL Editor (consulta de leitura apenas).
  Nenhuma alteração foi feita no banco.

## Funções e grants confirmados (2026-11-24)

- Funções `public`: `atualizar_updated_at` e `update_updated_at_column`. Ambas têm
  `EXECUTE` para `anon` e `authenticated`; ACL inclui `PUBLIC`, `postgres`, `anon`,
  `authenticated` e `service_role`.
- Nas 12 tabelas públicas, `anon` e `authenticated` têm 12 concessões de cada privilégio:
  DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE e UPDATE.
- A consulta confirmou grants amplos no catálogo. O efeito de RLS continua sendo o
  descrito acima; `auditoria_encomendas` está sem RLS.
- Definições consultadas: `atualizar_updated_at()` define `NEW.updated_at = now()` e
  retorna `NEW`; `update_updated_at_column()` faz a mesma atribuição e retorno. Ambas
  são funções de trigger PL/pgSQL.

## Pendências anteriores — todas resolvidas

- Policies: registradas com USING/WITH CHECK em `rls.md` (2026-11-24).
- Índices: registrados em `indices.txt` e analisados em `rls.md` (5 redundantes, 6 lacunas).
- Constraints: registradas em `constraints.txt`.
- Funções, grants e tamanhos: coletados no catálogo do Supabase (2026-11-24).
- Escrita via `service_role`: confirmada apenas em duas Edge Functions (`admin-feriados` cria/atualiza/exclui feriados e escalas; `consulta-dna` consulta perfil do solicitante). Nenhum cliente de frontend referencia `service_role`.
