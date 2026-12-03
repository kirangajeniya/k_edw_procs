
CREATE VIEW [genius_insight].[stage_transaction_type]
AS
    /**********************************************************************************
    *
	*		Name:	[genius_insight].stage_transaction_type
	*		Desc:	A view of genius transaction type
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		16/08/2012		Simon Assender	Genius view
	*		
	**********************************************************************************/

    SELECT  ISNULL(transaction_type_mapping_key,
                   row_number() OVER ( ORDER BY row_key )) AS transaction_type_mapping_key ,
            external_group,
            external_key ,
            transaction_type_code ,
            transaction_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( transaction_type_code
                                                              + transaction_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.transaction_type_mapping_key ,
						CASE icru.IAEXFG WHEN 'Y' THEN 'Deductions' ELSE 'Premiums' END AS external_group,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(IAAMCD AS VARCHAR(10)) AS transaction_type_code ,
                        LTRIM(RTRIM(CAST(IAAMDS AS VARCHAR(100)))) AS transaction_type_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ICRUREP_INCASRevenueCode icru
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.transaction_types tt ON IAAMCD = tt.transaction_type_code
																	  AND tt.source_key = s.source_key
																	  AND CASE icru.IAEXFG WHEN 'Y' THEN 'Deductions' ELSE 'Premiums' END = tt.external_group
              WHERE     s.source_name = 'GENIUS'
    
			UNION	
    
			 SELECT    tt.transaction_type_mapping_key ,
						'Premiums' AS external_group,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(CBTRRF AS VARCHAR(10)) AS transaction_type_code ,
                        CAST(CBD5GD AS VARCHAR(100)) AS transaction_type_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZACBDF00_TransactionType
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.transaction_types tt ON CBTRRF = tt.transaction_type_code
																	  AND tt.source_key = s.source_key
																	  
              WHERE     s.source_name = 'GENIUS'
						AND CBTRRF NOT IN (SELECT DISTINCT IAAMCD FROM AW_SRC.[genius_insight].ICRUREP_INCASRevenueCode)
        
              
            ) source_data  
    



