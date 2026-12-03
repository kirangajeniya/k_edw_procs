
CREATE VIEW cognos.stage_att_ledger
AS
/*

SELECT * FROM      AW_STG.kalido.att_ledger s
SELECT * FROM      AW_STG.cognos.stage_att_ledger
SELECT hash_value, COUNT(*) FROM cognos.stage_att_ledger GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_ledger s
SELECT * FROM      edw_preprod.cognos.att_ledger

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME,
	        AMT,
	        BOOK_DEPT,
	        PYMNT_NBR,
	        EXT_REF_NBR,
	        PYMNT_JRNL_DT,
	        REM,
	        CASH_PRD,
	        CRTD_ID,
	        CRTD_DT,
	        TIRS_CASH_TCH_ID,
	        TIRS_CASH_TCH_DT,
          lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                  , CAST(isnull(be_name, char(2)) as varchar(255))
																  , CAST(isnull(BE_CD, char(2)) as varchar(255))
                                  , CAST(ISNULL(AMT, char(2)) AS VARCHAR(255))
                                  --, CAST(ISNULL(BOOK_DEPT, char(2)) AS VARCHAR(255))  -- src_tirs_db.dbo.cash_rd.pymt_dept_flg but is not going to be in Phoenix
                                  , CAST(ISNULL(PYMNT_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(EXT_REF_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PYMNT_JRNL_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(REM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CASH_PRD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CRTD_ID, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CRTD_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TIRS_CASH_TCH_ID, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TIRS_CASH_TCH_DT, char(2)) AS VARCHAR(255))
                                  ) ) ,2) ) AS hash_value
														--source_key
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.LEDGER_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
	              , s.AMT
	              , s.BOOK_DEPT
	              , s.PYMNT_NBR
	              , s.EXT_REF_NBR
	              , s.PYMNT_JRNL_DT
	              , s.REM
	              , s.CASH_PRD
	              , s.CRTD_ID
	              , s.CRTD_DT
	              , s.TIRS_CASH_TCH_ID
	              , s.TIRS_CASH_TCH_DT
						  FROM      AW_STG.kalido.att_ledger s
									LEFT JOIN EDW_PREPROD.cognos.att_ledger tt ON s.be_cd = tt.LEDGER_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

