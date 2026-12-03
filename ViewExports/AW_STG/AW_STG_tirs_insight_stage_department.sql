
CREATE  VIEW tirs_insight.[stage_department]
AS
    /**********************************************************************************
	**		Name:	tirs_insight.stage_department
	**		Desc:	A view to union all source system's department data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		02/01/2013		Neil Reilly		A view to union all source system's department data
	**
	**		
	**********************************************************************************/

    SELECT  ISNULL(department_mapping_key, row_number() OVER ( ORDER BY row_key )) AS department_mapping_key ,
            external_key ,
            department_code ,
            department_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( department_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT   DISTINCT tt.department_mapping_key ,
                        sub_dept_key AS external_key ,
                        sub_dept_key AS row_key ,
                        CAST(NULL AS VARCHAR(10)) AS department_code ,
                        CAST(dept_nm AS VARCHAR(100)) AS department_name ,
						--dept_nm, --ask Tom Q
						--division_nm, --ask Tom Q
                        s.source_key
              FROM      AW_SRC.tirs_insight.xrf_sub_dept_cds
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.departments tt ON tt.external_key = sub_dept_key
                                                                   AND tt.source_key = s.source_key
              WHERE     s.source_name = 'tirs' 
            ) source_data  

