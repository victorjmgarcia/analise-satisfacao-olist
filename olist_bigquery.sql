-- análise de satisfação - e-commerce olist (BigQuery)
-- subi os csvs num dataset chamado olist com os nomes:
-- orders, order_items, order_payments, order_reviews, customers, products, sellers
-- trocar seu-projeto pelo id do projeto

-- 1. quantidade de linhas por tabela
SELECT 'orders' AS tabela, COUNT(*) AS linhas FROM `seu-projeto.olist.orders`
UNION ALL SELECT 'order_items', COUNT(*) FROM `seu-projeto.olist.order_items`
UNION ALL SELECT 'order_payments', COUNT(*) FROM `seu-projeto.olist.order_payments`
UNION ALL SELECT 'order_reviews', COUNT(*) FROM `seu-projeto.olist.order_reviews`
UNION ALL SELECT 'customers', COUNT(*) FROM `seu-projeto.olist.customers`
UNION ALL SELECT 'products', COUNT(*) FROM `seu-projeto.olist.products`
UNION ALL SELECT 'sellers', COUNT(*) FROM `seu-projeto.olist.sellers`;

-- 2. nulos e inconsistencias nos pedidos
SELECT
  COUNTIF(order_approved_at IS NULL)                                         AS sem_aprovacao,
  COUNTIF(order_delivered_customer_date IS NULL)                             AS sem_data_entrega,
  COUNTIF(order_status = 'delivered' AND order_delivered_customer_date IS NULL) AS entregue_sem_data,
  COUNTIF(order_status != 'delivered' AND order_delivered_customer_date IS NOT NULL) AS data_sem_status_entregue
FROM `seu-projeto.olist.orders`;

-- 3. tabela de pedidos tratada (junta 6 tabelas e cria as colunas novas)
CREATE OR REPLACE TABLE `seu-projeto.olist.pedidos_tratados` AS
WITH
itens AS (
  SELECT
    i.order_id,
    COUNT(*)                       AS qtd_itens,
    SUM(i.price)                   AS valor_produtos,
    SUM(i.freight_value)           AS valor_frete,
    COUNT(DISTINCT i.seller_id)    AS qtd_vendedores,
    -- categoria do item mais caro
    ARRAY_AGG(INITCAP(REPLACE(IFNULL(p.product_category_name, 'sem_categoria'), '_', ' '))
              ORDER BY i.price DESC LIMIT 1)[OFFSET(0)] AS categoria_principal,
    LOGICAL_AND(s.seller_state = c.customer_state) AS todos_mesma_uf
  FROM `seu-projeto.olist.order_items` i
  JOIN `seu-projeto.olist.products`  p USING (product_id)
  JOIN `seu-projeto.olist.sellers`   s USING (seller_id)
  JOIN `seu-projeto.olist.orders`    o USING (order_id)
  JOIN `seu-projeto.olist.customers` c ON c.customer_id = o.customer_id
  GROUP BY i.order_id
),
pagamentos AS (
  SELECT
    order_id,
    SUM(payment_value) AS valor_pago,
    ARRAY_AGG(payment_type ORDER BY payment_value DESC LIMIT 1)[OFFSET(0)] AS tipo_pagamento,
    MAX(GREATEST(payment_installments, 1)) AS parcelas          -- parcelas 0 vira 1
  FROM `seu-projeto.olist.order_payments`
  GROUP BY order_id
),
avaliacoes AS (
  -- se tiver mais de uma avaliacao fica a mais recente
  SELECT order_id, review_score AS nota,
         IF(review_comment_message IS NULL, 'Não', 'Sim') AS tem_comentario
  FROM `seu-projeto.olist.order_reviews`
  QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY review_answer_timestamp DESC) = 1
),
base AS (
  SELECT
    o.order_id,
    c.customer_unique_id                      AS cliente_unico_id,
    INITCAP(TRIM(c.customer_city))            AS cliente_cidade,
    UPPER(TRIM(c.customer_state))             AS cliente_uf,
    CONCAT('BR-', UPPER(TRIM(c.customer_state))) AS cliente_uf_iso,
    CASE
      WHEN c.customer_state IN ('AC','AP','AM','PA','RO','RR','TO') THEN 'Norte'
      WHEN c.customer_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'Nordeste'
      WHEN c.customer_state IN ('DF','GO','MT','MS') THEN 'Centro-Oeste'
      WHEN c.customer_state IN ('ES','MG','RJ','SP') THEN 'Sudeste'
      ELSE 'Sul' END                          AS cliente_regiao,
    CASE o.order_status
      WHEN 'delivered' THEN 'Entregue' WHEN 'shipped' THEN 'Enviado'
      WHEN 'canceled' THEN 'Cancelado' WHEN 'unavailable' THEN 'Indisponível'
      WHEN 'invoiced' THEN 'Faturado' WHEN 'processing' THEN 'Em processamento'
      WHEN 'created' THEN 'Criado' ELSE 'Aprovado' END AS status,
    o.order_purchase_timestamp                AS data_compra,
    DATE_TRUNC(DATE(o.order_purchase_timestamp), MONTH) AS ano_mes,
    -- pedido nao entregue nao pode ter data de entrega
    IF(o.order_status = 'delivered', o.order_delivered_customer_date, NULL) AS data_entrega,
    o.order_estimated_delivery_date           AS data_prevista
  FROM `seu-projeto.olist.orders` o
  JOIN `seu-projeto.olist.customers` c USING (customer_id)
)
SELECT
  b.*,
  EXTRACT(HOUR FROM b.data_compra)                                   AS hora_compra,
  FORMAT_DATE('%u-%a', DATE(b.data_compra))                          AS dia_semana,
  i.qtd_itens, i.qtd_vendedores, IFNULL(i.categoria_principal, 'Não informado') AS categoria_principal,
  ROUND(i.valor_produtos, 2) AS valor_produtos, ROUND(i.valor_frete, 2) AS valor_frete,
  -- colunas novas
  ROUND(i.valor_produtos + i.valor_frete, 2)                          AS valor_total,
  ROUND(SAFE_DIVIDE(i.valor_frete, i.valor_produtos + i.valor_frete) * 100, 2) AS pct_frete,
  CASE
    WHEN i.valor_produtos + i.valor_frete <= 50  THEN 'Até R$50'
    WHEN i.valor_produtos + i.valor_frete <= 100 THEN 'R$50-100'
    WHEN i.valor_produtos + i.valor_frete <= 200 THEN 'R$100-200'
    WHEN i.valor_produtos + i.valor_frete <= 500 THEN 'R$200-500'
    WHEN i.valor_produtos IS NOT NULL            THEN 'Acima de R$500' END AS faixa_valor,
  ROUND(TIMESTAMP_DIFF(b.data_entrega, b.data_compra, SECOND) / 86400, 2)  AS tempo_entrega_dias,
  ROUND(TIMESTAMP_DIFF(b.data_prevista, b.data_compra, SECOND) / 86400, 2) AS prazo_prometido_dias,
  DATE_DIFF(DATE(b.data_entrega), DATE(b.data_prevista), DAY)             AS atraso_dias,
  CASE WHEN b.data_entrega IS NULL THEN NULL
       WHEN DATE(b.data_entrega) <= DATE(b.data_prevista) THEN 'No prazo'
       ELSE 'Atrasado' END                                                AS entregue_no_prazo,
  IF(i.todos_mesma_uf, 'Mesma UF', 'UF diferente')                        AS mesma_uf,
  p.valor_pago, p.tipo_pagamento, p.parcelas,
  a.nota, a.tem_comentario,
  CASE WHEN a.nota <= 2 THEN 'Negativa (1-2)' WHEN a.nota = 3 THEN 'Neutra (3)'
       WHEN a.nota >= 4 THEN 'Positiva (4-5)' END                         AS sentimento
FROM base b
LEFT JOIN itens i      USING (order_id)
LEFT JOIN pagamentos p USING (order_id)
LEFT JOIN avaliacoes a USING (order_id);

-- 4. analises

-- media x mediana
SELECT
  ROUND(AVG(valor_total), 2)                                  AS media_valor,
  APPROX_QUANTILES(valor_total, 100)[OFFSET(50)]              AS mediana_valor,
  ROUND(AVG(tempo_entrega_dias), 2)                           AS media_entrega,
  APPROX_QUANTILES(tempo_entrega_dias, 100)[OFFSET(50)]       AS mediana_entrega
FROM `seu-projeto.olist.pedidos_tratados`;

-- pedidos e receita por mes (jan/2017 a ago/2018)
SELECT ano_mes, COUNT(*) AS pedidos, ROUND(SUM(valor_total), 2) AS receita
FROM `seu-projeto.olist.pedidos_tratados`
WHERE ano_mes BETWEEN '2017-01-01' AND '2018-08-01'
GROUP BY ano_mes ORDER BY ano_mes;

-- atraso x nota
SELECT entregue_no_prazo,
       COUNT(*)                                   AS pedidos,
       ROUND(AVG(nota), 2)                        AS nota_media,
       ROUND(AVG(IF(nota <= 2, 1, 0)) * 100, 1)   AS pct_negativa
FROM `seu-projeto.olist.pedidos_tratados`
WHERE status = 'Entregue' AND entregue_no_prazo IS NOT NULL AND nota IS NOT NULL
GROUP BY entregue_no_prazo;

-- entrega, atraso e nota por estado
SELECT cliente_uf,
       COUNT(*)                                                   AS pedidos,
       APPROX_QUANTILES(tempo_entrega_dias, 100)[OFFSET(50)]      AS tempo_mediano,
       ROUND(AVG(IF(entregue_no_prazo = 'Atrasado', 1, 0)) * 100, 1) AS pct_atraso,
       ROUND(AVG(nota), 2)                                        AS nota_media
FROM `seu-projeto.olist.pedidos_tratados`
WHERE status = 'Entregue' AND tempo_entrega_dias IS NOT NULL
GROUP BY cliente_uf ORDER BY tempo_mediano;

-- outliers de preco (IQR)
WITH q AS (
  SELECT APPROX_QUANTILES(price, 4)[OFFSET(1)] AS q1, APPROX_QUANTILES(price, 4)[OFFSET(3)] AS q3
  FROM `seu-projeto.olist.order_items`
)
SELECT q1, q3, q3 + 1.5 * (q3 - q1) AS limite_superior,
       COUNTIF(price > q3 + 1.5 * (q3 - q1)) AS qtd_outliers,
       ROUND(COUNTIF(price > q3 + 1.5 * (q3 - q1)) / COUNT(*) * 100, 2) AS pct_outliers
FROM `seu-projeto.olist.order_items`, q
GROUP BY q1, q3;

-- correlacao entre entrega e nota
SELECT ROUND(CORR(tempo_entrega_dias, nota), 3) AS corr_entrega_nota,
       ROUND(CORR(valor_total, nota), 3)        AS corr_valor_nota
FROM `seu-projeto.olist.pedidos_tratados`
WHERE status = 'Entregue';

-- clientes que compraram mais de uma vez
SELECT ROUND(AVG(IF(n > 1, 1, 0)) * 100, 2) AS pct_clientes_recorrentes
FROM (SELECT cliente_unico_id, COUNT(*) AS n FROM `seu-projeto.olist.pedidos_tratados` GROUP BY 1);
