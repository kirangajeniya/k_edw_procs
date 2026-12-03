
CREATE VIEW [genius_insight].[stage_line_of_business]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_currencies
	**		Desc:	A view for genius source Line Of Business Codes
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		10/08/2012		Simon Assender	A view for genius source Line of Business Codes
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(line_of_business_mapping_key, row_number() OVER ( ORDER BY row_key )) AS line_of_business_mapping_key ,
            external_key ,
            ISNULL(line_of_business_code,'XXX') AS line_of_business_code,
            ISNULL(line_of_business_name,'UNKNOWN') as line_of_business_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( line_of_business_code
                                                              + line_of_business_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    DISTINCT tt.line_of_business_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(Z_SDE.ENC2CD AS VARCHAR(10)) AS line_of_business_code ,
                        CAST(Z_C2.C2C2DS AS VARCHAR(100)) AS line_of_business_name ,
                        s.source_key

			  FROM AW_SRC.[genius_insight].ZUENDF00_SectionDetEndorsement AS Z_SDE 
				LEFT OUTER JOIN AW_SRC.[genius_insight].ZHC2DF00_Class2 AS Z_C2 
				ON Z_SDE.ENC2CD = Z_C2.C2C2CD  
	          CROSS JOIN INSIGHT..sources s
              LEFT JOIN INSIGHT.mapping.line_of_business tt ON CAST(Z_SDE.ENC2CD AS VARCHAR(10)) = tt.line_of_business_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
					AND Z_SDE.enc2cd <> ''
            ) source_data 
            
            --ORDER BY source_data.line_of_business_code


