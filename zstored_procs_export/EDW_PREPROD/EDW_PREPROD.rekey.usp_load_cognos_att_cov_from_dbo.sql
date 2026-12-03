-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_cognos_att_cov_from_dbo


CREATE PROCEDURE rekey.usp_load_cognos_att_cov_from_dbo
AS

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY


/*
cov duplicates - their presence depends on when the backup is taken
- cognos.att_cov old_be_id values are not 'P' values in prod currently
  cognos.att_cov old_be_id values ARE 'P' values in jted after restore from Saturday
*/
/*
--find records that are in both but with differing old_be_ids
SELECT dbo_cov.cov_cd, dbo_cov.cov_endrsmt_num, dbo_cov.be_id, new.cov_cd, new.cov_endrsmt_num, new.old_be_id
FROM edw_preprod.dbo.att_cov_edw dbo_cov
JOIN edw_preprod.cognos.att_cov new
ON dbo_cov.cov_cd = new.cov_cd
AND new.old_be_id != dbo_cov.be_id
AND new.source_key = 2
AND dbo_cov.END_DATE = '9999-12-31 00:00:00.000'
AND new.END_DATE = '9999-12-31 00:00:00.000'
AND dbo_cov.be_id NOT LIKE 'P%'
--WHERE dbo_cov.cov_cd collate database_default IN ('76834700101004002')
--AND END_DATE = '9999-12-31 00:00:00.000'
ORDER BY dbo_cov.cov_cd
*/

--update the old_be_id value of those records in the cognos.att table that has a 'P' old_be_id
-- to have the be_id of the dbo.att record
--this will prevent the record from getting duplicated when we load dbo.att records into cognos.att
UPDATE new
SET old_be_id = dbo_cov.be_id
FROM edw_preprod.dbo.att_cov_edw dbo_cov
JOIN edw_preprod.cognos.att_cov new
ON dbo_cov.cov_cd collate database_default = new.cov_cd
AND new.old_be_id != dbo_cov.be_id
AND new.source_key = 2
AND dbo_cov.END_DATE = '9999-12-31 00:00:00.000'
AND new.END_DATE = '9999-12-31 00:00:00.000'
AND dbo_cov.be_id NOT LIKE 'P%'
--WHERE dbo_cov.cov_cd collate database_default IN ('76834700101004002')





            BEGIN TRANSACTION;
		DECLARE @RowNumberSeed int
		SELECT @RowNumberSeed = MAX(be_id) FROM edw_preprod.cognos.att_cov

		INSERT INTO [cognos].[att_cov]
				   ([be_id]
				   ,[cov_cd]
				   ,[be_name]
				   ,[mstr_plcy_cd]
				   ,[cov_endrsmt_num]
				   ,[cov_type]
				   ,[cov_cat]
				   ,[cov_start_dt]
				   ,[cov_end_dt]
				   ,[cov_limit_amt]
				   ,[cov_ded1]
				   ,[cov_ded2]
				   ,[cov_prem]
				   ,[cov_orig_curr]
				   ,[ded1_curr]
				   ,[ded2_curr]
				   ,[cov_limit_usd]
				   ,[cov_ded1_usd]
				   ,[cov_ded2_usd]
				   ,[cov_prem_usd]
				   ,[cov_prem_rt]
				   ,[cov_exch_rt]
				   ,[cov_rtng_basis_amt]
				   ,[cov_flg_1]
				   ,[cov_flg_2]
				   ,[cov_flg_3]
				   ,[cov_nbr_1]
				   ,[cov_ext_cd_1]
				   ,[cov_ext_cd_2]
				   ,[cov_ext_dt_1]
				   ,[cov_ext_dt_2]
				   ,[cov_ext_dt_3]
				   ,[cov_ext_dt_4]
				   ,[cov_ext_nbr_1]
				   ,[cov_ext_nbr_2]
				   ,[cov_ext_nbr_3]
				   ,[cov_ext_nbr_4]
				   ,[cov_ext_nbr_5]
				   ,[cov_ext_nbr_6]
				   ,[cov_ext_ref_1]
				   ,[cov_ext_ref_2]
				   ,[cov_nartve]
				   ,[nj_surplus]
				   ,[auditable]
				   ,[admitted]
				   ,[exempt]
				   ,[subprod_commission_pct]
				   ,[source_key]
				   ,[start_date]
				   ,[end_date]
				   ,[insert_batch_key]
				   ,[modify_batch_key]
				   ,[update_mpd]
				   ,[hash_value]
				   ,[old_be_id]
				   ,[PLCY_CD])
         
			SELECT  
				--ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
			(@RowNumberSeed + ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
					[cov_cd]
				   ,[be_name]
				   ,[mstr_plcy_cd]
				   ,[cov_endrsmt_num]
				   ,[cov_type]
				   ,[cov_cat]
				   ,[cov_start_dt]
				   ,[cov_end_dt]
				   ,[cov_limit_amt]
				   ,[cov_ded1]
				   ,[cov_ded2]
				   ,[cov_prem]
				   ,[cov_orig_curr]
				   ,[ded1_curr]
				   ,[ded2_curr]
				   ,[cov_limit_usd]
				   ,[cov_ded1_usd]
				   ,[cov_ded2_usd]
				   ,[cov_prem_usd]
				   ,[cov_prem_rt]
				   ,[cov_exch_rt]
				   ,[cov_rtng_basis_amt]
				   ,[cov_flg_1]
				   ,[cov_flg_2]
				   ,[cov_flg_3]
				   ,[cov_nbr_1]
				   ,[cov_ext_cd_1]
				   ,[cov_ext_cd_2]
				   ,[cov_ext_dt_1]
				   ,[cov_ext_dt_2]
				   ,[cov_ext_dt_3]
				   ,[cov_ext_dt_4]
				   ,[cov_ext_nbr_1]
				   ,[cov_ext_nbr_2]
				   ,[cov_ext_nbr_3]
				   ,[cov_ext_nbr_4]
				   ,[cov_ext_nbr_5]
				   ,[cov_ext_nbr_6]
				   ,[cov_ext_ref_1]
				   ,[cov_ext_ref_2]
				   ,[cov_nartve]
				   ,[nj_surplus]
				   ,[auditable]
				   ,[admitted]
				   ,[exempt]
				   ,[subprod_commission_pct]
				   ,[source_key]
				   ,[start_date]
				   ,[end_date]
				   ,[insert_batch_key]
				   ,[modify_batch_key]
				   ,[update_mpd],
				SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
																	 ( be_name 
																	 --   +  CAST(ISNULL(PolicyCode, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(SectionCode, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(SectionDetailCode, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(BE_ID, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(COV_ENDRSMT_NUM, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_CAT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(MSTR_PLCY_CD, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_TYPE, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_START_DT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_END_DT, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(Kalido_TransactionDateTime, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_ORIG_CURR, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(DED1_CURR, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(DED2_CURR, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_PREM_RT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_PREM, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_PREM_USD, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXCH_RT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_RTNG_BASIS_AMT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_LIMIT_AMT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_LIMIT_USD, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_DED1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_DED1_USD, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_DED2, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_DED2_USD, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_FLG_1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_FLG_2, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_FLG_3, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_NBR_1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_CD_1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_CD_2, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_DT_1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_DT_2, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_DT_3, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_DT_4, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_NBR_1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_NBR_2, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_NBR_3, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_NBR_4, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_NBR_5, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_NBR_6, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_NARTVE, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_REF_1, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(COV_EXT_REF_2, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(COV_ProductCode, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(COV_POLL_CD, 0) AS VARCHAR(255))
																		--+  CAST(ISNULL(COV_IND_CLASS, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(NJ_SURPLUS, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(AUDITABLE, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(ADMITTED, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(EXEMPT, 0) AS VARCHAR(255))
																		+  CAST(ISNULL(SUBPROD_COMMISSION_PCT, 0) AS VARCHAR(255))	))),
																3, 32) AS hash_value
							  ,[old_be_id]
				   ,[PLCY_CD]
				 FROM    ( SELECT    
								DISTINCT s.be_id AS be_id,
								s.cov_cd AS row_key ,
								CAST(s.be_name AS VARCHAR(255)) AS be_name,
					s.[cov_cd]
				   --,s.[be_name]
				   --,s.[mstr_plcy_cd]
				   ,s.[cov_endrsmt_num]
				   ,s.[cov_type]
				   ,s.[cov_cat]
				   ,s.[cov_start_dt]
				   ,s.[cov_end_dt]
				   ,s.[cov_limit_amt]
				   ,s.[cov_ded1]
				   ,s.[cov_ded2]
				   ,s.[cov_prem]
				   ,s.[cov_orig_curr]
				   ,s.[ded1_curr]
				   ,s.[ded2_curr]
				   ,s.[cov_limit_usd]
				   ,s.[cov_ded1_usd]
				   ,s.[cov_ded2_usd]
				   ,s.[cov_prem_usd]
				   ,s.[cov_prem_rt]
				   ,s.[cov_exch_rt]
				   ,s.[cov_rtng_basis_amt]
				   ,s.[cov_flg_1]
				   ,s.[cov_flg_2]
				   ,s.[cov_flg_3]
				   ,s.[cov_nbr_1]
				   ,s.[cov_ext_cd_1]
				   ,s.[cov_ext_cd_2]
				   ,s.[cov_ext_dt_1]
				   ,s.[cov_ext_dt_2]
				   ,s.[cov_ext_dt_3]
				   ,s.[cov_ext_dt_4]
				   ,s.[cov_ext_nbr_1]
				   ,s.[cov_ext_nbr_2]
				   ,s.[cov_ext_nbr_3]
				   ,s.[cov_ext_nbr_4]
				   ,s.[cov_ext_nbr_5]
				   ,s.[cov_ext_nbr_6]
				   ,s.[cov_ext_ref_1]
				   ,s.[cov_ext_ref_2]
				   ,s.[cov_nartve]
				   ,s.[nj_surplus]
				   ,s.[auditable]
				   ,s.[admitted]
				   ,s.[exempt]
				   ,s.[subprod_commission_pct]
				   ,s.[start_date]
				   ,s.[end_date]
				   , 0 AS [insert_batch_key]
				   , NULL AS [modify_batch_key]
				   , NULL AS [update_mpd]
				   --, 2 AS [source_key]
				   , NULL AS [hash_value]
				   --,s.be_id AS old_be_id
				   ,s.[PLCY_CD]
				   ,s.mstr_plcy_cd AS mstr_plcy_cd,
								2 AS source_key,
					s.be_id AS old_be_id
				   FROM edw_preprod.dbo.att_cov_EDW s
					  --FROM      AW_STG.kalido.att_cov_SECT s
								--LEFT JOIN EDW_PREPROD.cognos.att_cov tt ON s.COV_CD collate database_default = tt.COV_CD
								--                                      AND tt.end_date = '9999-12-31'
																			 --                       AND tt.source_key = 2
										WHERE 1 = 1
										AND s.END_DATE = '9999-12-31 00:00:00.000'
										AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_cov WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
		AND s.be_id NOT LIKE 'P%'  -- don't want to re-import edw2 entries - these will already be in cognos.att_cov
		--AND ISNUMERIC(s.COV_CD) = 1
		AND s.COV_CD NOT LIKE 'D%'
		--AND s.COV_CD NOT LIKE '%L%'
		AND s.COV_CD NOT LIKE '%/%'
		AND s.COV_CD NOT LIKE 'RI%'
		and s.COV_CD <> '$NOOID'
		and s.COV_CD <> 'NOOID'
		and s.COV_CD <> 'Not classified at this level'
		and s.COV_CD not like 'H%'
		and s.COV_CD not like 'L%'
		and s.COV_CD not like '%[_]%'
		and charindex(' ', s.COV_CD )=0
		 --AND s.cov_cd = '00004901903001001'
		-- AND s.cov_cd LIKE '775569001%'
					 ) source_data;   
		/*Update etl_controller:*/

				--EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
				--	@pn_rows_processed = @v_rows_processed,
				--	@pdt_data_datetime = @v_data_datetime,
				--	@pdt_process_start_datetime = @v_process_start_datetime,
				--	@pdt_process_end_datetime = @v_process_end_datetime,
				--	@pn_error_number = @v_error,
				--	@ps_comment = NULL,
				--	@pn_max_processed_event_id = @v_max_event_id;


				COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading Rekey cognos.att_clm error msg: ' +ERROR_MESSAGE();

            /*Update etl_controller:*/

            --EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            --    @pn_rows_processed = @v_rows_processed,
            --    @pdt_process_start_datetime = @v_process_start_datetime,
            --    @pdt_data_datetime = @v_data_datetime,
            --    @pdt_process_end_datetime = @v_process_end_datetime,
            --    @pn_error_number = @v_error,
            --    @ps_comment = @v_user_message,
            --    @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;