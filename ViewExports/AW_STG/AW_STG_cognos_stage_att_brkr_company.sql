
CREATE VIEW cognos.stage_att_brkr_company
AS
/*

SELECT * FROM      AW_STG.kalido.att_brkr_company s
SELECT * FROM      AW_STG.cognos.stage_att_brkr_company
SELECT hash_value, COUNT(*) FROM cognos.stage_att_brkr_company GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_brkr_company s
SELECT * FROM      edw_preprod.cognos.att_brkr_company

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          BROKER_COUNTRY,
          BROKER_STATE,
          BRKR_ADDR_1,
          BRKR_ADDR_2,
          BRKR_ADDR_3,
          BRKR_CITY,
          BROKER_NAIC,
          BRKR_PARENT_KEY,
          BRKR_PROD_KEY,
          BRKR_PROD_NBR,
          BRKR_STATUS_FLG,
          BRKR_TAX_ID,
          BRKR_PHONE,
          BRKR_ZIP,
          lower(convert(varchar(MAX), hashbytes('sha2_256',CONCAT_WS(char(7)
                                , CAST(ISNULL(be_name, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BE_CD, CHAR(2))			 AS VARCHAR(255))
                                , CAST(ISNULL(BROKER_COUNTRY, CHAR(2))	 AS VARCHAR(255))
                                , CAST(ISNULL(BROKER_STATE, CHAR(2))	 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_ADDR_1, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_ADDR_2, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_ADDR_3, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_CITY, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BROKER_NAIC, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_PARENT_KEY, CHAR(2))	 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_PROD_KEY, CHAR(2))	 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_PROD_NBR, CHAR(2))	 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_STATUS_FLG, CHAR(2))	 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_TAX_ID, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_PHONE, CHAR(2))		 AS VARCHAR(255))
                                , CAST(ISNULL(BRKR_ZIP, char(2))		 AS VARCHAR(255))
                                )), 2)) AS hash_value
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.BRKR_COMPANY_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.BRKR_COUNTRY BROKER_COUNTRY
                , s.BRKR_STATE BROKER_STATE
                , s.BRKR_ADDR_1
                , s.BRKR_ADDR_2
                , s.BRKR_ADDR_3
                , s.BRKR_CITY
                , s.BRKR_NAIC BROKER_NAIC
                , s.BRKR_PARENT_KEY
                , s.BRKR_PROD_KEY
                , s.BRKR_PROD_NBR
                , s.BRKR_STATUS_FLG
                , s.BRKR_TAX_ID
                , s.BRKR_PHONE
                , s.BRKR_ZIP
						  FROM      AW_STG.kalido.att_brkr_company s
									LEFT JOIN EDW_PREPROD.cognos.att_brkr_company tt ON s.be_cd = tt.BRKR_COMPANY_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

