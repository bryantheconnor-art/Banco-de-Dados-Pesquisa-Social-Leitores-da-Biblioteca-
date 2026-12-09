# Diagnóstico da planilha Retratos da Leitura 2024

## Decisão de integração

O complemento SQL registra somente os resultados publicados pelo Instituto Pró-Livro como dados nacionais de referência. Eles ficam em tabelas próprias (`EstudoExterno` e `IndicadorEstudoExterno`) e não são tratados como resultados da Biblioteca Arthur Riedel, de São Roque, de Sorocaba ou da RMS.

A pesquisa de 2024 entrevistou 5.504 pessoas em 208 municípios, com população-alvo residente no Brasil de 5 anos ou mais. A divulgação apresenta resultados nacionais e recortes por região/UF, sem estimativas específicas para Sorocaba, RMS ou São Roque. A margem de erro de 1 ponto percentual é do total da amostra; não pode ser aplicada como margem municipal. [Apresentação oficial, especificações técnicas](https://www.prolivro.org.br/wp-content/uploads/2024/11/Apresentac%CC%A7a%CC%83o_Retratos_da_Leitura_2024_13-11_SITE.pdf)

## Problemas encontrados na planilha

1. **Duplicação no total regional:** a planilha soma Sorocaba (762.172) à RMS (2.100.000) para chegar a 2.862.172. Como Sorocaba faz parte da RMS, essa soma conta o município duas vezes caso os 2,1 milhões sejam o total metropolitano.
2. **Projeções apresentadas como se fossem contagens locais:** percentuais nacionais (por exemplo, 47% de leitores e 25% de leitura de literatura por vontade própria) são multiplicados por populações municipais/metropolitanas. São cenários hipotéticos, não resultados da pesquisa nesses locais. Além disso, a população-alvo da pesquisa é 5+, enquanto as bases populacionais usadas na planilha parecem incluir todas as idades.
3. **Denominadores diferentes entre abas:** a projeção dos gêneros na RMS usa a população projetada de leitores; a seção de gêneros de São Roque multiplica os percentuais pela população total. As duas séries não são comparáveis. Os percentuais de gênero se referem aos leitores que informaram gêneros lidos no último ano, e a pergunta aceita múltiplas respostas.
4. **Subgêneros comerciais sem base compatível:** a aba Nielsen transforma participação de mercado em quantidade estimada de leitores. Participação de vendas no varejo não é prevalência de leitura; mesmo que a soma das 12 parcelas (48%) e o total aritmético (473.760) estejam consistentes entre si, não é válido interpretá-los como número de leitores sem uma base populacional e uma metodologia que sustentem essa conversão.
5. **Fontes locais não rastreáveis o suficiente:** os valores atribuídos a Athon/ACSO, Secult Sorocaba, IBGE e QEdu não incluem, na planilha, referência completa, data, definição do indicador, método ou denominador para todos os itens. Não foram carregados como fatos locais no banco.
6. **Categorias do IPL não são exclusivas:** na edição 2024, cada leitor indicou em média 2,4 gêneros. Portanto, percentuais de gêneros não devem somar 100% nem ser usados para repartir uma população em grupos mutuamente exclusivos.
7. **Perguntas digitais têm bases diferentes:** último livro em papel/digital (base de leitores), preferência de formato (base de pessoas que já leram digital e leram nos últimos três meses), dispositivos (quem já leu livro digital) e conhecimento sobre e-books não usam o mesmo universo. O SQL guarda a base e a pergunta junto de cada métrica.
8. **Populações de referência precisam de correção:** a aba chama 762.172 de população de Sorocaba em 2024, mas o IBGE publica 757.459 para Sorocaba em 1º de julho de 2024. Para a RMS, o Relatório de Qualidade Ambiental do Estado de São Paulo informa 2.214.374 habitantes em 2024 (27 municípios), em vez de 2,1 milhões. Use sempre ano, data de referência e recorte compatíveis; esses totais ainda incluem todas as idades e não são, por si só, a base 5+ da pesquisa IPL. [Estimativas municipais IBGE 2024](https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2024/estimativa_dou_2024.pdf), [Relatório estadual, tabela 24](https://datageo.ambiente.sp.gov.br/datageofiles/Relatorios/RQA/RQA_2025.pdf).

## Conteúdo carregado

- Perfil nacional: leitores (47%) e não leitores (53%) segundo a definição de leitura nos três meses anteriores; estimativa nacional publicada de 93,4 milhões de leitores.
- Média nacional de livros lidos nos últimos 12 meses: 3,96 no total, 2,07 inteiros e 1,89 em partes.
- Gêneros lidos no último ano, com as categorias publicadas e a indicação de resposta múltipla.
- Formato do último livro, preferência por formato, familiaridade com e-books, dispositivos usados e formas de acesso digital, cada item com seu universo/base de respondentes.

## O que falta para estimativas municipais confiáveis

Para produzir estimativas de Sorocaba, RMS ou São Roque, seria preciso obter uma pesquisa local representativa (com método, amostra, período, população-alvo e ponderação conhecidos) ou localizar uma fonte oficial que publique esses recortes. Até lá, os valores projetados da planilha devem permanecer fora das tabelas de observações locais. Se forem mantidos para exercício didático, precisam ser rotulados explicitamente como **simulações com taxas nacionais**, sem apresentá-los como contagens reais.
