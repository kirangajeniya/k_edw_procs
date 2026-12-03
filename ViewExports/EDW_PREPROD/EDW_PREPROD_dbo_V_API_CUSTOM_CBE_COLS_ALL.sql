
CREATE VIEW dbo.V_API_CUSTOM_CBE_COLS_ALL
AS
SELECT v.*,
	dbo.uf_identifier_value_as_at(cust_col.object_id,
				     	  '$NAME',
					  CASE WHEN cust_col.end_date > convert(datetime,'9999-12-30',20)
						   THEN convert(datetime,'9999-12-30',20)
			          	  ELSE cust_col.end_date
					  END ) column_label,
	dbo.uf_identifier_value_as_at(cust_col.object_id,
				     	  '$SYS_LBL',
					  CASE WHEN cust_col.end_date > convert(datetime,'9999-12-30',20)
						   THEN convert(datetime,'9999-12-30',20)
			          	  ELSE cust_col.end_date
					  END ) column_name
  FROM 
      v_api_custom_cbe_all as v 
  	JOIN abos as cust_col_assoc
      ON   cust_col_assoc.p_wo = v.custom_table_id
      AND  cust_col_assoc.ass_typ='$CMP_CUST' 
      JOIN THINGT as cust_col 
      ON   cust_col.object_id = cust_col_assoc.c_wo
      AND  cust_col.thing1='$CUST_COL'

