-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_cognos_att_clm_sect_from_dbo


CREATE PROCEDURE [rekey].[usp_load_cognos_att_clm_sect_from_dbo]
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

            --BEGIN TRANSACTION;
		IF EXISTS (SELECT  *
						FROM    tempdb.dbo.sysobjects
						WHERE   id = OBJECT_ID('tempdb.dbo.##att_clm_sect') )
				DROP TABLE ##att_clm_sect;

				SELECT s.CLM_SECT_CD AS row_key ,
					s.CLM_SECT_CD,
					s.be_name,
					s.UA_LN_TYPE,
					s.PART_GRP_NBR,
					s.MJR_PART_TYPE_CD,
					s.MJR_PART_TYPE,
					a_c.be_id AS CLM,
					s.FRST_MVMT_LST_MVD,
					s.SCND_MVMT_LST_MVD,
					s.THRD_MVMT_LST_MVD,
					s.AUTH_BY,
				s.start_date,
				s.end_date,
				0 AS insert_batch_key,
				0 AS modify_batch_key,
				0 AS update_mpd,
							SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
																( s.be_name 
																+ CAST(ISNULL(s.UA_LN_TYPE,0) AS VARCHAR(255))
																+ CAST(ISNULL(s.PART_GRP_NBR,0) AS VARCHAR(255))
																+ CAST(ISNULL(s.MJR_PART_TYPE_CD,0) AS VARCHAR(255))
																+ CAST(ISNULL(s.MJR_PART_TYPE,0) AS VARCHAR(255))
																+ CAST(ISNULL(a_c.be_id,0) AS VARCHAR(255))  -- CLM
																+ CAST(ISNULL(s.FRST_MVMT_LST_MVD,0) AS VARCHAR(255))
																+ CAST(ISNULL(s.SCND_MVMT_LST_MVD,0) AS VARCHAR(255))
																+ CAST(ISNULL(s.THRD_MVMT_LST_MVD,0) AS VARCHAR(255))
																+ CAST(ISNULL(s.AUTH_BY,0) AS VARCHAR(255)) ))),
						3, 32) AS hash_value,
				s.BE_ID AS old_be_id,
				2 AS source_key
				INTO ##att_clm_sect
				FROM edw_preprod.dbo.att_clm_sect s

				--LEFT JOIN edw_preprod.cognos.att_clm a_c
				JOIN edw_preprod.cognos.att_clm a_c
				ON a_c.old_be_id = s.CLM
				AND a_c.end_date = '9999-12-31'

				/*
				--need new cognos be_ids for each of these columns
					FRST_MVMT_LST_MVD,
					SCND_MVMT_LST_MVD,
					THRD_MVMT_LST_MVD,
					AUTH_BY,
					*/

				WHERE 1 = 1
				--not in cognos att
				--this bit stalls the query, 30 seconds when this is excluded
				--does this bit make sense? are there any Genius cognos.att_clm_sect records? No.
				--AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_clm_sect WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
				AND s.END_DATE = '9999-12-31 00:00:00.000'
				--AND s.clm_sect_cd = '2762681'

			UPDATE edw_staging.genius.ClaimSection
			SET SECT_CD = REPLACE(SECT_CD, '100000', 'X')
			WHERE SECT_CD IN ('40524100000', '40527100000', '40529100000', '41803100000', '42700100000')

			DELETE FROM ##att_clm_sect WHERE CLM_SECT_CD collate database_default NOT IN (
			SELECT SECT_CD FROM edw_staging.genius.ClaimSection)

				DECLARE @vn_max_key INT,
							@v_batch_key INT = 0;

						SELECT @vn_max_key = ISNULL(MAX(be_id), 0)
						FROM cognos.att_CLM_sect;

			INSERT INTO cognos.att_clm_sect
						(
							be_id,
							clm_sect_cd,
							be_name,
							UA_LN_TYPE,
							PART_GRP_NBR,
							MJR_PART_TYPE_CD,
							MJR_PART_TYPE,
							CLM,
							FRST_MVMT_LST_MVD,
							SCND_MVMT_LST_MVD,
							THRD_MVMT_LST_MVD,
							AUTH_BY,
							start_date,
							end_date,
							insert_batch_key,
							modify_batch_key,
							update_mpd,
							hash_value,
							old_be_id
							,source_key
						)
            
						SELECT (@vn_max_key + ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
							clm_sect_cd,
							be_name,
							UA_LN_TYPE,
							PART_GRP_NBR,
							MJR_PART_TYPE_CD,
							MJR_PART_TYPE,
							CLM,
							FRST_MVMT_LST_MVD,
							SCND_MVMT_LST_MVD,
							THRD_MVMT_LST_MVD,
							AUTH_BY,
							start_date,
							end_date,
							insert_batch_key,
							modify_batch_key,
							update_mpd,
							hash_value,
							old_be_id
							,source_key
							--SELECT COUNT(*) 
						FROM
						(            
							SELECT s.CLM_SECT_CD AS row_key ,
								CLM_SECT_CD,
								be_name,
								UA_LN_TYPE,
								PART_GRP_NBR,
								MJR_PART_TYPE_CD,
								MJR_PART_TYPE,
								CLM,
								FRST_MVMT_LST_MVD,
								SCND_MVMT_LST_MVD,
								THRD_MVMT_LST_MVD,
								AUTH_BY,
							start_date,
							end_date,
							0 AS insert_batch_key,
							0 AS modify_batch_key,
							0 AS update_mpd,
								--           SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
								--                                            ( be_name 
																			--+ CAST(ISNULL(UA_LN_TYPE,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(PART_GRP_NBR,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(MJR_PART_TYPE_CD,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(MJR_PART_TYPE,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(CLM,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(FRST_MVMT_LST_MVD,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(SCND_MVMT_LST_MVD,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(THRD_MVMT_LST_MVD,0) AS VARCHAR(255))
																			--+ CAST(ISNULL(AUTH_BY,0) AS VARCHAR(255)) ))),
								--     3, 32) AS hash_value,
							s.hash_value,
							--s.BE_ID AS old_be_id,
							s.old_be_id,
							2 AS source_key
							--INTO ##att_clm_sect
							--FROM edw_preprod.dbo.att_clm_sect s
							--join to source table to ensure only Genius entries are added to cognos?
							--SELECT s.*
							FROM ##att_clm_sect s
							WHERE 1 = 1
							AND s.CLM_SECT_CD IS NOT NULL
							--not in cognos att
							--AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_clm_sect WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
							--AND s.END_DATE = '9999-12-31 00:00:00.000'
							--AND s.CLM_SECT_CD IN ('1178171', '1184961', '1191741', '1197151', '1219571', '1219581')
							-- AND s.clm_sect_cd = '2762681'
							--AND s.be_id NOT LIKE 'P%'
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


				--COMMIT TRANSACTION;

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

