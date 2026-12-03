
CREATE VIEW cognos.stage_att_cedng_company
AS
/*

SELECT * FROM      AW_STG.kalido.att_cedng_company s
SELECT * FROM      AW_STG.cognos.stage_att_cedng_company
SELECT hash_value, COUNT(*) FROM cognos.stage_att_cedng_company GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_cedng_company s
SELECT * FROM      edw_preprod.cognos.att_cedng_company

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          CEDING_COUNTRY,
          CEDING_STATE,
          CEDNG_ADDR_1,
          CEDNG_ADDR_2,
          CEDNG_ADDR_3,
          CEDNG_CITY,
          CEDNG_NAIC,
          CEDNG_PARENT_KEY,
          CEDNG_PROD_KEY,
          CEDNG_PROD_NBR,
          CEDNG_STATUS_FLG,
          CEDNG_TAX_ID,
          CEDNG_PHONE,
          CEDNG_ZIP,
          lower(convert(varchar(256), hashbytes('sha2_256',CONCAT_WS(char(7)
                                , CAST(ISNULL(be_name, char(2))				AS VARCHAR(255))
								, CAST(ISNULL(BE_CD, char(2))				AS VARCHAR(255))
                                , CAST(ISNULL(CEDING_COUNTRY, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDING_STATE, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_ADDR_1, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_ADDR_2, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_ADDR_3, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_CITY, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_NAIC, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_PARENT_KEY, char(2))	AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_PROD_KEY, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_PROD_NBR, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_STATUS_FLG, char(2))	AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_TAX_ID, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_PHONE, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(CEDNG_ZIP, char(2))			AS VARCHAR(255))
                                )), 2)) AS hash_value
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.CEDNG_COMPANY_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.CEDING_COUNTRY
                , s.CEDING_STATE
                , s.CEDNG_ADDR_1
                , s.CEDNG_ADDR_2
                , s.CEDNG_ADDR_3
                , s.CEDNG_CITY
                , s.CEDNG_NAIC
                , s.CEDNG_PARENT_KEY
                , s.CEDNG_PROD_KEY
                , s.CEDNG_PROD_NBR
                , s.CEDNG_STATUS_FLG
                , s.CEDNG_TAX_ID
                , s.CEDNG_PHONE
                , s.CEDNG_ZIP
						  FROM      AW_STG.kalido.att_cedng_company s
									LEFT JOIN EDW_PREPROD.cognos.att_cedng_company tt ON s.be_cd = tt.CEDNG_COMPANY_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

