
CREATE VIEW [genius_insight].[stage_currency]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_currency
	**		Desc:	A view for genius source system currency types
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		27/07/2012		Simon Assender		A view for genius source currencies
	**
	**		
	**********************************************************************************/



 SELECT  ISNULL(currency_mapping_key, row_number() OVER ( ORDER BY row_key )) AS currency_mapping_key ,
            external_key ,
            currency_code ,
            currency_name ,
            source_key ,
            iso_currency_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( currency_code + currency_name + CAST(iso_currency_key AS VARCHAR(10))))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.currency_mapping_key ,
                        NULL AS external_key ,
                        CAST(CACUCD AS VARCHAR(10)) AS row_key ,
                        CAST(CACUCD AS VARCHAR(10)) AS currency_code ,
                        CAST(CAT8TX AS VARCHAR(100)) AS currency_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZACADF00_CurrencyCode
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.currencies tt ON CAST(CACUCD AS VARCHAR(10)) = tt.currency_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
					AND CACNCD = 'AWAC'
            ) source_data 
			LEFT JOIN INSIGHT.mdm.iso_currencies iso ON source_data.currency_code = iso.iso_currency_code


