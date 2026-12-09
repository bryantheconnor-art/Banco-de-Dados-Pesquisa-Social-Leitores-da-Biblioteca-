/* =====================================================================
   Projeto acadêmico - Leitura em São Roque
   Biblioteca Pública Municipal Arthur Riedel | Fatec São Roque
   SQL Server (2012 ou superior).

   VERSÃO 3.2 ADAPTADA
   Base: versão atual2, reconciliada com o MER, a planilha de relacionamentos,
   o questionário e as respostas documentadas da pesquisa.

   ATENÇÃO: script de reconstrução. Ao executar, remove e recria os objetos
   deste projeto no banco BibliotecaPesquisaFatec e recarrega os dados abaixo.
   Faça backup antes de executar se esse banco já tiver dados que deseja manter.

   CRITÉRIOS DE MODELAGEM
   - Guarda somente os dados agregados e qualitativos documentados; não cria
     registros de leitores ou empréstimos individuais.
   - Valores ausentes permanecem NULL e são acompanhados de status/pendência.
   - O ranking preserva as 14 posições, as contagens fornecidas e os asteriscos.
   - Categorias são classificação provisória do grupo, não classificação oficial.
   - Não interpreta usuários cadastrados como usuários ativos ou leitores únicos.
   - Não calcula taxas de acervo: não foi esclarecido se 34.363 representa
     títulos ou exemplares, nem as datas de referência dos totais.
   ===================================================================== */

IF DB_ID(N'BibliotecaPesquisaFatec') IS NULL
    CREATE DATABASE BibliotecaPesquisaFatec;
GO

USE BibliotecaPesquisaFatec;
GO

SET NOCOUNT ON;
GO

/* ---------------------------------------------------------------------
   1. LIMPEZA (views primeiro, depois tabelas filhas e por fim as pais)
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.vw_ConferenciaCalculos', N'V') IS NOT NULL DROP VIEW dbo.vw_ConferenciaCalculos;
IF OBJECT_ID(N'dbo.vw_ConferenciaIntegridade', N'V') IS NOT NULL DROP VIEW dbo.vw_ConferenciaIntegridade;
IF OBJECT_ID(N'dbo.vw_LacunasDeDados', N'V') IS NOT NULL DROP VIEW dbo.vw_LacunasDeDados;
IF OBJECT_ID(N'dbo.vw_IndicadoresDerivados', N'V') IS NOT NULL DROP VIEW dbo.vw_IndicadoresDerivados;
IF OBJECT_ID(N'dbo.vw_RankingPorCategoria', N'V') IS NOT NULL DROP VIEW dbo.vw_RankingPorCategoria;
IF OBJECT_ID(N'dbo.vw_RankingPorSerie', N'V') IS NOT NULL DROP VIEW dbo.vw_RankingPorSerie;
IF OBJECT_ID(N'dbo.vw_ResumoRanking', N'V') IS NOT NULL DROP VIEW dbo.vw_ResumoRanking;
IF OBJECT_ID(N'dbo.vw_RankingDetalhado', N'V') IS NOT NULL DROP VIEW dbo.vw_RankingDetalhado;

IF OBJECT_ID(N'dbo.PendenciaConfirmacao', N'U') IS NOT NULL DROP TABLE dbo.PendenciaConfirmacao;
IF OBJECT_ID(N'dbo.CampoSistema', N'U') IS NOT NULL DROP TABLE dbo.CampoSistema;
IF OBJECT_ID(N'dbo.AtividadeBiblioteca', N'U') IS NOT NULL DROP TABLE dbo.AtividadeBiblioteca;
IF OBJECT_ID(N'dbo.RegraEmprestimo', N'U') IS NOT NULL DROP TABLE dbo.RegraEmprestimo;
IF OBJECT_ID(N'dbo.PerfilLeitorQualitativo', N'U') IS NOT NULL DROP TABLE dbo.PerfilLeitorQualitativo;
IF OBJECT_ID(N'dbo.Indicador', N'U') IS NOT NULL DROP TABLE dbo.Indicador;
IF OBJECT_ID(N'dbo.RankingItem', N'U') IS NOT NULL DROP TABLE dbo.RankingItem;
IF OBJECT_ID(N'dbo.RankingEmprestimo', N'U') IS NOT NULL DROP TABLE dbo.RankingEmprestimo;
IF OBJECT_ID(N'dbo.Livro', N'U') IS NOT NULL DROP TABLE dbo.Livro;
IF OBJECT_ID(N'dbo.CategoriaLeitura', N'U') IS NOT NULL DROP TABLE dbo.CategoriaLeitura;
IF OBJECT_ID(N'dbo.Serie', N'U') IS NOT NULL DROP TABLE dbo.Serie;
IF OBJECT_ID(N'dbo.Autor', N'U') IS NOT NULL DROP TABLE dbo.Autor;
IF OBJECT_ID(N'dbo.FonteDados', N'U') IS NOT NULL DROP TABLE dbo.FonteDados;
IF OBJECT_ID(N'dbo.Biblioteca', N'U') IS NOT NULL DROP TABLE dbo.Biblioteca;
GO

/* ---------------------------------------------------------------------
   2. TABELAS
   --------------------------------------------------------------------- */

-- 2.1 Biblioteca (os totais ficam na tabela Indicador, sem duplicação)
CREATE TABLE dbo.Biblioteca (
    BibliotecaID       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Biblioteca PRIMARY KEY,
    Nome               NVARCHAR(200) NOT NULL,
    Cidade             NVARCHAR(100) NOT NULL,
    UF                 CHAR(2)       NOT NULL CONSTRAINT DF_Biblioteca_UF DEFAULT ('SP'),
    SistemaCatalogacao NVARCHAR(100) NULL,
    Observacoes        NVARCHAR(500) NULL,
    CONSTRAINT UQ_Biblioteca_NomeCidade UNIQUE (Nome, Cidade)
);
GO

-- 2.2 Fonte de cada informação (rastreabilidade para o relatório e o TCC)
CREATE TABLE dbo.FonteDados (
    FonteID            INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FonteDados PRIMARY KEY,
    BibliotecaID       INT NULL CONSTRAINT FK_FonteDados_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    TipoFonte          NVARCHAR(40)  NOT NULL,
    Descricao          NVARCHAR(300) NOT NULL,
    ResponsavelNome    NVARCHAR(150) NULL,
    ResponsavelCargo   NVARCHAR(100) NULL,
    DataResposta       DATE NULL,
    Url                NVARCHAR(300) NULL,
    AutorizacaoCitacao NVARCHAR(300) NULL,
    CONSTRAINT CK_FonteDados_Tipo CHECK (TipoFonte IN (N'Resposta da biblioteca', N'Cálculo do grupo', N'Fonte pública externa'))
);
GO

-- 2.3 Autor (pessoa ou entidade)
CREATE TABLE dbo.Autor (
    AutorID   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Autor PRIMARY KEY,
    Nome      NVARCHAR(200) NOT NULL CONSTRAINT UQ_Autor_Nome UNIQUE,
    TipoAutor NVARCHAR(20)  NOT NULL,
    CONSTRAINT CK_Autor_Tipo CHECK (TipoAutor IN (N'Pessoa', N'Entidade'))
);
GO

-- 2.4 Série (ex.: Diário de um Banana)
CREATE TABLE dbo.Serie (
    SerieID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Serie PRIMARY KEY,
    Nome    NVARCHAR(200) NOT NULL CONSTRAINT UQ_Serie_Nome UNIQUE
);
GO

-- 2.5 Categoria de leitura (provisória, definida pelo grupo)
CREATE TABLE dbo.CategoriaLeitura (
    CategoriaID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CategoriaLeitura PRIMARY KEY,
    Nome        NVARCHAR(100) NOT NULL CONSTRAINT UQ_CategoriaLeitura_Nome UNIQUE,
    Origem      NVARCHAR(40)  NOT NULL CONSTRAINT DF_CategoriaLeitura_Origem DEFAULT (N'Grupo - provisória'),
    Descricao   NVARCHAR(300) NULL,
    CONSTRAINT CK_CategoriaLeitura_Origem CHECK (Origem IN (N'Biblioteca', N'Grupo - provisória'))
);
GO

-- 2.6 Livro (título do catálogo; não é exemplar)
CREATE TABLE dbo.Livro (
    LivroID       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Livro PRIMARY KEY,
    Titulo        NVARCHAR(300) NOT NULL,
    AutorID       INT NOT NULL CONSTRAINT FK_Livro_Autor REFERENCES dbo.Autor (AutorID),
    SerieID       INT NULL CONSTRAINT FK_Livro_Serie REFERENCES dbo.Serie (SerieID),
    NumeroNaSerie TINYINT NULL,
    CategoriaID   INT NULL CONSTRAINT FK_Livro_Categoria REFERENCES dbo.CategoriaLeitura (CategoriaID),
    Editora       NVARCHAR(200) NULL,
    AnoPublicacao SMALLINT NULL,
    Observacoes   NVARCHAR(500) NULL,
    CONSTRAINT UQ_Livro_TituloAutor UNIQUE (Titulo, AutorID),
    CONSTRAINT CK_Livro_Ano CHECK (AnoPublicacao IS NULL OR AnoPublicacao BETWEEN 1400 AND 2100),
    CONSTRAINT CK_Livro_NumeroSerie CHECK (NumeroNaSerie IS NULL OR (SerieID IS NOT NULL AND NumeroNaSerie > 0))
);
GO

-- 2.7 Ranking de empréstimos (cabeçalho: período, fonte e tipo de contagem)
CREATE TABLE dbo.RankingEmprestimo (
    RankingID          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RankingEmprestimo PRIMARY KEY,
    BibliotecaID       INT NOT NULL CONSTRAINT FK_Ranking_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    FonteID            INT NOT NULL CONSTRAINT FK_Ranking_Fonte REFERENCES dbo.FonteDados (FonteID),
    PeriodoInicio      DATE NOT NULL,
    MesFinalInformado  DATE NOT NULL,   -- sempre o primeiro dia do mês final informado
    DataExtracao       DATE NULL,       -- não informada pela biblioteca
    PeriodoCompleto    BIT NOT NULL CONSTRAINT DF_Ranking_PeriodoCompleto DEFAULT (0),
    TipoContagem       NVARCHAR(200) NOT NULL,
    ContagemConfirmada BIT NOT NULL CONSTRAINT DF_Ranking_ContagemConfirmada DEFAULT (0),
    Observacoes        NVARCHAR(500) NULL,
    CONSTRAINT CK_Ranking_MesFinal CHECK (DAY(MesFinalInformado) = 1 AND MesFinalInformado >= PeriodoInicio),
    CONSTRAINT UQ_Ranking_Periodo UNIQUE (BibliotecaID, FonteID, PeriodoInicio, MesFinalInformado)
);
GO

-- 2.8 Itens do ranking (uma linha por posição informada)
CREATE TABLE dbo.RankingItem (
    RankingItemID        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RankingItem PRIMARY KEY,
    RankingID            INT NOT NULL CONSTRAINT FK_RankingItem_Ranking REFERENCES dbo.RankingEmprestimo (RankingID),
    LivroID              INT NOT NULL CONSTRAINT FK_RankingItem_Livro REFERENCES dbo.Livro (LivroID),
    PosicaoInformada     INT NOT NULL,
    QuantidadeEmprestimos INT NOT NULL,
    MarcadoAsterisco     BIT NOT NULL CONSTRAINT DF_RankingItem_Asterisco DEFAULT (0),
    CONSTRAINT CK_RankingItem_Posicao CHECK (PosicaoInformada > 0),
    CONSTRAINT CK_RankingItem_Quantidade CHECK (QuantidadeEmprestimos >= 0),
    CONSTRAINT UQ_RankingItem_Posicao UNIQUE (RankingID, PosicaoInformada),
    CONSTRAINT UQ_RankingItem_Livro UNIQUE (RankingID, LivroID)
);
GO

-- 2.9 Indicadores informados (valores calculados ficam nas views)
CREATE TABLE dbo.Indicador (
    IndicadorID      INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Indicador PRIMARY KEY,
    BibliotecaID     INT NOT NULL CONSTRAINT FK_Indicador_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    FonteID          INT NOT NULL CONSTRAINT FK_Indicador_Fonte REFERENCES dbo.FonteDados (FonteID),
    Codigo           NVARCHAR(40)  NOT NULL,
    NomeIndicador    NVARCHAR(150) NOT NULL,
    Escopo           NVARCHAR(20)  NOT NULL,
    ValorNumerico    DECIMAL(14,2) NULL,
    Unidade          NVARCHAR(50)  NOT NULL,
    DataReferencia   DATE NULL,
    StatusInformacao NVARCHAR(30)  NOT NULL,
    Observacoes      NVARCHAR(500) NULL,
    CONSTRAINT UQ_Indicador_Codigo UNIQUE (BibliotecaID, Codigo),
    CONSTRAINT CK_Indicador_Escopo CHECK (Escopo IN (N'Biblioteca', N'Município')),
    CONSTRAINT CK_Indicador_Status CHECK (StatusInformacao IN (N'Informado', N'Não informado', N'Não disponível')),
    CONSTRAINT CK_Indicador_Valor CHECK (
        (StatusInformacao = N'Informado' AND ValorNumerico IS NOT NULL AND ValorNumerico >= 0)
        OR (StatusInformacao <> N'Informado' AND ValorNumerico IS NULL))
);
GO

-- 2.10 Perfil dos leitores (somente descrições qualitativas, sem contagens)
CREATE TABLE dbo.PerfilLeitorQualitativo (
    PerfilID       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PerfilLeitor PRIMARY KEY,
    BibliotecaID   INT NOT NULL CONSTRAINT FK_Perfil_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    FonteID        INT NOT NULL CONSTRAINT FK_Perfil_Fonte REFERENCES dbo.FonteDados (FonteID),
    Dimensao       NVARCHAR(40)  NOT NULL,
    Descricao      NVARCHAR(400) NOT NULL,
    TipoInformacao NVARCHAR(40)  NOT NULL,
    IdadeMin       TINYINT NULL,
    IdadeMax       TINYINT NULL,
    CONSTRAINT CK_Perfil_Dimensao CHECK (Dimensao IN (N'Faixa etária', N'Condição de estudante', N'Origem geográfica', N'Escolaridade', N'Bairro')),
    CONSTRAINT CK_Perfil_Tipo CHECK (TipoInformacao IN (N'Percepção da biblioteca', N'Não disponível')),
    CONSTRAINT CK_Perfil_Idade CHECK (IdadeMax IS NULL OR IdadeMin IS NULL OR IdadeMax >= IdadeMin)
);
GO

-- 2.11 Regras de empréstimo
CREATE TABLE dbo.RegraEmprestimo (
    RegraID              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RegraEmprestimo PRIMARY KEY,
    BibliotecaID         INT NOT NULL CONSTRAINT FK_Regra_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    FonteID              INT NOT NULL CONSTRAINT FK_Regra_Fonte REFERENCES dbo.FonteDados (FonteID),
    PrazoPadraoDias      INT NOT NULL,
    PermiteRenovacao     BIT NOT NULL,
    CondicaoRenovacao    NVARCHAR(300) NULL,
    AplicaMultaMonetaria BIT NOT NULL,
    RegraAtraso          NVARCHAR(500) NULL,
    CONSTRAINT CK_Regra_Prazo CHECK (PrazoPadraoDias > 0)
);
GO

-- 2.12 Atividades e projetos da biblioteca
CREATE TABLE dbo.AtividadeBiblioteca (
    AtividadeID         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Atividade PRIMARY KEY,
    BibliotecaID        INT NOT NULL CONSTRAINT FK_Atividade_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    FonteID             INT NOT NULL CONSTRAINT FK_Atividade_Fonte REFERENCES dbo.FonteDados (FonteID),
    TipoAtividade       NVARCHAR(40)  NOT NULL,
    NomeAtividade       NVARCHAR(200) NOT NULL,
    QuantidadeInformada INT NULL,
    Frequencia          NVARCHAR(100) NULL,
    Descricao           NVARCHAR(500) NULL,
    CONSTRAINT CK_Atividade_Tipo CHECK (TipoAtividade IN (N'Clube de leitura', N'Clube de xadrez', N'Visita escolar', N'Incentivo à leitura')),
    CONSTRAINT CK_Atividade_Quantidade CHECK (QuantidadeInformada IS NULL OR QuantidadeInformada >= 0)
);
GO

-- 2.13 Campos que o sistema Sophia registra (base para modelar o banco)
CREATE TABLE dbo.CampoSistema (
    CampoID          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CampoSistema PRIMARY KEY,
    BibliotecaID     INT NOT NULL CONSTRAINT FK_Campo_Biblioteca REFERENCES dbo.Biblioteca (BibliotecaID),
    FonteID          INT NOT NULL CONSTRAINT FK_Campo_Fonte REFERENCES dbo.FonteDados (FonteID),
    Entidade         NVARCHAR(20)  NOT NULL,
    Campo            NVARCHAR(100) NOT NULL,
    SituacaoResposta NVARCHAR(40)  NOT NULL,
    CONSTRAINT CK_Campo_Entidade CHECK (Entidade IN (N'Livro', N'Usuário')),
    CONSTRAINT CK_Campo_Situacao CHECK (SituacaoResposta IN (N'Informado pela biblioteca', N'Não confirmado', N'Não disponível')),
    CONSTRAINT UQ_Campo UNIQUE (BibliotecaID, Entidade, Campo)
);
GO

-- 2.14 Pendências de confirmação e hipóteses adotadas
CREATE TABLE dbo.PendenciaConfirmacao (
    PendenciaID       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Pendencia PRIMARY KEY,
    FonteID           INT NOT NULL CONSTRAINT FK_Pendencia_Fonte REFERENCES dbo.FonteDados (FonteID),
    Pergunta          NVARCHAR(400) NOT NULL,
    HipoteseAdotada   NVARCHAR(400) NULL,
    Status            NVARCHAR(40)  NOT NULL CONSTRAINT DF_Pendencia_Status DEFAULT (N'Aberta'),
    RespostaBiblioteca NVARCHAR(500) NULL,
    DataResolucao     DATE NULL,
    CONSTRAINT CK_Pendencia_Status CHECK (Status IN (N'Aberta', N'Hipótese adotada pelo grupo', N'Confirmada pela biblioteca'))
);
GO

-- Índices nas chaves estrangeiras mais consultadas
CREATE INDEX IX_Livro_AutorID ON dbo.Livro (AutorID);
CREATE INDEX IX_Livro_SerieID ON dbo.Livro (SerieID);
CREATE INDEX IX_Livro_CategoriaID ON dbo.Livro (CategoriaID);
CREATE INDEX IX_RankingItem_LivroID ON dbo.RankingItem (LivroID);
CREATE INDEX IX_Indicador_FonteID ON dbo.Indicador (FonteID);
GO

/* ---------------------------------------------------------------------
   3. CARGA DOS DADOS (um único lote, dentro de transação)
   A lista do ranking é a única fonte: autores, séries, categorias, livros
   e itens são derivados dela, evitando divergência entre tabelas.
   --------------------------------------------------------------------- */
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @BibliotecaID INT, @FonteBiblioteca INT, @FonteIBGE INT, @RankingID INT;

    INSERT INTO dbo.Biblioteca (Nome, Cidade, UF, SistemaCatalogacao, Observacoes)
    VALUES (N'Biblioteca Pública Municipal Arthur Riedel', N'São Roque', 'SP', N'Sophia',
            N'Totais e ranking informados pela biblioteca; datas de referência dos totais não informadas.');
    SET @BibliotecaID = SCOPE_IDENTITY();

    INSERT INTO dbo.FonteDados (BibliotecaID, TipoFonte, Descricao, ResponsavelNome, ResponsavelCargo, DataResposta, Url, AutorizacaoCitacao)
    VALUES (@BibliotecaID, N'Resposta da biblioteca',
            N'Respostas da biblioteca ao questionário "Pesquisa social Fatec" (relatório de empréstimos do sistema Sophia e respostas em texto).',
            N'José Carlos Baroni Garcia', N'Chefe da biblioteca', NULL, NULL,
            N'Resposta "Sim" à pergunta sobre citar a biblioteca, nome e cargo nos créditos; alcance nominal e necessidade de declaração formal a confirmar.');
    SET @FonteBiblioteca = SCOPE_IDENTITY();

    INSERT INTO dbo.FonteDados (BibliotecaID, TipoFonte, Descricao, Url)
    VALUES (NULL, N'Fonte pública externa',
            N'IBGE, Censo Demográfico 2022: população residente de São Roque (SP).',
            N'https://www.ibge.gov.br/cidades-e-estados/sp/sao-roque.html');
    SET @FonteIBGE = SCOPE_IDENTITY();

    -- Ranking informado pela biblioteca (posição, título, autor, série, categoria provisória, empréstimos, asterisco)
    DECLARE @Rank TABLE (
        Posicao      INT NOT NULL,
        Titulo       NVARCHAR(300) NOT NULL,
        Autor        NVARCHAR(200) NOT NULL,
        TipoAutor    NVARCHAR(20)  NOT NULL,
        Serie        NVARCHAR(200) NULL,
        NumeroSerie  TINYINT NULL,
        Categoria    NVARCHAR(100) NOT NULL,
        Qtd          INT NOT NULL,
        Asterisco    BIT NOT NULL
    );

    INSERT INTO @Rank (Posicao, Titulo, Autor, TipoAutor, Serie, NumeroSerie, Categoria, Qtd, Asterisco)
    VALUES
    (1,  N'Diário de um Banana 1', N'Jeff Kinney', N'Pessoa', N'Diário de um Banana', 1, N'Humor infantojuvenil', 59, 0),
    (2,  N'Diário de um Banana 2', N'Jeff Kinney', N'Pessoa', N'Diário de um Banana', 2, N'Humor infantojuvenil', 57, 0),
    (3,  N'Diário de um Banana 3', N'Jeff Kinney', N'Pessoa', N'Diário de um Banana', 3, N'Humor infantojuvenil', 53, 0),
    (4,  N'Diário de um Banana 4', N'Jeff Kinney', N'Pessoa', N'Diário de um Banana', 4, N'Humor infantojuvenil', 48, 0),
    (5,  N'Manifestações Artísticas e Celebrações Populares no Estado de São Paulo', N'CENPEC', N'Entidade', NULL, NULL, N'Cultura e referência', 29, 0),
    (6,  N'Diário de um Banana', N'Jeff Kinney', N'Pessoa', N'Diário de um Banana', NULL, N'Humor infantojuvenil', 25, 0),
    (7,  N'Harry Potter e o Cálice de Fogo', N'J. K. Rowling', N'Pessoa', NULL, NULL, N'Fantasia e aventura', 25, 0),
    (8,  N'O Senhor dos Anéis', N'J. R. R. Tolkien', N'Pessoa', NULL, NULL, N'Fantasia e aventura', 25, 0),
    (9,  N'Verity', N'Colleen Hoover', N'Pessoa', NULL, NULL, N'Ficção contemporânea', 25, 0),
    (10, N'O Ladrão de Raios', N'Rick Riordan', N'Pessoa', NULL, NULL, N'Fantasia e aventura', 24, 0),
    (11, N'Noites Brancas', N'Fiódor Dostoiévski', N'Pessoa', NULL, NULL, N'Clássicos da literatura', 23, 1),
    (12, N'A Hora da Estrela', N'Clarice Lispector', N'Pessoa', NULL, NULL, N'Clássicos da literatura', 22, 1),
    (13, N'A Biblioteca da Meia-Noite', N'Matt Haig', N'Pessoa', NULL, NULL, N'Ficção contemporânea', 21, 1),
    (14, N'A Revolução dos Bichos', N'George Orwell', N'Pessoa', NULL, NULL, N'Clássicos da literatura', 20, 1);

    IF
        (SELECT COUNT(*) FROM @Rank) <> 14
        OR (SELECT COUNT(DISTINCT Posicao) FROM @Rank) <> 14
        OR EXISTS (
            SELECT 1
            FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14)) AS esperadas(Posicao)
            WHERE NOT EXISTS (SELECT 1 FROM @Rank AS r WHERE r.Posicao = esperadas.Posicao)
        )
        OR EXISTS (
            SELECT 1
            FROM @Rank
            WHERE Posicao < 1
               OR Titulo IS NULL
               OR LTRIM(RTRIM(Titulo)) = ''
               OR Autor IS NULL
               OR LTRIM(RTRIM(Autor)) = ''
               OR Qtd < 0
        )
    BEGIN
        THROW 50001, N'O ranking carregado está incompleto ou contém dados inválidos.', 1;
    END;

    INSERT INTO dbo.Autor (Nome, TipoAutor)
    SELECT DISTINCT Autor, TipoAutor FROM @Rank;

    INSERT INTO dbo.Serie (Nome)
    SELECT DISTINCT Serie FROM @Rank WHERE Serie IS NOT NULL;

    INSERT INTO dbo.CategoriaLeitura (Nome, Origem, Descricao)
    SELECT DISTINCT Categoria, N'Grupo - provisória', N'Classificação do grupo para análise; não fornecida pela biblioteca.'
    FROM @Rank;

    INSERT INTO dbo.Livro (Titulo, AutorID, SerieID, NumeroNaSerie, CategoriaID, Observacoes)
    SELECT r.Titulo, a.AutorID, s.SerieID, r.NumeroSerie, c.CategoriaID,
           CASE WHEN r.Posicao = 6
                THEN N'Registro sem numeração informado na posição 6; tratado como distinto dos volumes numerados (hipótese do grupo).' END
    FROM @Rank AS r
    INNER JOIN dbo.Autor AS a ON a.Nome = r.Autor
    LEFT JOIN dbo.Serie AS s ON s.Nome = r.Serie
    INNER JOIN dbo.CategoriaLeitura AS c ON c.Nome = r.Categoria;

    INSERT INTO dbo.RankingEmprestimo
        (BibliotecaID, FonteID, PeriodoInicio, MesFinalInformado, DataExtracao, PeriodoCompleto, TipoContagem, ContagemConfirmada, Observacoes)
    VALUES
        (@BibliotecaID, @FonteBiblioteca, '20260101', '20261101', NULL, 0,
         N'Empréstimos concluídos; renovações não contadas como novos empréstimos (hipótese do grupo)', 0,
         N'Período informado: janeiro de 2026 até novembro de 2026. Dia da extração não informado; novembro não tratado como completo.');
    SET @RankingID = SCOPE_IDENTITY();

    INSERT INTO dbo.RankingItem (RankingID, LivroID, PosicaoInformada, QuantidadeEmprestimos, MarcadoAsterisco)
    SELECT @RankingID, l.LivroID, r.Posicao, r.Qtd, r.Asterisco
    FROM @Rank AS r
    INNER JOIN dbo.Autor AS a ON a.Nome = r.Autor
    INNER JOIN dbo.Livro AS l ON l.Titulo = r.Titulo AND l.AutorID = a.AutorID;

    -- Indicadores informados (e lacunas registradas sem inventar valores)
    INSERT INTO dbo.Indicador
        (BibliotecaID, FonteID, Codigo, NomeIndicador, Escopo, ValorNumerico, Unidade, DataReferencia, StatusInformacao, Observacoes)
    VALUES
    (@BibliotecaID, @FonteBiblioteca, N'USUARIOS_CADASTRADOS', N'Usuários cadastrados', N'Biblioteca', 19280, N'usuários', NULL, N'Informado',
        N'Total cadastrado; não equivale a leitores ativos. Data de referência não informada.'),
    (@BibliotecaID, @FonteBiblioteca, N'ACERVO_LIVROS', N'Tamanho do acervo', N'Biblioteca', 34363, N'livros', NULL, N'Informado',
        N'Não foi esclarecido se são títulos ou exemplares. Data de referência não informada.'),
    (@BibliotecaID, @FonteBiblioteca, N'USUARIOS_ATIVOS_12M', N'Usuários ativos nos últimos 12 meses', N'Biblioteca', NULL, N'usuários', NULL, N'Não disponível',
        N'A biblioteca informou que não consegue verificar. Não inferir.'),
    (@BibliotecaID, @FonteBiblioteca, N'TOTAL_EMPRESTIMOS_PERIODO', N'Total geral de empréstimos no período do ranking', N'Biblioteca', NULL, N'empréstimos', NULL, N'Não informado',
        N'Foi enviado apenas o ranking de 14 títulos; o total geral não foi informado.'),
    (@BibliotecaID, @FonteIBGE, N'POPULACAO_CENSO_2022', N'População residente de São Roque (Censo 2022)', N'Município', 79484, N'habitantes', NULL, N'Informado',
        N'IBGE, Censo Demográfico 2022. Usada como denominador de contexto.');

    -- Perfil qualitativo dos leitores (impressões da biblioteca, sem contagens)
    INSERT INTO dbo.PerfilLeitorQualitativo (BibliotecaID, FonteID, Dimensao, Descricao, TipoInformacao, IdadeMin, IdadeMax)
    VALUES
    (@BibliotecaID, @FonteBiblioteca, N'Faixa etária', N'Predominância de crianças de 5 a 10 anos.', N'Percepção da biblioteca', 5, 10),
    (@BibliotecaID, @FonteBiblioteca, N'Faixa etária', N'Predominância de pessoas de 15 a 39 anos.', N'Percepção da biblioteca', 15, 39),
    (@BibliotecaID, @FonteBiblioteca, N'Condição de estudante', N'A biblioteca percebe que a maioria dos usuários é estudante.', N'Percepção da biblioteca', NULL, NULL),
    (@BibliotecaID, @FonteBiblioteca, N'Origem geográfica', N'A maior parte dos leitores é da região de São Roque.', N'Percepção da biblioteca', NULL, NULL),
    (@BibliotecaID, @FonteBiblioteca, N'Escolaridade', N'Não é possível identificar a escolaridade.', N'Não disponível', NULL, NULL),
    (@BibliotecaID, @FonteBiblioteca, N'Bairro', N'Informação por bairro não disponível para consulta.', N'Não disponível', NULL, NULL);

    INSERT INTO dbo.RegraEmprestimo
        (BibliotecaID, FonteID, PrazoPadraoDias, PermiteRenovacao, CondicaoRenovacao, AplicaMultaMonetaria, RegraAtraso)
    VALUES
    (@BibliotecaID, @FonteBiblioteca, 15, 1, N'Renovação permitida se o livro não estiver reservado para outro usuário.', 0,
        N'Sem multa em dinheiro; suspensão de novos empréstimos proporcional aos dias de atraso (exemplo informado: 7 dias de atraso, 7 dias de suspensão).');

    INSERT INTO dbo.AtividadeBiblioteca (BibliotecaID, FonteID, TipoAtividade, NomeAtividade, QuantidadeInformada, Frequencia, Descricao)
    VALUES
    (@BibliotecaID, @FonteBiblioteca, N'Clube de leitura', N'Clubes de leitura', 3, NULL, N'Um dos três clubes é dedicado exclusivamente aos quadrinhos (já incluído no total de 3).'),
    (@BibliotecaID, @FonteBiblioteca, N'Clube de xadrez', N'Clube de xadrez', 1, NULL, N'Aprendizado, interação e participação da comunidade.'),
    (@BibliotecaID, @FonteBiblioteca, N'Visita escolar', N'Visitas de escolas', NULL, N'Frequente', N'Quantidade não informada.'),
    (@BibliotecaID, @FonteBiblioteca, N'Incentivo à leitura', N'Atividades de incentivo à leitura', NULL, NULL, N'Promovidas pela biblioteca; quantidade não informada.');

    INSERT INTO dbo.CampoSistema (BibliotecaID, FonteID, Entidade, Campo, SituacaoResposta)
    VALUES
    (@BibliotecaID, @FonteBiblioteca, N'Livro',   N'Título',                          N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Livro',   N'Autor',                           N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Livro',   N'Assunto',                         N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Livro',   N'Editora',                         N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Livro',   N'Ano de publicação',               N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Livro',   N'Número de exemplares',            N'Não confirmado'),
    (@BibliotecaID, @FonteBiblioteca, N'Usuário', N'Data de nascimento',              N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Usuário', N'Endereço',                        N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Usuário', N'Dados dos pais ou responsáveis',  N'Informado pela biblioteca'),
    (@BibliotecaID, @FonteBiblioteca, N'Usuário', N'Escolaridade',                    N'Não disponível');

    INSERT INTO dbo.PendenciaConfirmacao (FonteID, Pergunta, HipoteseAdotada, Status)
    VALUES
    (@FonteBiblioteca, N'Qual é a data exata de extração do ranking e novembro está completo?',
        N'Mês final informado: novembro de 2026; dia da extração desconhecido; novembro não é tratado como completo.', N'Aberta'),
    (@FonteBiblioteca, N'As quantidades do ranking são empréstimos concluídos ou incluem renovações?',
        N'Empréstimos concluídos; renovações não contadas como novos empréstimos.', N'Hipótese adotada pelo grupo'),
    (@FonteBiblioteca, N'A posição 6 ("Diário de um Banana") é um registro distinto dos volumes numerados?',
        N'Registro distinto; a view vw_RankingPorSerie mostra a análise alternativa agrupando a série.', N'Hipótese adotada pelo grupo'),
    (@FonteBiblioteca, N'O "Sim" da pergunta 8 autoriza citar nominalmente a biblioteca e o responsável, com cargo, e há necessidade de declaração formal?',
        N'Citação autorizada.', N'Hipótese adotada pelo grupo'),
    (@FonteBiblioteca, N'É possível obter totais agregados por assunto/gênero, faixa etária e bairro, sem dados pessoais?',
        NULL, N'Aberta'),
    (@FonteBiblioteca, N'O que significa o asterisco nas posições 11 a 14 do ranking?',
        N'Títulos adicionais além do top 10; significado não informado.', N'Aberta'),
    (@FonteBiblioteca, N'O acervo de 34.363 refere-se a títulos ou exemplares, e qual é a data de referência?',
        NULL, N'Aberta'),
    (@FonteBiblioteca, N'Qual foi o total geral de empréstimos no período do ranking?',
        NULL, N'Aberta'),
    (@FonteBiblioteca, N'Qual é o assunto (classificação do catálogo) de cada título do ranking?',
        N'Categorias provisórias definidas pelo grupo.', N'Aberta');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* ---------------------------------------------------------------------
   4. VIEWS DE ANÁLISE (os cálculos ficam aqui, não gravados em tabelas)
   --------------------------------------------------------------------- */

-- 4.1 Ranking com posição por contagem, empates, percentual e acumulado
CREATE VIEW dbo.vw_RankingDetalhado AS
SELECT
    ri.RankingID,
    ri.PosicaoInformada,
    l.Titulo,
    a.Nome AS AutorOuEntidade,
    s.Nome AS Serie,
    c.Nome AS CategoriaProvisoria,
    ri.QuantidadeEmprestimos,
    RANK() OVER (PARTITION BY ri.RankingID ORDER BY ri.QuantidadeEmprestimos DESC) AS PosicaoPorContagem,
    CASE WHEN COUNT(*) OVER (PARTITION BY ri.RankingID, ri.QuantidadeEmprestimos) > 1
         THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS EmpateNaContagem,
    CASE WHEN ri.PosicaoInformada <= 10 THEN N'Top 10' ELSE N'Título adicional' END AS TipoLista,
    CAST(ri.QuantidadeEmprestimos * 100.0
         / SUM(ri.QuantidadeEmprestimos) OVER (PARTITION BY ri.RankingID) AS DECIMAL(5,2)) AS PctDoTotalListado,
    CAST(SUM(ri.QuantidadeEmprestimos) OVER (PARTITION BY ri.RankingID ORDER BY ri.PosicaoInformada
                                             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 100.0
         / SUM(ri.QuantidadeEmprestimos) OVER (PARTITION BY ri.RankingID) AS DECIMAL(5,2)) AS PctAcumulado,
    ri.MarcadoAsterisco
FROM dbo.RankingItem AS ri
INNER JOIN dbo.Livro AS l ON l.LivroID = ri.LivroID
INNER JOIN dbo.Autor AS a ON a.AutorID = l.AutorID
LEFT JOIN dbo.Serie AS s ON s.SerieID = l.SerieID
LEFT JOIN dbo.CategoriaLeitura AS c ON c.CategoriaID = l.CategoriaID;
GO

-- 4.2 Resumo estatístico do ranking
CREATE VIEW dbo.vw_ResumoRanking AS
WITH mediana AS (
    SELECT DISTINCT
        RankingID,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY QuantidadeEmprestimos) OVER (PARTITION BY RankingID) AS MedianaListado
    FROM dbo.RankingItem
),
mediana_top10 AS (
    SELECT DISTINCT
        RankingID,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY QuantidadeEmprestimos) OVER (PARTITION BY RankingID) AS MedianaTop10
    FROM dbo.RankingItem
    WHERE PosicaoInformada <= 10
)
SELECT
    ri.RankingID,
    COUNT(*) AS TitulosListados,
    SUM(ri.QuantidadeEmprestimos) AS TotalListado,
    SUM(CASE WHEN ri.PosicaoInformada <= 10 THEN ri.QuantidadeEmprestimos ELSE 0 END) AS TotalTop10,
    CAST(AVG(CASE WHEN ri.PosicaoInformada <= 10 THEN ri.QuantidadeEmprestimos * 1.0 END) AS DECIMAL(10,2)) AS MediaTop10,
    CAST(AVG(ri.QuantidadeEmprestimos * 1.0) AS DECIMAL(10,2)) AS MediaListado,
    CAST(m.MedianaListado AS DECIMAL(10,2)) AS MedianaListado,
    CAST(m10.MedianaTop10 AS DECIMAL(10,2)) AS MedianaTop10,
    MAX(ri.QuantidadeEmprestimos) AS Maximo,
    MIN(ri.QuantidadeEmprestimos) AS Minimo,
    MAX(ri.QuantidadeEmprestimos) - MIN(ri.QuantidadeEmprestimos) AS Amplitude,
    CAST(SUM(CASE WHEN ri.PosicaoInformada <= 10 THEN ri.QuantidadeEmprestimos ELSE 0 END) * 100.0
         / SUM(ri.QuantidadeEmprestimos) AS DECIMAL(5,2)) AS PctTop10NoTotalListado
FROM dbo.RankingItem AS ri
INNER JOIN mediana AS m ON m.RankingID = ri.RankingID
INNER JOIN mediana_top10 AS m10 ON m10.RankingID = ri.RankingID
GROUP BY ri.RankingID, m.MedianaListado, m10.MedianaTop10;
GO

-- 4.3 Ranking agrupado por série (título avulso conta como grupo próprio)
CREATE VIEW dbo.vw_RankingPorSerie AS
SELECT
    ri.RankingID,
    COALESCE(s.Nome, l.Titulo) AS GrupoTitulo,
    CASE WHEN s.SerieID IS NULL THEN N'Título avulso' ELSE N'Série' END AS Tipo,
    COUNT(*) AS EntradasNoRanking,
    SUM(ri.QuantidadeEmprestimos) AS TotalEmprestimos,
    CAST(SUM(ri.QuantidadeEmprestimos) * 100.0
         / SUM(SUM(ri.QuantidadeEmprestimos)) OVER (PARTITION BY ri.RankingID) AS DECIMAL(5,2)) AS PctDoTotalListado
FROM dbo.RankingItem AS ri
INNER JOIN dbo.Livro AS l ON l.LivroID = ri.LivroID
LEFT JOIN dbo.Serie AS s ON s.SerieID = l.SerieID
GROUP BY ri.RankingID, s.SerieID, COALESCE(s.Nome, l.Titulo);
GO

-- 4.4 Ranking agrupado por categoria provisória do grupo
CREATE VIEW dbo.vw_RankingPorCategoria AS
SELECT
    ri.RankingID,
    COALESCE(c.Nome, N'Sem categoria') AS CategoriaProvisoria,
    COUNT(*) AS EntradasNoRanking,
    SUM(ri.QuantidadeEmprestimos) AS TotalEmprestimos,
    CAST(SUM(ri.QuantidadeEmprestimos) * 100.0
         / SUM(SUM(ri.QuantidadeEmprestimos)) OVER (PARTITION BY ri.RankingID) AS DECIMAL(5,2)) AS PctDoTotalListado
FROM dbo.RankingItem AS ri
INNER JOIN dbo.Livro AS l ON l.LivroID = ri.LivroID
LEFT JOIN dbo.CategoriaLeitura AS c ON c.CategoriaID = l.CategoriaID
GROUP BY ri.RankingID, c.Nome;
GO

-- 4.5 Indicadores contextuais: cadastro não equivale a leitor ativo.
-- A comparação cadastro/população é apenas uma razão entre totais de fontes
-- e anos diferentes; não deve ser apresentada como percentual de leitores.
CREATE VIEW dbo.vw_IndicadoresDerivados AS
WITH ind AS (
    SELECT
        BibliotecaID,
        MAX(CASE WHEN Codigo = N'USUARIOS_CADASTRADOS' THEN ValorNumerico END) AS UsuariosCadastrados,
        MAX(CASE WHEN Codigo = N'ACERVO_LIVROS' THEN ValorNumerico END) AS AcervoInformado,
        MAX(CASE WHEN Codigo = N'POPULACAO_CENSO_2022' THEN ValorNumerico END) AS PopulacaoCenso2022
    FROM dbo.Indicador
    GROUP BY BibliotecaID
)
SELECT
    rk.RankingID,
    i.BibliotecaID,
    i.UsuariosCadastrados,
    i.AcervoInformado,
    i.PopulacaoCenso2022,
    CAST(i.UsuariosCadastrados * 100.0 / NULLIF(i.PopulacaoCenso2022, 0) AS DECIMAL(6,2)) AS CadastrosSobrePopulacaoPct,
    rs.TotalTop10,
    rs.TotalListado,
    N'Razão contextual; não representa percentual de leitores ativos.' AS NotaInterpretacao
FROM ind AS i
INNER JOIN dbo.RankingEmprestimo AS rk ON rk.BibliotecaID = i.BibliotecaID
INNER JOIN dbo.vw_ResumoRanking AS rs ON rs.RankingID = rk.RankingID;
GO
--Indicando o situação das informações, se foram informadas, não informadas ou não disponíveis, para conferência e análise de lacunas.
-- 4.6 Lacunas: o que ainda não pode ser calculado ou confirmado
CREATE VIEW dbo.vw_LacunasDeDados AS
SELECT N'Indicador' AS Origem, NomeIndicador AS Item, StatusInformacao AS Situacao, Observacoes AS Detalhe
FROM dbo.Indicador
WHERE StatusInformacao <> N'Informado'
UNION ALL
SELECT N'Campo do sistema', Entidade + N': ' + Campo, SituacaoResposta, CAST(NULL AS NVARCHAR(500))
FROM dbo.CampoSistema
WHERE SituacaoResposta <> N'Informado pela biblioteca'
UNION ALL
SELECT N'Perfil dos leitores', Dimensao, TipoInformacao, CAST(Descricao AS NVARCHAR(500))
FROM dbo.PerfilLeitorQualitativo
WHERE TipoInformacao = N'Não disponível'
UNION ALL
SELECT N'Pendência', Pergunta, Status, HipoteseAdotada
FROM dbo.PendenciaConfirmacao
WHERE Status <> N'Confirmada pela biblioteca';
GO

--conferindo os dados de acesso as t abelas adjacentes--
-- 4.7 Conferência: compara os valores calculados com os da análise (OK / DIVERGENTE)
CREATE VIEW dbo.vw_ConferenciaCalculos AS
WITH esperado AS (
    SELECT Indicador, ValorEsperado
    FROM (VALUES
        (N'Soma das 10 primeiras posições', CAST(370.00 AS DECIMAL(14,2))),
        (N'Soma dos 14 títulos listados', CAST(456.00 AS DECIMAL(14,2))),
        (N'Média das 10 primeiras posições', CAST(37.00 AS DECIMAL(14,2))),
        (N'Média dos 14 títulos listados', CAST(32.57 AS DECIMAL(14,2))),
        (N'Quatro primeiros volumes de Diário de um Banana', CAST(217.00 AS DECIMAL(14,2))),
        (N'Série Diário de um Banana (5 entradas)', CAST(242.00 AS DECIMAL(14,2))),
        (N'Usuários cadastrados', CAST(19280.00 AS DECIMAL(14,2))),
        (N'Tamanho do acervo', CAST(34363.00 AS DECIMAL(14,2)))
    ) AS v (Indicador, ValorEsperado)
),
obtido AS (
    SELECT N'Soma das 10 primeiras posições' AS Indicador, CAST(TotalTop10 AS DECIMAL(14,2)) AS ValorObtido FROM dbo.vw_ResumoRanking
    UNION ALL SELECT N'Soma dos 14 títulos listados', CAST(TotalListado AS DECIMAL(14,2)) FROM dbo.vw_ResumoRanking
    UNION ALL SELECT N'Média das 10 primeiras posições', CAST(MediaTop10 AS DECIMAL(14,2)) FROM dbo.vw_ResumoRanking
    UNION ALL SELECT N'Média dos 14 títulos listados', CAST(MediaListado AS DECIMAL(14,2)) FROM dbo.vw_ResumoRanking
    UNION ALL SELECT N'Quatro primeiros volumes de Diário de um Banana', CAST(SUM(ri.QuantidadeEmprestimos) AS DECIMAL(14,2))
        FROM dbo.RankingItem AS ri INNER JOIN dbo.Livro AS l ON l.LivroID = ri.LivroID
        WHERE l.NumeroNaSerie BETWEEN 1 AND 4
    UNION ALL SELECT N'Série Diário de um Banana (5 entradas)', CAST(TotalEmprestimos AS DECIMAL(14,2))
        FROM dbo.vw_RankingPorSerie WHERE GrupoTitulo = N'Diário de um Banana' AND Tipo = N'Série'
    UNION ALL SELECT N'Usuários cadastrados', ValorNumerico FROM dbo.Indicador WHERE Codigo = N'USUARIOS_CADASTRADOS'
    UNION ALL SELECT N'Tamanho do acervo', ValorNumerico FROM dbo.Indicador WHERE Codigo = N'ACERVO_LIVROS'
)
SELECT e.Indicador, e.ValorEsperado, o.ValorObtido,
       CASE WHEN o.ValorObtido = e.ValorEsperado THEN N'OK' ELSE N'DIVERGENTE' END AS Resultado
FROM esperado AS e
LEFT JOIN obtido AS o ON o.Indicador = e.Indicador;
GO

-- 4.8 Integridade estrutural do ranking
CREATE VIEW dbo.vw_ConferenciaIntegridade AS
WITH resumo AS (
    SELECT
        COUNT(*) AS QuantidadePosicoes,
        COUNT(DISTINCT PosicaoInformada) AS QuantidadePosicoesDistintas,
        COUNT(DISTINCT LivroID) AS QuantidadeLivrosDistintos,
        MIN(PosicaoInformada) AS PosicaoInicial,
        MAX(PosicaoInformada) AS PosicaoFinal,
        SUM(CASE WHEN QuantidadeEmprestimos < 0 THEN 1 ELSE 0 END) AS QuantidadesInvalidas
    FROM dbo.RankingItem
)
SELECT
    QuantidadePosicoes,
    QuantidadePosicoesDistintas,
    QuantidadeLivrosDistintos,
    PosicaoInicial,
    PosicaoFinal,
    QuantidadesInvalidas,
    CASE
        WHEN QuantidadePosicoes = 14
         AND QuantidadePosicoesDistintas = 14
         AND QuantidadeLivrosDistintos = 14
         AND PosicaoInicial = 1
         AND PosicaoFinal = 14
         AND QuantidadesInvalidas = 0
        THEN N'OK'
        ELSE N'DIVERGENTE'
    END AS Resultado
FROM resumo;
GO

/* ---------------------------------------------------------------------
   5. CONSULTAS PARA CONFERÊNCIA E APRESENTAÇÃO
   --------------------------------------------------------------------- */

-- 5.1 Ranking completo com empates, percentuais e acumulado
SELECT PosicaoInformada, Titulo, AutorOuEntidade, QuantidadeEmprestimos,
       PosicaoPorContagem, EmpateNaContagem, TipoLista, PctDoTotalListado, PctAcumulado, MarcadoAsterisco
FROM dbo.vw_RankingDetalhado
ORDER BY PosicaoInformada;

-- 5.2 Resumo estatístico
SELECT * FROM dbo.vw_ResumoRanking;

-- 5.3 Série versus títulos avulsos
SELECT * FROM dbo.vw_RankingPorSerie ORDER BY TotalEmprestimos DESC, GrupoTitulo;

-- 5.4 Categorias provisórias do grupo
SELECT * FROM dbo.vw_RankingPorCategoria ORDER BY TotalEmprestimos DESC;

-- 5.5 Título mais emprestado (TOP WITH TIES mostra se houver empate no primeiro lugar)
SELECT TOP (1) WITH TIES Titulo, AutorOuEntidade, QuantidadeEmprestimos
FROM dbo.vw_RankingDetalhado
ORDER BY QuantidadeEmprestimos DESC;

-- 5.6 Título mais emprestado em cada categoria provisória
WITH ordenado AS (
    SELECT CategoriaProvisoria, Titulo, QuantidadeEmprestimos,
           ROW_NUMBER() OVER (PARTITION BY CategoriaProvisoria
                              ORDER BY QuantidadeEmprestimos DESC, PosicaoInformada) AS rn
    FROM dbo.vw_RankingDetalhado
)
SELECT CategoriaProvisoria, Titulo, QuantidadeEmprestimos
FROM ordenado
WHERE rn = 1
ORDER BY QuantidadeEmprestimos DESC;

-- 5.7 Indicadores derivados (razões entre totais)
SELECT * FROM dbo.vw_IndicadoresDerivados;

-- 5.8 Regras de empréstimo e atividades
SELECT PrazoPadraoDias, PermiteRenovacao, CondicaoRenovacao, AplicaMultaMonetaria, RegraAtraso
FROM dbo.RegraEmprestimo;

SELECT TipoAtividade, NomeAtividade, QuantidadeInformada, Frequencia, Descricao
FROM dbo.AtividadeBiblioteca;

-- 5.9 O que ainda falta (lacunas e pendências)
SELECT * FROM dbo.vw_LacunasDeDados ORDER BY Origem, Item;

-- 5.10 Conferência dos cálculos: todos devem aparecer como OK
SELECT * FROM dbo.vw_ConferenciaCalculos;

-- 5.11 Integridade do ranking
SELECT * FROM dbo.vw_ConferenciaIntegridade;
GO
