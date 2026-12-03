
CREATE VIEW [genius_insight].[stage_department]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_department
	**		Desc:	A view for genius source system departments
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		27/07/2012		Simon Assender	A view for genius source departments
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
    FROM    (SELECT distinct tt.department_mapping_key,
					NULL as external_key,
					NULL as row_key,
					Z_ME.MAMAC1 AS department_code,
					Z_C1.C1C1DS AS department_name,
					s.source_key  
			 --FROM AW_SRC.[genius_insight].ZUMEDF00_MasterEndorsement Z_ME 
			 FROM AW_SRC.[genius_insight].ZUMADF00_Master Z_ME 
			 LEFT OUTER JOIN AW_SRC.[genius_insight].ZHC1DF00_Class1 AS Z_C1 
				ON Z_ME.MAMAC1 = Z_C1.C1C1CD
			 CROSS JOIN INSIGHT..sources s
			 LEFT JOIN INSIGHT.mapping.departments tt ON CAST(Z_ME.MAMAC1 AS VARCHAR(10)) = tt.department_code
                                                             AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS' 
              AND Z_ME.MAMAC1 <> ''
            ) source_data 
			 

