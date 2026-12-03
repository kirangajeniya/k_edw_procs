
/********************************************/
/*       V8. COT                            */
/********************************************/
/*

Description:

Information on classes of transaction.
*/


CREATE VIEW dbo.V_API_CLASS_OF_TRANSACTION_ALL AS
SELECT 
	cot.default_name 	cot_name,
	cot.oid		cot_id,
	dbo.uf_descriptor_value_string_as_at(cot.oid,
						       '$DEFN',
					  		 CASE WHEN cot.dt_before > convert(datetime,'9999-12-30',20)
						  		 THEN convert(datetime,'9999-12-30',20)
			          	  		 ELSE cot.dt_before
					  		 END) cot_definition,
	cot.dt_on_or_after start_date,
	cot.dt_before end_date
FROM 
	wos_all_history AS cot
WHERE
	cot.obj_typ ='$CLS_TRN'

