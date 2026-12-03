
CREATE VIEW [genius_insight].[stage_product]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_products
	**		Desc:	A view for genius source system products
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		15/08/2012		Simon Assender	A view for genius source products
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(product_mapping_key, row_number() OVER ( ORDER BY row_key )) AS product_mapping_key ,
            external_key ,
            product_code,
            product_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( product_code + product_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.product_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(KPPRCO AS VARCHAR(10)) AS product_code ,
                        CAST(KPKSLN AS VARCHAR(100)) AS product_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZPKPDF00_Product
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.products tt ON CAST(KPPRCO AS VARCHAR(10)) = tt.product_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data 



