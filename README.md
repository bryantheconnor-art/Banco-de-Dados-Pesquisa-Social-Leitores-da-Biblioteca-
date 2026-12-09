# Banco-de-Dados---Leitores-da-Biblioteca-
Trabalho de Banco de dados, leitores de São Roque, Sorocaba, SP e região 
# Banco de dados da Biblioteca Arthur Riedel

Projeto acadêmico da disciplina Banco de Dados I, da Fatec São Roque. O trabalho modela informações agregadas e qualitativas sobre a Biblioteca Pública Municipal Arthur Riedel e documenta a origem, os limites e as pendências de cada dado.

## Conteúdo principal

- `Banco Fatec biblioteca Versão Adaptada.sql`: script SQL Server 3.2, com criação do banco, tabelas, dados documentados, consultas de conferência e views. **É um script de reconstrução**: remove e recria os objetos do projeto no banco `BibliotecaPesquisaFatec`.
- `Complemento_Retratos_da_Leitura_2024.sql`: complemento aditivo para guardar contexto nacional em tabelas separadas.
- `Entrega revisada - Contando História com Dados - Biblioteca Arthur Riedel.md` e `.docx`: relatório final e versão editável.
- `mer_banco_biblioteca_sao_roque.html` e `Relacionamentos_banco_biblioteca.xlsx`: diagrama e mapa de relacionamentos.
- `Diagnostico_Pesquisa_Leitura_2024.md`: diagnóstico sobre o uso das referências externas.
- `Pesquisa_Leitura_Sorocaba_RMS_2024.xlsx` e apresentação oficial do estudo: materiais de referência; estimativas regionais da planilha não são tratadas como resultados da biblioteca.

## Executar no SQL Server

Abra o script principal no SQL Server Management Studio e execute-o em uma instância SQL Server com permissão para criar banco de dados. Leia o aviso de reconstrução no início do arquivo e faça backup se o banco de destino já tiver dados que deseja preservar. Depois, execute o complemento, se necessário. Consulte as views `vw_ConferenciaCalculos`, `vw_ConferenciaIntegridade`, `vw_ResumoRanking` e `vw_LacunasDeDados` para revisar os resultados.

O projeto contém somente dados agregados e descrições fornecidas para a pesquisa; não inclui cadastros individuais de leitores nem transações individuais de empréstimo. Totais sem data de referência e unidades não confirmadas são documentados como limitações, não como medidas completas de uso.

## Evidências de execução

As capturas de tela das tabelas e consultas devem ser feitas após executar o script em uma instância SQL Server acessível. Esta cópia do projeto não contém capturas, pois não havia uma instância do mecanismo SQL Server disponível para executar e verificar o banco durante a preparação. Não use imagens de tabelas simuladas como evidência de execução.

## Arquivos de apoio

Questionários, materiais da aula e versões preliminares foram mantidos como documentação de origem. A versão preliminar contém um cenário fictício de supermercado e não representa os resultados apresentados no relatório final.
