import { describe, it, expect, vi, beforeEach } from 'vitest';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

// Supabase é substituído: nenhum acesso a banco real.
const insertMock = vi.fn();
vi.mock('../infrastructure/supabase/supabaseClient', () => ({
  supabase: {
    from: () => ({
      insert: (registros) => {
        insertMock(registros);
        return { select: async () => ({ data: [{ id: 1, ...registros[0] }], error: null }) };
      }
    })
  }
}));

import { RupturasRepository } from '../infrastructure/supabase/repositories/RupturasRepository';

const payloadBase = {
  nome_produto: 'dipirona 500mg',
  quantidade_solicitada: 2,
  nome_cliente: 'Cliente Teste',
  canal_procura: 'BALCÃO',
  usuario_registro: 'Balcão Teste'
};

describe('RupturasRepository.criar — grupo do produto', () => {
  beforeEach(() => {
    insertMock.mockClear();
  });

  it('grava o grupo informado no registro', async () => {
    await RupturasRepository.criar({ ...payloadBase, grupo: 'Similar' });

    expect(insertMock).toHaveBeenCalledTimes(1);
    expect(insertMock.mock.calls[0][0][0].grupo).toBe('Similar');
  });

  it('recusa salvar ruptura sem grupo (grupo é obrigatório no cadastro)', async () => {
    await expect(RupturasRepository.criar({ ...payloadBase })).rejects.toThrow('O grupo do produto é obrigatório.');
    expect(insertMock).not.toHaveBeenCalled();
  });

  it('recusa salvar ruptura com grupo em branco', async () => {
    await expect(RupturasRepository.criar({ ...payloadBase, grupo: '   ' })).rejects.toThrow(
      'O grupo do produto é obrigatório.'
    );
    expect(insertMock).not.toHaveBeenCalled();
  });
});

describe('FaltasRupturasPage — validação de grupo na tela (contrato do código-fonte)', () => {
  const fonte = readFileSync(
    fileURLToPath(new URL('../features/rupturas/FaltasRupturasPage.jsx', import.meta.url)),
    'utf8'
  );

  it('oferece exatamente os 5 grupos do cadastro de ruptura', () => {
    expect(fonte).toContain("const GRUPOS = ['Genérico', 'Similar', 'Ético', 'Perfumaria', 'Oficinal'];");
  });

  it('marca o campo grupo como obrigatório no formulário', () => {
    expect(fonte).toContain("register('grupo', { required: 'Selecione o grupo do produto.' })");
  });

  it('bloqueia o envio no handleSubmit quando o grupo está vazio', () => {
    expect(fonte).toMatch(/if \(!data\.grupo\) \{\s*setFormError\('O grupo do produto é obrigatório\.'\);\s*return;\s*\}/);
  });
});
