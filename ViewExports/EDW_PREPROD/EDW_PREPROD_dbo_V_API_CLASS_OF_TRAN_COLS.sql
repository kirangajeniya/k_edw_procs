

CREATE VIEW dbo.V_API_CLASS_OF_TRAN_COLS AS
SELECT DISTINCT
	   cot.*,
	   cols.object_name,
   	   cols.object_label,
   	   cols.object_id,
	   cols.ass_typ,
	   cols.object_type
FROM 
	   v_api_class_of_transaction AS cot
	   JOIN v_api_tran_datasets_cols AS cols
	   ON   cols.cot_id=cot.cot_id

