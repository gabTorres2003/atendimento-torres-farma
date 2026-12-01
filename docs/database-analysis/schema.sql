-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.users (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nome text NOT NULL,
  pin character varying NOT NULL,
  role text NOT NULL DEFAULT 'balconista'::text,
  ativo boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  login text,
  CONSTRAINT users_pkey PRIMARY KEY (id)
);
CREATE TABLE public.medicamentos_diversos (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  produto text NOT NULL,
  codigo_diversos text,
  preco numeric,
  categoria text NOT NULL,
  classificacao text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT medicamentos_diversos_pkey PRIMARY KEY (id)
);
CREATE TABLE public.encomendas (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  cliente text NOT NULL,
  telefone text,
  produto text NOT NULL,
  data_encomenda date,
  status text DEFAULT 'Pendente'::text,
  fornecedor text,
  vendedor text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  quantidade text DEFAULT '1'::text,
  pagamento text DEFAULT 'Receber na entrega'::text,
  comprado boolean DEFAULT false,
  data_compra date,
  entregue boolean DEFAULT false,
  codigo_produto text,
  data_prevista date,
  fornecedor_sugerido text,
  CONSTRAINT encomendas_pkey PRIMARY KEY (id)
);
CREATE TABLE public.auditoria_encomendas (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  vendedor text NOT NULL,
  acao text NOT NULL,
  produto text,
  detalhes text,
  data_hora timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT auditoria_encomendas_pkey PRIMARY KEY (id)
);
CREATE TABLE public.rupturas (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nome_produto text NOT NULL,
  ean_dna text,
  canal_procura text NOT NULL DEFAULT 'BALCÃO'::text CHECK (canal_procura = ANY (ARRAY['BALCÃO'::text, 'WHATSAPP'::text, 'TELEFONE'::text, 'OUTROS'::text])),
  nome_cliente text NOT NULL,
  quantidade_solicitada integer NOT NULL DEFAULT 1 CHECK (quantidade_solicitada > 0),
  telefone_cliente text,
  usuario_registro text NOT NULL DEFAULT 'Balcão'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT rupturas_pkey PRIMARY KEY (id)
);
CREATE TABLE public.feriados (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  data date NOT NULL,
  nome text NOT NULL,
  abrangencia text NOT NULL CHECK (abrangencia = ANY (ARRAY['NACIONAL'::text, 'ESTADUAL'::text, 'MUNICIPAL'::text])),
  natureza text NOT NULL DEFAULT 'FERIADO'::text CHECK (natureza = ANY (ARRAY['FERIADO'::text, 'PONTO_FACULTATIVO'::text])),
  observacao text,
  ativo boolean NOT NULL DEFAULT true,
  created_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT feriados_pkey PRIMARY KEY (id),
  CONSTRAINT feriados_created_by_fk FOREIGN KEY (created_by) REFERENCES public.users(id)
);
CREATE TABLE public.escalas_feriados (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  feriado_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'RASCUNHO'::text CHECK (status = ANY (ARRAY['RASCUNHO'::text, 'PENDENTE'::text, 'CONFIRMADA'::text])),
  horario_inicio time without time zone,
  horario_fim time without time zone,
  criada_por uuid,
  confirmada_por uuid,
  criada_em timestamp with time zone NOT NULL DEFAULT now(),
  confirmada_em timestamp with time zone,
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT escalas_feriados_pkey PRIMARY KEY (id),
  CONSTRAINT escalas_feriados_feriado_fk FOREIGN KEY (feriado_id) REFERENCES public.feriados(id),
  CONSTRAINT escalas_feriados_criada_por_fk FOREIGN KEY (criada_por) REFERENCES public.users(id),
  CONSTRAINT escalas_feriados_confirmada_por_fk FOREIGN KEY (confirmada_por) REFERENCES public.users(id)
);
CREATE TABLE public.escala_feriados_membros (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  escala_id uuid NOT NULL,
  tipo_funcionario text NOT NULL CHECK (tipo_funcionario = ANY (ARRAY['BALCONISTA'::text, 'CAIXA'::text, 'MOTOBOY'::text])),
  balconista_id uuid,
  situacao text NOT NULL DEFAULT 'FOLGA'::text CHECK (situacao = ANY (ARRAY['TRABALHA'::text, 'FOLGA'::text])),
  horario_inicio time without time zone,
  horario_fim time without time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  motoboy_id uuid,
  CONSTRAINT escala_feriados_membros_pkey PRIMARY KEY (id),
  CONSTRAINT escala_membros_escala_fk FOREIGN KEY (escala_id) REFERENCES public.escalas_feriados(id),
  CONSTRAINT escala_membros_balconista_fk FOREIGN KEY (balconista_id) REFERENCES public.users(id)
);
CREATE TABLE public.urgencias (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nome_produto text NOT NULL,
  ean_dna text,
  falta_dna boolean NOT NULL DEFAULT false,
  usuario_registro text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  quantidade integer NOT NULL DEFAULT 1 CHECK (quantidade > 0),
  CONSTRAINT urgencias_pkey PRIMARY KEY (id)
);
CREATE TABLE public.bairros (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nome_oficial text NOT NULL UNIQUE,
  ativo boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT bairros_pkey PRIMARY KEY (id)
);
CREATE TABLE public.clientes (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nome text NOT NULL,
  telefone text NOT NULL,
  rua text NOT NULL,
  numero text NOT NULL,
  bairro_id uuid NOT NULL,
  referencia text,
  cidade text NOT NULL DEFAULT 'CAMPOS DOS GOYTACAZES'::text,
  cidade_codigo_dna text NOT NULL DEFAULT '3190'::text,
  data_nascimento date,
  usuario_registro text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT clientes_pkey PRIMARY KEY (id),
  CONSTRAINT clientes_bairro_id_fkey FOREIGN KEY (bairro_id) REFERENCES public.bairros(id)
);