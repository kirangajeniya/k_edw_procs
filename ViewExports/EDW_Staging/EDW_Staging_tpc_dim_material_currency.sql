

CREATE VIEW tpc.dim_material_currency
AS
SELECT material.currency_key material_currency_key
      ,material.currency_code material_currency_code
  FROM tpc.currency material 
WHERE EXISTS (SELECT original.material_currency_key FROM tpc.currency original WHERE original.material_currency_key = material.currency_key)
