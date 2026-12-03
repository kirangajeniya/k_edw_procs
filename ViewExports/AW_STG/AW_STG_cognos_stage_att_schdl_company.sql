
CREATE VIEW cognos.stage_att_schdl_company
AS
/*

SELECT * FROM      AW_STG.kalido.att_schdl_company s
SELECT * FROM      AW_STG.cognos.stage_att_schdl_company
SELECT hash_value, COUNT(*) FROM cognos.stage_att_schdl_company GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_schdl_company s
SELECT * FROM      edw_preprod.cognos.att_schdl_company

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          SCHDL_COUNTRY,
          SCHDL_STATE,
          SCHDL_ADDR_1,
          SCHDL_ADDR_2,
          SCHDL_ADDR_3,
          SCHDL_CITY,
          SCHDL_NAIC,
          SCHDL_PARENT_KEY,
          SCHDL_PROD_KEY,
          SCHDL_PROD_NBR,
          SCHDL_STATUS_FLG,
          SCHDL_TAX_ID,
          SCHDL_PHONE,
          SCHDL_ZIP,
          lower(convert(varchar(256), hashbytes('sha2_256',CONCAT_WS(char(7)
                                , CAST(ISNULL(be_name, char(2))				AS VARCHAR(255))
								, CAST(ISNULL(BE_CD, char(2))				AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_COUNTRY, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_STATE, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_ADDR_1, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_ADDR_2, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_ADDR_3, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_CITY, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_NAIC, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_PARENT_KEY, char(2))	AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_PROD_KEY, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_PROD_NBR, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_STATUS_FLG, char(2))	AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_TAX_ID, char(2))		AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_PHONE, char(2))			AS VARCHAR(255))
                                , CAST(ISNULL(SCHDL_ZIP, char(2))			AS VARCHAR(255))
                                )), 2)) AS hash_value
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.SCHDL_COMPANY_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.SCHDL_COUNTRY
                , s.SCHDL_STATE
                , s.SCHDL_ADDR_1
                , s.SCHDL_ADDR_2
                , s.SCHDL_ADDR_3
                , s.SCHDL_CITY
                , s.SCHDL_NAIC
                , s.SCHDL_PARENT_KEY
                , s.SCHDL_PROD_KEY
                , s.SCHDL_PROD_NBR
                , s.SCHDL_STATUS_FLG
                , s.SCHDL_TAX_ID
                , s.SCHDL_PHONE
                , s.SCHDL_ZIP
						  FROM      AW_STG.kalido.att_schdl_company s
									LEFT JOIN EDW_PREPROD.cognos.att_schdl_company tt ON s.be_cd = tt.SCHDL_COMPANY_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

