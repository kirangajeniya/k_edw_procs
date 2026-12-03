
CREATE VIEW openbox_insight.[stage_department]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.stage_department
	**		Desc:	A view to union all source system's department data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's department data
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
    FROM    ( SELECT    tt.department_mapping_key ,
                        lSubDivisionKey AS external_key ,
                        lSubDivisionKey AS row_key ,
                        CAST(sCode AS VARCHAR(10)) AS department_code ,
                        CAST(sSubDivision AS VARCHAR(100)) AS department_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.SubDivision
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.departments tt ON lSubDivisionKey = tt.external_key
                                                             AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX' --AND ISNUMERIC(scode) = 0 --NRWHY 
            ) source_data  
    


