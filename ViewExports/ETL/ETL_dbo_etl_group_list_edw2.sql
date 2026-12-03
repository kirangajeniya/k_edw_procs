
CREATE VIEW [dbo].[etl_group_list_edw2]
AS

SELECT	ISNULL(a.staging_ref_load,'dummy_group') AS staging_ref_load,
        ISNULL(a.staging_non_ref_load ,'dummy_group') AS staging_non_ref_load,
        ISNULL(a.staging_tds_load ,'dummy_group') AS staging_tds_load,
        ISNULL(a.staging_additional_load ,'dummy_group') AS staging_additional_load,
        REPLACE(ISNULL(a.staging_audit_load ,'dbo.dummy_proc'),'dummy_group','dbo.dummy_proc') AS staging_audit_load,
		ISNULL(a.staging_map_load,'dummy_group') AS staging_map_load,
		a.source_key
FROM	(
			SELECT	
				   source_key,	
				   MIN(stage_ref) AS staging_ref_load,
				   MIN(stage_non_ref) AS staging_non_ref_load,
				   MIN(stage_tds) AS staging_tds_load,
				   MIN(stage_additional) AS staging_additional_load,
				   MIN(stage_audit) AS staging_audit_load,
				   MIN(stage_map_load) AS staging_map_load
			FROM 
			(
			SELECT	*  FROM 
			(SELECT	CASE WHEN include_in_build = 1 THEN ConfiguredValue
						 ELSE 'dummy_group' END AS ConfiguredValue,
					ConfigurationPath,
					source_key 
			FROM	ETL..etl_run_control_edw2 WHERE ConfigurationType = 'group_name') gl
			     PIVOT
				(
					MIN(gl.ConfiguredValue)
					FOR gl.ConfigurationPath IN (stage_ref, stage_non_ref, stage_tds,stage_additional,stage_audit,stage_map_load)
				) AS P
			
			) a GROUP BY source_key
		) a

