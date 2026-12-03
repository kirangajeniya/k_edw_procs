
--SELECT * FROM AW_STG.cognos.stage_att_tirs_clm
--SELECT hash_value, COUNT(*) FROM cognos.stage_att_tirs_clm GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value


CREATE VIEW cognos.stage_att_tirs_clm
AS
/*
SELECT TOP 10 * FROM      AW_STG.kalido.att_branch
SELECT TOP 10 * FROM      AW_STG.kalido.att_cov s
SELECT TOP 10 * FROM      AW_STG.kalido.att_tirs_clm s
SELECT TOP 10 * FROM      edw_preprod.dbo.att_tirs_clm s
SELECT TOP 10 * FROM      edw_preprod.cognos.att_cov
SELECT COLUMN_NAME + ', ' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_tirs_clm' ORDER BY ORDINAL_POSITION

SELECT '+  CAST(ISNULL(' + COLUMN_NAME + ', 0) AS VARCHAR(255))' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_tirs_clm' ORDER BY ORDINAL_POSITION
SELECT ', s.' + COLUMN_NAME FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_tirs_clm' ORDER BY ORDINAL_POSITION
*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          TIRS_CLM_CD, 
          CLMT, 
          INSRD, 
          PARENT_CLM_NBR, 
          CEDNG_REF_NBR, 
          BRKR_REF_NBR, 
          PLCY_LMT, 
          LOC, 
          CITY, 
          ZIP, 
          PLNTF_AGE, 
          TRIAL_YR, 
          OLD_CLM_NBR, 
          REINSTMT_AMT, 
          TRTY, 
          PAYEE, 
          DIARY_FREQUENCY, 
          DIARY_EMPLOYEE_NAME, 
          CRSS_REF_CLM_NBR, 
          GRSS_STLMT_AMT, 
          CDNT_SHR_STLMT, 
          PTNL_REC_AMT, 
          DSP_TOT_AMT, 
          DSP_RES_AMT, 
          DIARY_DUE_DATE_DT, 
          DIARY_DUE_DATE, 
          CLAIM_MASTER_ENTRY_DATE, 
          CLAIM_CREATE_ID, 
          LOSS_DESC_TEXT, 
          lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                , isnull(be_name, char(2))
																, CAST(ISNULL(TIRS_CLM_CD, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(CLMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(INSRD, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(PARENT_CLM_NBR, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(CEDNG_REF_NBR, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(BRKR_REF_NBR, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(PLCY_LMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(LOC, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(CITY, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(ZIP, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(PLNTF_AGE, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(TRIAL_YR, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(OLD_CLM_NBR, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(REINSTMT_AMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(TRTY, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(PAYEE, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(DIARY_FREQUENCY, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(DIARY_EMPLOYEE_NAME, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(CRSS_REF_CLM_NBR, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(GRSS_STLMT_AMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(CDNT_SHR_STLMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(PTNL_REC_AMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(DSP_TOT_AMT, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(DSP_RES_AMT, char(2)) AS VARCHAR(255))
																, ISNULL(CAST(DIARY_DUE_DATE_DT AS VARCHAR(255)), char(2))  -- problem
																, ISNULL(CAST(DIARY_DUE_DATE AS VARCHAR(255)), char(2))  -- problem
																, ISNULL(CAST(CLAIM_MASTER_ENTRY_DATE AS VARCHAR(255)), char(2))  -- problem
																, CAST(ISNULL(CLAIM_CREATE_ID, char(2)) AS VARCHAR(255))
																, CAST(ISNULL(LOSS_DESC_TEXT, char(2)) AS VARCHAR(255))
                                ) ) ,2) ) AS hash_value,
														source_key
                            
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.TIRS_CLM_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.TIRS_CLM_CD
                , s.CLMT
                , s.INSRD
                , s.PARENT_CLM_NBR
                , s.CEDNG_REF_NBR
                , s.BRKR_REF_NBR
                , s.PLCY_LMT
                , s.LOC
                , s.CITY
                , s.ZIP
                , s.PLNTF_AGE
                , s.TRIAL_YR
                , s.OLD_CLM_NBR
                , s.REINSTMT_AMT
                , s.TRTY
                , s.PAYEE
                , s.DIARY_FREQUENCY
                , s.DIARY_EMPLOYEE_NAME
                , s.CRSS_REF_CLM_NBR
                , s.GRSS_STLMT_AMT
                , s.CDNT_SHR_STLMT
                , s.PTNL_REC_AMT
                , s.DSP_TOT_AMT
                , s.DSP_RES_AMT
                , s.DIARY_DUE_DATE_DT
                , s.DIARY_DUE_DATE
                , s.CLAIM_MASTER_ENTRY_DATE
                , s.CLAIM_CREATE_ID
                , s.LOSS_DESC_TEXT,
									s.source_key
						  FROM      AW_STG.kalido.att_tirs_clm s
									LEFT JOIN EDW_PREPROD.cognos.att_tirs_clm tt ON s.be_cd = tt.TIRS_CLM_CD
									AND s.source_key = tt.source_key  
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

