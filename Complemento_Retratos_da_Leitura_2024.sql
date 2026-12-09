/* =====================================================================
   Complemento de contexto externo — Retratos da Leitura no Brasil, 2024
   Compatível com Banco_Biblioteca_Fatec_SQLServer_versão Melhorada 3.2.

   Este arquivo é aditivo: não apaga nem altera tabelas existentes.
   Registra resultados nacionais publicados pelo Instituto Pró-Livro em
   estruturas separadas dos dados observados da Biblioteca Arthur Riedel.

   Não importa projeções municipais/regionais da planilha de trabalho: a
   pesquisa de referência é nacional e não publica estimativas para Sorocaba,
   RMS ou São Roque. Consulte Diagnostico_Pesquisa_Leitura_2024.md.
   ===================================================================== */

IF DB_ID(N'BibliotecaPesquisaFatec') IS NULL
    CREATE DATABASE BibliotecaPesquisaFatec;
GO

USE BibliotecaPesquisaFatec;
GO
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.EstudoExterno', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.EstudoExterno (
        EstudoID          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_EstudoExterno PRIMARY KEY,
        Codigo            NVARCHAR(50) NOT NULL CONSTRAINT UQ_EstudoExterno_Codigo UNIQUE,
        Nome              NVARCHAR(200) NOT NULL,
        Instituicao       NVARCHAR(150) NOT NULL,
        AnoPublicacao     SMALLINT NOT NULL,
        Geografia         NVARCHAR(100) NOT NULL,
        PublicoAlvo       NVARCHAR(300) NOT NULL,
        Amostra           INT NULL,
        MunicipiosAmostra INT NULL,
        ColetaInicio      DATE NULL,
        ColetaFim         DATE NULL,
        MargemErroPP      DECIMAL(5,2) NULL,
        URL               NVARCHAR(500) NULL,
        Observacoes       NVARCHAR(1000) NULL,
        CONSTRAINT CK_EstudoExterno_Ano CHECK (AnoPublicacao BETWEEN 1900 AND 2100),
        CONSTRAINT CK_EstudoExterno_Amostra CHECK (Amostra IS NULL OR Amostra > 0),
        CONSTRAINT CK_EstudoExterno_Municipios CHECK (MunicipiosAmostra IS NULL OR MunicipiosAmostra > 0),
        CONSTRAINT CK_EstudoExterno_Coleta CHECK (ColetaFim IS NULL OR ColetaInicio IS NULL OR ColetaFim >= ColetaInicio)
    );
END;
GO

IF OBJECT_ID(N'dbo.IndicadorEstudoExterno', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.IndicadorEstudoExterno (
        IndicadorExternoID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_IndicadorEstudoExterno PRIMARY KEY,
        EstudoID           INT NOT NULL CONSTRAINT FK_IndicadorExterno_Estudo REFERENCES dbo.EstudoExterno(EstudoID),
        Codigo             NVARCHAR(80) NOT NULL,
        Dimensao           NVARCHAR(80) NOT NULL,
        Categoria          NVARCHAR(200) NULL,
        Valor              DECIMAL(14,4) NOT NULL,
        Unidade            NVARCHAR(30) NOT NULL,
        AnoReferencia      SMALLINT NOT NULL,
        Universo           NVARCHAR(300) NOT NULL,
        BaseRespondentes   INT NULL,
        Pergunta           NVARCHAR(100) NULL,
        PaginaFonte        SMALLINT NULL,
        TipoDado           NVARCHAR(40) NOT NULL,
        Observacoes        NVARCHAR(1000) NULL,
        CONSTRAINT UQ_IndicadorExterno_EstudoCodigo UNIQUE (EstudoID, Codigo),
        CONSTRAINT CK_IndicadorExterno_Base CHECK (BaseRespondentes IS NULL OR BaseRespondentes > 0),
        CONSTRAINT CK_IndicadorExterno_Tipo CHECK (TipoDado IN (N'Resultado publicado', N'Estimativa populacional'))
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.EstudoExterno WHERE Codigo = N'IPL_RETRATOS_2024')
BEGIN
    INSERT INTO dbo.EstudoExterno
        (Codigo, Nome, Instituicao, AnoPublicacao, Geografia, PublicoAlvo,
         Amostra, MunicipiosAmostra, ColetaInicio, ColetaFim, MargemErroPP, URL, Observacoes)
    VALUES
        (N'IPL_RETRATOS_2024',
         N'Retratos da Leitura no Brasil — 6ª edição',
         N'Instituto Pró-Livro / Ipec', 2024, N'Brasil; divulgação permite recortes por UF e região, não por RMS ou município',
         N'População residente com 5 anos ou mais, alfabetizada ou não',
         5504, 208, '20240430', '20240731', 1.00,
         N'https://www.prolivro.org.br/wp-content/uploads/2024/11/Apresentac%CC%A7a%CC%83o_Retratos_da_Leitura_2024_13-11_SITE.pdf',
         N'Entrevistas domiciliares face a face. A margem de erro de 1 ponto percentual refere-se ao total da amostra; não deve ser aplicada como margem local.');
END;
GO

DECLARE @EstudoID INT = (SELECT EstudoID FROM dbo.EstudoExterno WHERE Codigo = N'IPL_RETRATOS_2024');

DECLARE @Dados TABLE (
    Codigo NVARCHAR(80), Dimensao NVARCHAR(80), Categoria NVARCHAR(200),
    Valor DECIMAL(14,4), Unidade NVARCHAR(30), AnoReferencia SMALLINT,
    Universo NVARCHAR(300), BaseRespondentes INT NULL, Pergunta NVARCHAR(100) NULL,
    PaginaFonte SMALLINT NULL, TipoDado NVARCHAR(40), Observacoes NVARCHAR(1000) NULL
);

INSERT INTO @Dados
    (Codigo, Dimensao, Categoria, Valor, Unidade, AnoReferencia, Universo,
     BaseRespondentes, Pergunta, PaginaFonte, TipoDado, Observacoes)
VALUES
-- Indicadores nacionais gerais: não são estimativas da biblioteca ou de municípios.
(N'LEITORES_3M', N'Condição leitora', N'Leitores', 47, N'%', 2024,
 N'População brasileira residente com 5 anos ou mais', 5504, NULL, 15, N'Resultado publicado',
 N'Leu inteiro ou em partes pelo menos um livro, de qualquer gênero e suporte, nos três meses anteriores à pesquisa.'),
(N'NAO_LEITORES_3M', N'Condição leitora', N'Não leitores', 53, N'%', 2024,
 N'População brasileira residente com 5 anos ou mais', 5504, NULL, 15, N'Resultado publicado',
 N'Declarou não ter lido livro ou parte de livro nos três meses anteriores; pode ter lido nos últimos 12 meses.'),
(N'LEITORES_ESTIMADOS_BR', N'Condição leitora', N'Leitores estimados no Brasil', 93.4, N'milhões', 2024,
 N'População brasileira com 5 anos ou mais; estimativa publicada pelo estudo', 5504, NULL, 15, N'Estimativa populacional',
 N'Valor nacional publicado. Não redistribuir para municípios ou RMS como se fosse resultado observado local.'),
(N'MEDIA_LIVROS_ANO_TOTAL', N'Livros lidos em 12 meses', N'Total', 3.96, N'livros/ano', 2024,
 N'Todos os entrevistados', 5504, NULL, 30, N'Resultado publicado', N'Média nacional; inclui livros inteiros e em partes.'),
(N'MEDIA_LIVROS_ANO_INTEIROS', N'Livros lidos em 12 meses', N'Inteiros', 2.07, N'livros/ano', 2024,
 N'Todos os entrevistados', 5504, NULL, 30, N'Resultado publicado', N'Média nacional.'),
(N'MEDIA_LIVROS_ANO_PARTES', N'Livros lidos em 12 meses', N'Em partes', 1.89, N'livros/ano', 2024,
 N'Todos os entrevistados', 5504, NULL, 30, N'Resultado publicado', N'Média nacional.'),

-- Gêneros lidos no último ano; pergunta de múltipla escolha, portanto percentuais
-- não são partes exclusivas e não devem somar 100%.
(N'GEN_BIBLIA', N'Gênero lido no último ano', N'Bíblia', 38, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_CONTOS', N'Gênero lido no último ano', N'Contos', 22, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_ROMANCE', N'Gênero lido no último ano', N'Romance', 20, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_RELIGIOSOS', N'Gênero lido no último ano', N'Religiosos (exceto Bíblia)', 17, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_POESIA', N'Gênero lido no último ano', N'Poesia', 12, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_HUMANIDADES', N'Gênero lido no último ano', N'História, Economia, Política, Filosofia ou Ciências Sociais', 12, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_INFANTIS', N'Gênero lido no último ano', N'Infantis', 11, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_DIDATICOS', N'Gênero lido no último ano', N'Didáticos', 11, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_HQ_GIBIS_RPG', N'Gênero lido no último ano', N'Histórias em quadrinhos, gibis ou RPG', 10, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_BIOGRAFIAS', N'Gênero lido no último ano', N'Biografias', 9, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_AUTOAJUDA', N'Gênero lido no último ano', N'Autoajuda', 9, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_CIENCIAS', N'Gênero lido no último ano', N'Ciências', 8, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_TECNICOS', N'Gênero lido no último ano', N'Técnicos ou universitários para formação profissional', 8, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_CULINARIA_ARTESANATO', N'Gênero lido no último ano', N'Culinária, artesanato ou como fazer', 8, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_ARTES', N'Gênero lido no último ano', N'Artes', 7, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_SAUDE_DIETAS', N'Gênero lido no último ano', N'Saúde e dietas', 6, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_EDUCACAO_PEDAGOGIA', N'Gênero lido no último ano', N'Educação ou pedagogia', 6, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_JUVENIS', N'Gênero lido no último ano', N'Juvenis', 5, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_LINGUAS', N'Gênero lido no último ano', N'Línguas', 4, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_VIAGENS_ESPORTES', N'Gênero lido no último ano', N'Viagens e esportes', 4, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_DIREITO', N'Gênero lido no último ano', N'Direito', 4, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_ESOTERISMO', N'Gênero lido no último ano', N'Esoterismo ou ocultismo', 2, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_ENCICLOPEDIAS', N'Gênero lido no último ano', N'Enciclopédias e dicionários', 2, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_OUTROS', N'Gênero lido no último ano', N'Outros', 0, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla; categorias podem se sobrepor.'),
(N'GEN_NSR', N'Gênero lido no último ano', N'Não sabe ou não respondeu', 2, N'%', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Resposta múltipla.'),
(N'MEDIA_GENEROS_LEITOR', N'Gênero lido no último ano', N'Média de gêneros por entrevistado', 2.4, N'gêneros/respondente', 2024, N'Leitores', 2547, N'P.37', 47, N'Resultado publicado', N'Por ser pergunta de múltipla escolha, os percentuais de gênero não somam 100%.'),

-- Formato do último livro e preferência; são perguntas e universos distintos.
(N'FORMATO_ULTIMO_PAPEL', N'Formato do último livro', N'Em papel', 83, N'%', 2024, N'Leitores', 2547, N'C2', 102, N'Resultado publicado', NULL),
(N'FORMATO_ULTIMO_DIGITAL', N'Formato do último livro', N'Digital', 16, N'%', 2024, N'Leitores', 2547, N'C2', 102, N'Resultado publicado', NULL),
(N'FORMATO_ULTIMO_NSR', N'Formato do último livro', N'Não sabe ou não respondeu', 0, N'%', 2024, N'Leitores', 2547, N'C2', 102, N'Resultado publicado', NULL),
(N'PREFERENCIA_PAPEL', N'Preferência de formato', N'Livros em papel', 57, N'%', 2024, N'Pessoas que já leram livro digital e leram livro nos últimos 3 meses', 846, NULL, 103, N'Resultado publicado', N'Base condicional; não equivale à preferência de toda a população.'),
(N'PREFERENCIA_DIGITAL', N'Preferência de formato', N'Livros digitais', 22, N'%', 2024, N'Pessoas que já leram livro digital e leram livro nos últimos 3 meses', 846, NULL, 103, N'Resultado publicado', N'Base condicional; não equivale à preferência de toda a população.'),
(N'PREFERENCIA_AMBOS', N'Preferência de formato', N'Ambos ou tanto faz', 21, N'%', 2024, N'Pessoas que já leram livro digital e leram livro nos últimos 3 meses', 846, NULL, 103, N'Resultado publicado', N'Base condicional; não equivale à preferência de toda a população.'),

-- Indicadores digitais também são nacionais e têm bases específicas.
(N'OUVIU_FALAR_EBOOK', N'Familiaridade digital', N'Já ouviu falar de livros digitais', 48, N'%', 2024, N'População brasileira residente com 5 anos ou mais', 5504, N'P.70', 99, N'Resultado publicado', NULL),
(N'QUER_CONHECER_EBOOK', N'Familiaridade digital', N'Nunca ouviu falar, mas gostaria de conhecer', 4, N'%', 2024, N'População brasileira residente com 5 anos ou mais', 5504, N'P.70', 99, N'Resultado publicado', N'Categorias podem totalizar menos de 100% por arredondamento.'),
(N'NUNCA_OUVIU_EBOOK', N'Familiaridade digital', N'Nunca ouviu falar de livros digitais', 47, N'%', 2024, N'População brasileira residente com 5 anos ou mais', 5504, N'P.70', 99, N'Resultado publicado', N'Categorias podem totalizar menos de 100% por arredondamento.'),
(N'JA_LEU_EBOOK', N'Familiaridade digital', N'Já leu algum livro digital', 38, N'%', 2024, N'Pessoas que já ouviram falar de livros digitais', 2648, N'P.71', 99, N'Resultado publicado', N'Não representa percentual sobre toda a população.'),
(N'DISPOSITIVO_CELULAR', N'Dispositivo de leitura digital', N'Celular ou smartphone', 75, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.72', 100, N'Resultado publicado', N'Pergunta de múltipla escolha; dispositivos podem se sobrepor.'),
(N'DISPOSITIVO_COMPUTADOR', N'Dispositivo de leitura digital', N'Computador', 28, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.72', 100, N'Resultado publicado', N'Pergunta de múltipla escolha; dispositivos podem se sobrepor.'),
(N'DISPOSITIVO_LEITOR_DIGITAL', N'Dispositivo de leitura digital', N'Leitor dedicado (Kindle, Kobo, Lev)', 9, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.72', 100, N'Resultado publicado', N'Pergunta de múltipla escolha; dispositivos podem se sobrepor.'),
(N'DISPOSITIVO_TABLET', N'Dispositivo de leitura digital', N'Tablet ou iPad', 8, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.72', 100, N'Resultado publicado', N'Pergunta de múltipla escolha; dispositivos podem se sobrepor.'),
(N'ACESSO_EBOOK_GRATUITO', N'Acesso a livro digital', N'Download gratuito da Internet', 83, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.73', 101, N'Resultado publicado', N'Formas de acesso podem se sobrepor.'),
(N'ACESSO_EBOOK_PAGO', N'Acesso a livro digital', N'Download pago', 26, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.73', 101, N'Resultado publicado', N'Formas de acesso podem se sobrepor.'),
(N'ACESSO_EBOOK_NSR', N'Acesso a livro digital', N'Não sabe ou não respondeu', 2, N'%', 2024, N'Pessoas que já leram livro digital', 999, N'P.73', 101, N'Resultado publicado', NULL);

INSERT INTO dbo.IndicadorEstudoExterno
    (EstudoID, Codigo, Dimensao, Categoria, Valor, Unidade, AnoReferencia, Universo,
     BaseRespondentes, Pergunta, PaginaFonte, TipoDado, Observacoes)
SELECT @EstudoID, d.Codigo, d.Dimensao, d.Categoria, d.Valor, d.Unidade, d.AnoReferencia,
       d.Universo, d.BaseRespondentes, d.Pergunta, d.PaginaFonte, d.TipoDado, d.Observacoes
FROM @Dados AS d
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.IndicadorEstudoExterno AS i
    WHERE i.EstudoID = @EstudoID AND i.Codigo = d.Codigo
);
GO

-- Conferência dos dados externos carregados; os valores são nacionais.
SELECT e.Nome, e.Geografia, i.Dimensao, i.Categoria, i.Valor, i.Unidade,
       i.Universo, i.BaseRespondentes, i.PaginaFonte, i.Observacoes
FROM dbo.IndicadorEstudoExterno AS i
INNER JOIN dbo.EstudoExterno AS e ON e.EstudoID = i.EstudoID
WHERE e.Codigo = N'IPL_RETRATOS_2024'
ORDER BY i.Dimensao, i.Codigo;
GO
