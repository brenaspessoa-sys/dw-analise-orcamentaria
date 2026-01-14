-- 1. CRIAÇÃO E POPULAÇÃO DAS DIMENSÕES DESCRITIVAS (SCHEMA: data_warehouse)

-- Dimensão ORGAO
CREATE TABLE data_warehouse.Dim_ORGAO (
    cod_orgao VARCHAR PRIMARY KEY,
    dsc_orgao VARCHAR
);
INSERT INTO data_warehouse.Dim_ORGAO (cod_orgao, dsc_orgao)
SELECT DISTINCT cod_orgao, dsc_orgao
FROM public.execucao_financeira_despesa
WHERE cod_orgao IS NOT NULL;

-- Dimensão FONTE
CREATE TABLE data_warehouse.Dim_FONTE (
    cod_fonte VARCHAR PRIMARY KEY,
    dsc_fonte VARCHAR
);
INSERT INTO data_warehouse.Dim_FONTE (cod_fonte, dsc_fonte)
SELECT DISTINCT cod_fonte, dsc_fonte
FROM public.execucao_financeira_despesa
WHERE cod_fonte IS NOT NULL;

-- Dimensão FUNCAO
CREATE TABLE data_warehouse.Dim_FUNCAO (
    cod_funcao VARCHAR PRIMARY KEY,
    dsc_funcao VARCHAR
);
INSERT INTO data_warehouse.Dim_FUNCAO (cod_funcao, dsc_funcao)
SELECT DISTINCT cod_funcao, dsc_funcao
FROM public.execucao_financeira_despesa
WHERE cod_funcao IS NOT NULL;

-- Dimensão SUBFUNCAO
CREATE TABLE data_warehouse.Dim_SUBFUNCAO (
    cod_subfuncao VARCHAR PRIMARY KEY,
    dsc_subfuncao VARCHAR
);
INSERT INTO data_warehouse.Dim_SUBFUNCAO (cod_subfuncao, dsc_subfuncao)
SELECT DISTINCT cod_subfuncao, dsc_subfuncao
FROM public.execucao_financeira_despesa
WHERE cod_subfuncao IS NOT NULL;

-- Dimensão PROGRAMA
CREATE TABLE data_warehouse.Dim_PROGRAMA (
    cod_programa VARCHAR PRIMARY KEY,
    dsc_programa VARCHAR
);
INSERT INTO data_warehouse.Dim_PROGRAMA (cod_programa, dsc_programa)
SELECT DISTINCT cod_programa, dsc_programa
FROM public.execucao_financeira_despesa
WHERE cod_programa IS NOT NULL;

-- Dimensão ELEMENTO
CREATE TABLE data_warehouse.Dim_ELEMENTO (
    cod_item_elemento VARCHAR PRIMARY KEY,
    dsc_item_elemento VARCHAR
);
INSERT INTO data_warehouse.Dim_ELEMENTO (cod_item_elemento, dsc_item_elemento)
SELECT DISTINCT cod_item_elemento, dsc_item_elemento
FROM public.execucao_financeira_despesa
WHERE cod_item_elemento IS NOT NULL;

-- Dimensão CATEGORIA
CREATE TABLE data_warehouse.Dim_CATEGORIA (
    cod_item_categoria VARCHAR PRIMARY KEY,
    dsc_item_categoria VARCHAR
);
INSERT INTO data_warehouse.Dim_CATEGORIA (cod_item_categoria, dsc_item_categoria)
SELECT DISTINCT cod_item_categoria, dsc_item_categoria
FROM public.execucao_financeira_despesa
WHERE cod_item_categoria IS NOT NULL;

-- Dimensão GRUPO
CREATE TABLE data_warehouse.Dim_GRUPO (
    cod_item_grupo VARCHAR PRIMARY KEY,
    dsc_item_grupo VARCHAR
);
INSERT INTO data_warehouse.Dim_GRUPO (cod_item_grupo, dsc_item_grupo)
SELECT DISTINCT cod_item_grupo, dsc_item_grupo
FROM public.execucao_financeira_despesa
WHERE cod_item_grupo IS NOT NULL;

-- Dimensão MODALIDADE
CREATE TABLE data_warehouse.Dim_MODALIDADE (
    cod_item_modalidade VARCHAR PRIMARY KEY,
    dsc_item_modalidade VARCHAR
);
INSERT INTO data_warehouse.Dim_MODALIDADE (cod_item_modalidade, dsc_item_modalidade)
SELECT DISTINCT cod_item_modalidade, dsc_item_modalidade
FROM public.execucao_financeira_despesa
WHERE cod_item_modalidade IS NOT NULL;

-- Dimensão de Tempo (DATA)
CREATE TABLE data_warehouse.Dim_DATA (
    id_data INTEGER PRIMARY KEY, -- Chave no formato YYYYMMDD
    data DATE NOT NULL,
    num_dia INTEGER NOT NULL,
    num_mes INTEGER NOT NULL,
    dsc_mes VARCHAR(15) NOT NULL,
    num_ano INTEGER NOT NULL,
    num_trimestre INTEGER NOT NULL,
    dsc_dia_semana VARCHAR(10) NOT NULL
);


-- População da Dimensão DATA

-- 1. Limpa a tabela
TRUNCATE TABLE data_warehouse.Dim_DATA CASCADE;

-- 2. Inserção com Cast Explícito para Texto
INSERT INTO data_warehouse.Dim_DATA (id_data, data, num_dia, num_mes, dsc_mes, num_ano, num_trimestre, dsc_dia_semana)
WITH datas_brutas AS (
    SELECT CAST(dth_empenho AS TEXT) AS texto_data FROM public.execucao_financeira_despesa
    UNION
    SELECT CAST(dth_pagamento AS TEXT) AS texto_data FROM public.execucao_financeira_despesa
),
datas_tratadas AS (
    SELECT DISTINCT
        CASE 
            -- Como agora garantimos que é texto, o TRIM e o REGEX (~) vão funcionar sem erro
            
            -- CASO 1: Formato ISO (YYYY-MM-DD...)
            WHEN TRIM(texto_data) ~ '^\d{4}-\d{2}-\d{2}' THEN 
                TO_DATE(LEFT(TRIM(texto_data), 10), 'YYYY-MM-DD')
            
            -- CASO 2: Formato Brasileiro (DD/MM/YYYY...)
            WHEN TRIM(texto_data) ~ '^\d{1,2}/\d{1,2}/\d{4}' THEN 
                TO_DATE(LEFT(TRIM(texto_data), 10), 'DD/MM/YYYY')
            
            ELSE NULL 
        END AS data
    FROM datas_brutas
    WHERE NULLIF(TRIM(texto_data), '') IS NOT NULL
)
SELECT
    -- Gera ID: YYYYMMDD
    (EXTRACT(YEAR FROM dt.data) * 10000 + EXTRACT(MONTH FROM dt.data) * 100 + EXTRACT(DAY FROM dt.data))::INTEGER AS id_data,
    dt.data,
    EXTRACT(DAY FROM dt.data)::INTEGER AS num_dia,
    EXTRACT(MONTH FROM dt.data)::INTEGER AS num_mes,
    CASE EXTRACT(MONTH FROM dt.data)
        WHEN 1 THEN 'Janeiro' WHEN 2 THEN 'Fevereiro' WHEN 3 THEN 'Março'
        WHEN 4 THEN 'Abril' WHEN 5 THEN 'Maio' WHEN 6 THEN 'Junho'
        WHEN 7 THEN 'Julho' WHEN 8 THEN 'Agosto' WHEN 9 THEN 'Setembro'
        WHEN 10 THEN 'Outubro' WHEN 11 THEN 'Novembro' WHEN 12 THEN 'Dezembro'
    END AS dsc_mes,
    EXTRACT(YEAR FROM dt.data)::INTEGER AS num_ano,
    EXTRACT(QUARTER FROM dt.data)::INTEGER AS num_trimestre,
    CASE EXTRACT(DOW FROM dt.data)
        WHEN 0 THEN 'Domingo' WHEN 1 THEN 'Segunda-feira' WHEN 2 THEN 'Terça-feira'
        WHEN 3 THEN 'Quarta-feira' WHEN 4 THEN 'Quinta-feira'
        WHEN 5 THEN 'Sexta-feira' WHEN 6 THEN 'Sábado'
    END AS dsc_dia_semana
FROM datas_tratadas dt
WHERE dt.data IS NOT NULL
ON CONFLICT (id_data) DO NOTHING;

-- 2. CRIAÇÃO E POPULAÇÃO DA TABELA DE FATOS (SCHEMA: data_warehouse)

CREATE TABLE data_warehouse.Fato_Despesa (
    id INTEGER NOT NULL PRIMARY KEY,

    -- Chaves Estrangeiras (FKs) para as dimensões descritivas no schema data_warehouse
    cod_orgao VARCHAR REFERENCES data_warehouse.Dim_ORGAO(cod_orgao),
    cod_fonte VARCHAR REFERENCES data_warehouse.Dim_FONTE(cod_fonte),
    cod_funcao VARCHAR REFERENCES data_warehouse.Dim_FUNCAO(cod_funcao),
    cod_subfuncao VARCHAR REFERENCES data_warehouse.Dim_SUBFUNCAO(cod_subfuncao),
    cod_programa VARCHAR REFERENCES data_warehouse.Dim_PROGRAMA(cod_programa),
    cod_item_elemento VARCHAR REFERENCES data_warehouse.Dim_ELEMENTO(cod_item_elemento),
    cod_item_categoria VARCHAR REFERENCES data_warehouse.Dim_CATEGORIA(cod_item_categoria),
    cod_item_grupo VARCHAR REFERENCES data_warehouse.Dim_GRUPO(cod_item_grupo),
    cod_item_modalidade VARCHAR REFERENCES data_warehouse.Dim_MODALIDADE(cod_item_modalidade),
    
    -- FKs para a Dimensão de Data no schema data_warehouse
    id_data_empenho INTEGER REFERENCES data_warehouse.Dim_DATA(id_data),
    id_data_pagamento INTEGER REFERENCES data_warehouse.Dim_DATA(id_data),

    -- Colunas contextuais e Fatos/Métricas
    num_ano VARCHAR NOT NULL,
    cod_ne VARCHAR NOT NULL,
    cod_np VARCHAR,
    vlr_empenho NUMERIC(18,2),
    vlr_pagamento NUMERIC(18,2)
);

-- População da Tabela de Fatos
INSERT INTO data_warehouse.Fato_Despesa (
    id, num_ano, cod_ne, cod_np,
    cod_orgao, cod_fonte, cod_funcao, cod_subfuncao, cod_programa, 
    cod_item_elemento, cod_item_categoria, cod_item_grupo, cod_item_modalidade,
    id_data_empenho, id_data_pagamento,
    vlr_empenho, vlr_pagamento
)
SELECT
    t.id,
    t.num_ano,
    t.cod_ne,
    t.cod_np,
    
    t.cod_orgao,
    t.cod_fonte,
    t.cod_funcao,
    t.cod_subfuncao,
    t.cod_programa,
    t.cod_item_elemento,
    t.cod_item_categoria,
    t.cod_item_grupo,
    t.cod_item_modalidade,
    
    -- Geração da Chave Estrangeira de Data para Empenho (YYYYMMDD)
    CASE 
        WHEN t.dth_empenho IS NOT NULL THEN (EXTRACT(YEAR FROM t.dth_empenho::date) * 10000 + EXTRACT(MONTH FROM t.dth_empenho::date) * 100 + EXTRACT(DAY FROM t.dth_empenho::date))::INTEGER
        ELSE NULL 
    END AS id_data_empenho,
    
    -- Geração da Chave Estrangeira de Data para Pagamento (YYYYMMDD)
    CASE 
        WHEN t.dth_pagamento IS NOT NULL THEN (EXTRACT(YEAR FROM t.dth_pagamento::date) * 10000 + EXTRACT(MONTH FROM t.dth_pagamento::date) * 100 + EXTRACT(DAY FROM t.dth_pagamento::date))::INTEGER
        ELSE NULL 
    END AS id_data_pagamento,
    
    t.vlr_empenho,
    t.vlr_pagamento
FROM public.execucao_financeira_despesa t;

-- REFAZER AS CONSTRAINTS (Indispensável após o CASCADE)

ALTER TABLE data_warehouse.Fato_Despesa DROP CONSTRAINT IF EXISTS fk_fato_data_empenho;
ALTER TABLE data_warehouse.Fato_Despesa DROP CONSTRAINT IF EXISTS fk_fato_data_pagamento;

ALTER TABLE data_warehouse.Fato_Despesa 
ADD CONSTRAINT fk_fato_data_empenho 
FOREIGN KEY (id_data_empenho) REFERENCES data_warehouse.Dim_DATA(id_data);

ALTER TABLE data_warehouse.Fato_Despesa 
ADD CONSTRAINT fk_fato_data_pagamento 
FOREIGN KEY (id_data_pagamento) REFERENCES data_warehouse.Dim_DATA(id_data);

-- AJUSTES 

-- *** PASSO 0: Limpar qualquer transação anterior (Execute isso separadamente no seu cliente SQL) ***
ROLLBACK;

-- 1. INÍCIO DA TRANSAÇÃO
BEGIN;

-- ==============================================================================
-- 2. INSERÇÃO DE REGISTROS 'DESCONHECIDO' NAS DIMENSÕES (Chaves Nulas)
-- ==============================================================================

-- Dimensões VARCHAR (Chave Desconhecida: '-1')
INSERT INTO data_warehouse.dim_categoria (cod_item_categoria, dsc_item_categoria) VALUES ('-1', 'Categoria Desconhecida') ON CONFLICT (cod_item_categoria) DO NOTHING;
INSERT INTO data_warehouse.dim_elemento (cod_item_elemento, dsc_item_elemento) VALUES ('-1', 'Elemento Desconhecido') ON CONFLICT (cod_item_elemento) DO NOTHING;
INSERT INTO data_warehouse.dim_fonte (cod_fonte, dsc_fonte) VALUES ('-1', 'Fonte Desconhecida') ON CONFLICT (cod_fonte) DO NOTHING;
INSERT INTO data_warehouse.dim_funcao (cod_funcao, dsc_funcao) VALUES ('-1', 'Função Desconhecida') ON CONFLICT (cod_funcao) DO NOTHING;
INSERT INTO data_warehouse.dim_grupo (cod_item_grupo, dsc_item_grupo) VALUES ('-1', 'Grupo Desconhecido') ON CONFLICT (cod_item_grupo) DO NOTHING;
INSERT INTO data_warehouse.dim_modalidade (cod_item_modalidade, dsc_item_modalidade) VALUES ('-1', 'Modalidade Desconhecida') ON CONFLICT (cod_item_modalidade) DO NOTHING;
INSERT INTO data_warehouse.dim_orgao (cod_orgao, dsc_orgao) VALUES ('-1', 'Órgão Desconhecido') ON CONFLICT (cod_orgao) DO NOTHING;
INSERT INTO data_warehouse.dim_programa (cod_programa, dsc_programa) VALUES ('-1', 'Programa Desconhecido') ON CONFLICT (cod_programa) DO NOTHING;
INSERT INTO data_warehouse.dim_subfuncao (cod_subfuncao, dsc_subfuncao) VALUES ('-1', 'Subfunção Desconhecida') ON CONFLICT (cod_subfuncao) DO NOTHING;

-- Dimensão DATA (Chave Desconhecida: 0)
-- CORRIGIDO: Incluída a coluna 'num_trimestre' com o valor '0' (resolve erro 23502).
INSERT INTO data_warehouse.dim_data (id_data, data, num_dia, num_mes, dsc_mes, num_ano, num_trimestre, dsc_dia_semana)
VALUES (0, '1900-01-01', 1, 1, 'Desconhecido', 1900, 0, 'Desconhecido')
ON CONFLICT (id_data) DO NOTHING;


-- ==============================================================================
-- 3. TRATAMENTO DOS VALORES NULL NA TABELA FATO (`data_warehouse.fato_despesa`)
-- ==============================================================================

-- 3.1. TRATAMENTO DAS CHAVES ESTRANGEIRAS (Substituir NULLs por '-1' ou '0')
UPDATE data_warehouse.fato_despesa SET cod_orgao = '-1' WHERE cod_orgao IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_fonte = '-1' WHERE cod_fonte IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_funcao = '-1' WHERE cod_funcao IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_subfuncao = '-1' WHERE cod_subfuncao IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_programa = '-1' WHERE cod_programa IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_item_elemento = '-1' WHERE cod_item_elemento IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_item_categoria = '-1' WHERE cod_item_categoria IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_item_grupo = '-1' WHERE cod_item_grupo IS NULL;
UPDATE data_warehouse.fato_despesa SET cod_item_modalidade = '-1' WHERE cod_item_modalidade IS NULL;
UPDATE data_warehouse.fato_despesa SET id_data_empenho = 0 WHERE id_data_empenho IS NULL;
UPDATE data_warehouse.fato_despesa SET id_data_pagamento = 0 WHERE id_data_pagamento IS NULL;


-- 3.2. TRATAMENTO DAS MÉTRICAS (Substituir NULLs por 0.00)
UPDATE data_warehouse.fato_despesa
SET vlr_empenho = 0.00
WHERE vlr_empenho IS NULL;

UPDATE data_warehouse.fato_despesa
SET vlr_pagamento = 0.00
WHERE vlr_pagamento IS NULL;


-- ==============================================================================
-- 4. ALTERAR O SCHEMA DA TABELA FATO (Adicionar a restrição NOT NULL em Chaves e Métricas)
-- ==============================================================================

ALTER TABLE data_warehouse.fato_despesa
ALTER COLUMN cod_orgao SET NOT NULL,
ALTER COLUMN cod_fonte SET NOT NULL,
ALTER COLUMN cod_funcao SET NOT NULL,
ALTER COLUMN cod_subfuncao SET NOT NULL,
ALTER COLUMN cod_programa SET NOT NULL,
ALTER COLUMN cod_item_elemento SET NOT NULL,
ALTER COLUMN cod_item_categoria SET NOT NULL,
ALTER COLUMN cod_item_grupo SET NOT NULL,
ALTER COLUMN cod_item_modalidade SET NOT NULL,
ALTER COLUMN id_data_empenho SET NOT NULL,
ALTER COLUMN id_data_pagamento SET NOT NULL,
ALTER COLUMN vlr_empenho SET NOT NULL,
ALTER COLUMN vlr_pagamento SET NOT NULL;


-- 5. FINALIZAÇÃO DA TRANSAÇÃO
COMMIT;

