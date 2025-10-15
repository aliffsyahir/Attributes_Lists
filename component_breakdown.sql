WITH 
a as (SELECT 
            flight_date, 
            carrier_code, 
            transaction_id,
            product_code, 
            product, 
            sum(quantity) quantity, 
            sum(net_sales_base) revenue
        FROM (SELECT
            flight_date, carrier_code, transaction_id, promo_ref_id, product_code, product, product_category, promo_name, discount_type, discount_rate, quantity,
            CASE WHEN promo_ref_id IS NOT NULL THEN discount_rate
            ELSE net_sales_base
            END AS net_sales_base,
            ROW_NUMBER() OVER (PARTITION BY promo_ref_id ORDER BY discount_rate DESC NULLS LAST) AS rn
            FROM WMS.epos_master_sales_report_dedup
            WHERE flight_date between 
            -- beginning of last month
            DATE_TRUNC(DATE_SUB(CURRENT_DATE('Asia/Kuala_Lumpur'), INTERVAL 1 MONTH), MONTH) and DATE_SUB(DATE(CURRENT_DATE('Asia/Kuala_Lumpur')), INTERVAL 3 DAY)
            --AND carrier_code = 'AK' 
            )
            WHERE promo_ref_id is null or rn=1
            GROUP BY 1,2,3,4,5
            ORDER BY 1,2)
,b as (
  SELECT * FROM (
      SELECT 
        flight_date,
        carrier_code, 
        transaction_id, 
        case when promo_ref_id is null 
          then product_code 
          else SPLIT(promo_ref_id, '-')[SAFE_OFFSET(0)] end selling_product_code, 
        product_code,
        product,
        product_category, 
        product_type,
        promo_type
      FROM WMS.epos_master_sales_report_dedup
      WHERE flight_date between 
      --beginning of last month
      DATE_TRUNC(DATE_SUB(CURRENT_DATE('Asia/Kuala_Lumpur'), INTERVAL 1 MONTH), MONTH) and DATE_SUB(DATE(CURRENT_DATE('Asia/Kuala_Lumpur')), INTERVAL 3 DAY)
      --AND carrier_code = 'AK'
        )
  WHERE promo_type <> 'Combo') 
, c as (
  SELECT b.carrier_code, b.selling_product_code, a.product selling_product_name, b.product_code, b.product product_name, b.product_category, b.product_type, a.quantity, a.revenue
  from b join a on a.transaction_id=b.transaction_id and a.product_code=b.selling_product_code
)
select carrier_code, selling_product_code, selling_product_name, product_code, product_name, product_category, product_type, sum(quantity) quantity, sum(revenue) revenue from c 
where 
--transaction_id = 'AK037624042711374212D'
selling_product_code in ('COMBO1003163','COMBO1003166')
group by 1,2,3,4,5,6,7
order by 1,2