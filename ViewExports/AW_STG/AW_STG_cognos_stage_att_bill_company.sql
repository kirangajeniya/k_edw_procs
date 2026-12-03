
CREATE VIEW cognos.stage_att_bill_company
AS
/*

SELECT * FROM      AW_STG.kalido.att_bill_company s
SELECT * FROM      AW_STG.cognos.stage_att_bill_company
SELECT hash_value, COUNT(*) FROM cognos.stage_att_bill_company GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_bill_company s
SELECT * FROM      edw_preprod.cognos.att_bill_company

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          BILL_ADDR_1,
          BILL_ADDR_2,
          BILL_ADDR_3,
          BILL_CITY,
          BILL_NAIC,
          BILL_PARENT_KEY,
          BILL_PROD_KEY,
          BILL_PROD_NBR,
          BILL_STATUS_FLG,
          BILL_TAX_ID,
          BILL_PHONE,
          BILL_ZIP,
          lower(convert(varchar(256), hashbytes('sha2_256',CONCAT_WS(char(7)
                                , CAST(ISNULL(be_name, char(2))	 AS VARCHAR(255))								
								, CAST(ISNULL(BE_CD, char(2))				 AS VARCHAR(255))
								, CAST(ISNULL(BILL_ADDR_1, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BILL_ADDR_2, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BILL_ADDR_3, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BILL_CITY, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BILL_NAIC, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BILL_PARENT_KEY, char(2))		 AS VARCHAR(255))
								, CAST(ISNULL(BILL_PROD_KEY, char(2))		 AS VARCHAR(255))
								, CAST(ISNULL(BILL_PROD_NBR, char(2))		 AS VARCHAR(255))
								, CAST(ISNULL(BILL_STATUS_FLG, char(2))		 AS VARCHAR(255))
								, CAST(ISNULL(BILL_TAX_ID, char(2))			 AS VARCHAR(255))
								, CAST(ISNULL(BILL_PHONE, char(2))			 AS VARCHAR(255))
                                , CAST(ISNULL(BILL_ZIP, char(2)) AS VARCHAR(255))
                                )), 2)) AS hash_value
							FROM    ( 
			SELECT    DISTINCT tt.be_id AS be_id,
				tt.BILL_COMPANY_CD AS row_key,
                  s. BE_CD
                , s.BE_NAME
                , s.BILL_ADDR_1
                , s.BILL_ADDR_2
                , s.BILL_ADDR_3
                , s.BILL_CITY
                , s.BILL_NAIC
                , s.BILL_PARENT_KEY
                , s.BILL_PROD_KEY
                , s.BILL_PROD_NBR
                , s.BILL_STATUS_FLG
                , s.BILL_TAX_ID
                , s.BILL_PHONE
                , s.BILL_ZIP
			FROM      AW_STG.kalido.att_bill_company s
			LEFT JOIN EDW_PREPROD.cognos.att_bill_company tt ON s.BE_CD = tt.BILL_COMPANY_CD
						AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

