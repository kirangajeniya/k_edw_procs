
CREATE VIEW cognos.stage_att_mga_company
AS
/*

SELECT * FROM      AW_STG.kalido.att_mga_company s
SELECT * FROM      AW_STG.cognos.stage_att_mga_company
SELECT hash_value, COUNT(*) FROM cognos.stage_att_mga_company GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_mga_company s
SELECT * FROM      edw_preprod.cognos.att_mga_company

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          MGA_COUNTRY,
          MGA_STATE,
          MGA_ADDR_1,
          MGA_ADDR_2,
          MGA_ADDR_3,
          MGA_CITY,
          MGA_NAIC,
          MGA_PARENT_KEY,
          MGA_PROD_KEY,
          MGA_PROD_NBR,
          MGA_STATUS_FLG,
          MGA_TAX_ID,
          MGA_PHONE,
          MGA_ZIP,
          lower(convert(varchar(256), hashbytes('sha2_256',CONCAT_WS(char(7)
                                , CAST(ISNULL(be_name, char(2))			AS VARCHAR(255))
								, CAST(ISNULL(BE_CD, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(MGA_COUNTRY, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_STATE, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_ADDR_1, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_ADDR_2, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_ADDR_3, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_CITY, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(MGA_NAIC, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(MGA_PARENT_KEY, char(2))	AS VARCHAR(255))
                                , CAST(ISNULL(MGA_PROD_KEY, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_PROD_NBR, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_STATUS_FLG, char(2))	AS VARCHAR(255))
                                , CAST(ISNULL(MGA_TAX_ID, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_PHONE, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(MGA_ZIP, char(2))			AS VARCHAR(255))
                                )), 2)) AS hash_value
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.MGA_COMPANY_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.MGA_COUNTRY
                , s.MGA_STATE
                , s.MGA_ADDR_1
                , s.MGA_ADDR_2
                , s.MGA_ADDR_3
                , s.MGA_CITY
                , s.MGA_NAIC
                , s.MGA_PARENT_KEY
                , s.MGA_PROD_KEY
                , s.MGA_PROD_NBR
                , s.MGA_STATUS_FLG
                , s.MGA_TAX_ID
                , s.MGA_PHONE
                , s.MGA_ZIP
						  FROM      AW_STG.kalido.att_mga_company s
									LEFT JOIN EDW_PREPROD.cognos.att_mga_company tt ON s.be_cd = tt.MGA_COMPANY_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

