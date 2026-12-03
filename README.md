# Análise de dados do e-commerce Olist

Projeto final do curso de Analista de Dados da EBAC.

Usei a base pública da Olist (Kaggle), com cerca de 100 mil pedidos feitos entre 2016 e 2018, pra responder uma pergunta: o que mais influencia a nota que o cliente dá ao pedido?

## Resultado principal

A entrega é o que mais pesa. Pedidos que chegaram no prazo têm nota média de 4,29, e os atrasados ficam em 2,27. A taxa de avaliação negativa (nota 1 ou 2) sobe de 9% para 62% quando o pedido atrasa. Preço, frete e forma de pagamento quase não têm relação com a nota.

Outros pontos que encontrei:
- O prazo prometido ao cliente (23 dias) é mais que o dobro do tempo real de entrega (10 dias).
- No Nordeste a entrega leva de 16 a 22 dias, contra 7 em SP. No Ceará são 18 dias, com o dobro de atrasos da média do país.
- Quando vendedor e cliente são do mesmo estado, a entrega leva metade do tempo e o frete fica quase 45% mais barato.
- Só 3,1% dos clientes compraram de novo.

## Dashboard

[Abrir o dashboard no Looker Studio](https://lookerstudio.google.com/reporting/47c186aa-db0b-4189-b4dd-ee21661cf669)

## Dados

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), licença CC BY-NC-SA 4.0. Usei 8 das 9 tabelas (pedidos, itens, pagamentos, avaliações, clientes, produtos, vendedores e tradução das categorias). A de geolocalização ficou de fora.

## O que tem no repositório

- `projeto_final_olist.ipynb`: notebook com o tratamento, as análises e a exportação
- `olist_bigquery.sql`: o mesmo tratamento e algumas análises em SQL, pra rodar no BigQuery
- `01_...png` a `09_...png`: os gráficos gerados no notebook
- `pedidos_dashboard_parte1.csv` a `parte4.csv`: a tabela de pedidos tratada que alimenta o dashboard (dividida em 4 partes por causa do limite de tamanho do upload)

## Ferramentas

Python (pandas, matplotlib, seaborn) no Google Colab, SQL no BigQuery e Looker Studio.

## Como rodar

Baixe a base no Kaggle (link acima), suba o notebook no Google Colab, crie uma pasta `dados_brutos` com os CSVs e rode todas as células. O notebook cria as pastas `dados_tratados` e `graficos` sozinho.

## Etapas

1. **Tratamento:** preenchi categorias e medidas vazias, removi avaliações duplicadas (fiquei com a mais recente), corrigi pedidos cancelados que tinham data de entrega e parcelas iguais a 0, padronizei datas, textos e estados, e criei colunas novas como tempo de entrega, atraso, entregue no prazo, faixa de valor, região e se vendedor e cliente são do mesmo estado.
2. **Análise exploratória:** média e mediana, distribuição, outliers pelo IQR, evolução mensal, dia da semana e horário, correlação de Spearman, atraso x nota, dispersão e comparação por estado, categoria e forma de pagamento.
3. **Visualização:** gráficos no notebook e dashboard interativo no Looker Studio.

Victor
