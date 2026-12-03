
/* 15/01/02 Friendly map table name */


CREATE VIEW dbo.V_API_TDS_MEASURES_ALL 
AS 
SELECT  /* measures */
	v.tds_name table_description,
	case when v.tds_type = '$TDS_CUST' THEN v.custom_table collate latin1_general_cs_as
	else v.system_label
	end table_name,
	v.column_label column_name,
	v.object_name column_description,
	v.object_type column_type,
	dbo.uf_descriptor_value_string_as_at(v.object_id,
							'$DEFN',
					  		CASE WHEN v.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          	  		ELSE v.end_date
					  		END) defn,
	'$NO_ROLE' role,
	'' collate latin1_general_cs_as role_name,
	'' role_label,
	'' csi_id,
	object_id object_id,
	'$REAL_VAL' datatype,
	'' attrib_id,
	'' collate latin1_general_cs_as cbe_name,
	'' dimension_name,
	'' dimension_oid,
      '' friendly_mt_name,
      '' friendly_col_name,
	v.tds_id,
	v.tds_type,
	v.start_date,
	v.end_date
FROM
	v_api_tran_datasets_cols_all v
WHERE v.object_type='$CDI'

