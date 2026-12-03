
CREATE VIEW dbo.V_API_CUSTOM_CBE_COLS
AS
SELECT v.*,
	 dbo.uf_identifier_value(cust_col.OBJECT_ID,'$NAME') column_label,
	 dbo.uf_identifier_value(cust_col.object_id,'$SYS_LBL') column_name
  FROM 
      v_api_custom_cbe as v 
  	JOIN abos as cust_col_assoc
      ON   cust_col_assoc.p_wo = v.custom_table_id
      AND  cust_col_assoc.ass_typ='$CMP_CUST' 
      AND  cust_col_assoc.dt_on_or_after <= getdate()
      AND  cust_col_assoc.dt_before  > getdate()
      JOIN THINGT as cust_col 
      ON   cust_col.object_id = cust_col_assoc.c_wo
      AND  cust_col.thing1='$CUST_COL'
	AND  cust_col.start_date  <= getdate()
	AND  cust_col.end_date > getdate()

