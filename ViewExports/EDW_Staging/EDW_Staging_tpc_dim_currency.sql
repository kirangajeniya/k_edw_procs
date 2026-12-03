

CREATE VIEW tpc.dim_currency
AS
SELECT original.currency_key currency_key 
      ,original.currency_code currency_code
      ,original.material_currency_key
  FROM tpc.currency original
WHERE NOT original.currency_code = 'OTH'
