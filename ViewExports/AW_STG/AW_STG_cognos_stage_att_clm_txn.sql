
--SELECT * FROM AW_STG.cognos.stage_att_clm_txn
--SELECT hash_value, COUNT(*) FROM cognos.stage_att_clm_txn GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value


CREATE VIEW cognos.stage_att_clm_txn
AS
/*
SELECT TOP 10 * FROM      AW_STG.kalido.att_branch
SELECT TOP 10 * FROM      AW_STG.kalido.att_cov s
SELECT TOP 10 * FROM      AW_STG.kalido.att_clm_txn s
SELECT TOP 10 * FROM      edw_preprod.dbo.att_clm_txn s
SELECT TOP 10 * FROM      edw_preprod.cognos.att_cov
SELECT COLUMN_NAME + ', ' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_clm_txn' ORDER BY ORDINAL_POSITION

SELECT '+  CAST(ISNULL(' + COLUMN_NAME + ', 0) AS VARCHAR(255))' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_clm_txn' ORDER BY ORDINAL_POSITION
SELECT ', s.' + COLUMN_NAME FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_clm_txn' ORDER BY ORDINAL_POSITION
*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 

	        [CLM_TXN_CD],
          TIRS_CLM_CD,
	        [RECON_KEY],
	        [OFFST_TRANS_NBR],
	        [US_EXCH_RATE],
	        [LMT_EXCH_RATE],
	        [CEDED_TRTY],
	        [CRTD_ID],
	        [TCH_ID],
	        [SUN_EXPRT_FLG],
	        [SYS_SRC_TXT],
					lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                  , CAST(isnull(be_name, char(2)) as varchar(255))
                                  , CAST(ISNULL(CLM_TXN_CD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TIRS_CLM_CD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(RECON_KEY, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OFFST_TRANS_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(US_EXCH_RATE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LMT_EXCH_RATE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CEDED_TRTY, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CRTD_ID, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TCH_ID, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SUN_EXPRT_FLG, char(2)) AS VARCHAR(255))
																  , CAST(ISNULL(SYS_SRC_TXT, char(2)) AS VARCHAR(255))
                                  ) ) ,2) ) AS hash_value,
														source_key
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.CLM_TXN_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.CLM_TXN_CD
                , s.TIRS_CLM_CD
                , s.RECON_KEY
                , s.OFFST_TRANS_NBR
                , s.US_EXCH_RATE
                , s.LMT_EXCH_RATE
                , s.CEDED_TRTY
                , s.CRTD_ID
                , s.TCH_ID
                , s.SUN_EXPRT_FLG
                , s.SYS_SRC_TXT,
									s.source_key
						  FROM      AW_STG.kalido.att_clm_txn s
									LEFT JOIN EDW_PREPROD.cognos.att_clm_txn tt ON s.be_cd = tt.CLM_TXN_CD
									AND s.source_key = tt.source_key  
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

