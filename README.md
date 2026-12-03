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

## Principais gráficos

**Atraso x nota:** a nota média cai de 4,29 para 2,27 quando o pedido atrasa.

![Atraso x nota](06_atraso_vs_nota.png)

**Tempo de entrega por estado:** Nordeste e Norte esperam bem mais que o Sudeste.

![Tempo de entrega por UF](08_tempo_entrega_por_uf.png)

**Evolução de pedidos e receita:**

![Série temporal de pedidos e receita](03_serie_temporal_pedidos_receita.png)

**Categorias com mais receita:**

![Top categorias por receita](09_top_categorias_receita.png)

## Dados

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), licença CC BY-NC-SA 4.0. Usei 8 das 9 tabelas (pedidos, itens, pagamentos, avaliações, clientes, produtos, vendedores e tradução das categorias). A de geolocalização ficou de fora.

## Modelagem e regras dos indicadores

![Modelagem das tabelas](10_modelagem_tabelas.png)

A tabela de pedidos fica no centro e as outras se ligam a ela pelo `order_id`, `customer_id`, `product_id` e `seller_id`. Itens, pagamentos e avaliações podem ter mais de uma linha por pedido, então agreguei cada uma por `order_id` antes de juntar. Se juntasse direto, um pedido com 3 itens apareceria 3 vezes e o valor ficaria triplicado.

A base final do dashboard tem granularidade de 1 linha por pedido (99.441 pedidos).

Regras que usei nos indicadores:

- Pedido atrasado: data de entrega ao cliente maior que a data prevista, comparando só o dia.
- Tempo de entrega: dias entre a compra e a entrega ao cliente.
- Data de entrega só vale para pedidos com status entregue. Achei pedidos com data de entrega e outro status, e nesses casos deixei a data vazia.
- Avaliação: quando o pedido tem mais de uma, fico com a mais recente.
- Avaliação negativa: nota 1 ou 2. Neutra: 3. Positiva: 4 ou 5.
- Pagamento: um pedido pode ter mais de uma forma (ex: cartão + voucher). Somo os valores e considero como forma principal a de maior valor. Parcelas iguais a 0 viraram 1.
- Análise de nota x atraso: só pedidos entregues e com avaliação.
- Recompra: contei pelo `customer_unique_id`, porque o `customer_id` muda a cada pedido. Contando pelo `customer_id` ninguém pareceria cliente recorrente.

## O que tem no repositório

- `projeto_final_olist.ipynb`: notebook com o tratamento, as análises e a exportação
- `olist_bigquery.sql`: o mesmo tratamento e algumas análises em SQL, pra rodar no BigQuery
- `01_...png` a `09_...png`: os gráficos gerados no notebook
- `10_modelagem_tabelas.png`: diagrama das tabelas e relacionamentos
- `pedidos_dashboard_parte1.csv` a `parte4.csv`: a tabela de pedidos tratada que alimenta o dashboard (dividida em 4 partes por causa do limite de tamanho do upload)

## Ferramentas

Python (pandas, matplotlib, seaborn) no Google Colab, SQL no BigQuery e Looker Studio.

## Como rodar

Baixe a base no Kaggle (link acima), suba o notebook no Google Colab, crie uma pasta `dados_brutos` com os CSVs e rode todas as células. O notebook cria as pastas `dados_tratados` e `graficos` sozinho.

## Etapas

1. **Tratamento:** preenchi categorias e medidas vazias, removi avaliações duplicadas (fiquei com a mais recente), corrigi pedidos cancelados que tinham data de entrega e parcelas iguais a 0, padronizei datas, textos e estados, e criei colunas novas como tempo de entrega, atraso, entregue no prazo, faixa de valor, região e se vendedor e cliente são do mesmo estado.
2. **Análise exploratória:** média e mediana, distribuição, outliers pelo IQR, evolução mensal, dia da semana e horário, correlação de Spearman, atraso x nota, dispersão e comparação por estado, categoria e forma de pagamento.
3. **Visualização:** gráficos no notebook e dashboard interativo no Looker Studio.

## Limitações

- A relação entre atraso e nota é uma associação, não prova de causa. Outros fatores ligados ao atraso (produto, vendedor, região) podem pesar junto.
- Os dados vão de 2016 a 2018. Prazos e padrões de entrega do e-commerce brasileiro mudaram desde então.
- Só uma parte dos clientes deixa avaliação, e quem teve problema tende a avaliar mais. As taxas de avaliação negativa podem estar acima da realidade de todos os pedidos.
- A base é de um único marketplace e não representa todo o e-commerce do país.

## Autor

Victor José de Morais Garcia, analista de dados júnior em Fortaleza-CE.
[LinkedIn](https://www.linkedin.com/in/victorjmgarcia) · [GitHub](https://github.com/victorjmgarcia) · victor.jdmg@gmail.com
