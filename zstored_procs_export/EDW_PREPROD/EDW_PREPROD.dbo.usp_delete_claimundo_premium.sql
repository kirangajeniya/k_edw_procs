-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_delete_claimundo_premium


CREATE PROCEDURE [dbo].[usp_delete_claimundo_premium] (@p_source_key TINYINT)
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
		
		BEGIN TRANSACTION 		
		
			IF EXISTS ( SELECT  1 FROM    tempdb.dbo.sysobjects WHERE   id = OBJECT_ID('tempdb.dbo.#claims_revised') )
			DROP TABLE #claims_revised;

			CREATE TABLE #claims_revised
			(
			clm_cd VARCHAR(20) NOT NULL,
			clm_mstr_ref VARCHAR(20) NOT NULL,
			clm_stat INT NOT NULL,
			old_be_id VARCHAR(10) NOT NULL,
			is_missing BIT,
			source_key INT NOT NULL
            );

			IF @p_source_key = 5
			BEGIN
			/**********************************************************************
			Fetch the Claim records that got changed in source, so they not get updated in edw build as part of SCD
			**********************************************************************/
					INSERT INTO #claims_revised
					(
					    clm_cd,
					    clm_mstr_ref,
					    clm_stat,
					    old_be_id,
					    is_missing,
					    source_key
					)
					SELECT	ac.clm_cd,ac.clm_mstr_ref,ac.clm_stat,ac.old_be_id, 
					--ISNULL(c2.claim,1) AS is_missing,
					case when c2.claim is null then 1 end as is_missing,
					@p_source_key AS source_key
					FROM	EDW_PREPROD.cognos.att_CLM AS ac 
							LEFT JOIN AW_SRC.premium_singapore.clm100 c ON c.claim = ac.CLM_MSTR_REF
							LEFT JOIN AW_SRC.premium_singapore.clm120 c2 ON c2.claim = c.claim AND ac.CLM_CD = (CASE
																												   WHEN c2.loss = ' ' THEN
																													   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant))) + '-'
																													   + 'X' + '-' + 'X'
																												   WHEN c2.loss2 = ' ' THEN
																													   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant))) + '-'
																													   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss))) + '-' + 'X'
																												   ELSE
																													   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant))) + '-'
																													   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss2)))
																												END)
					WHERE	ac.source_key=@p_source_key
							AND ac.end_date = '9999-12-31'
							AND c2.claim IS NULL
			END

			IF @p_source_key = 6
			BEGIN
			/**********************************************************************
			Fetch the Claim records that got changed in source, so they not get updated in edw build as part of SCD
			**********************************************************************/
					INSERT INTO #claims_revised
					(
					    clm_cd,
					    clm_mstr_ref,
					    clm_stat,
					    old_be_id,
					    is_missing,
					    source_key
					)
					SELECT	ac.clm_cd,ac.clm_mstr_ref,ac.clm_stat,ac.old_be_id, ISNULL(c2.claim,1) AS is_missing,@p_source_key AS source_key
					FROM	EDW_PREPROD.cognos.att_CLM AS ac 
							LEFT JOIN AW_SRC.premium_labuan.clm100 c ON c.claim = ac.CLM_MSTR_REF
							LEFT JOIN AW_SRC.premium_labuan.clm120 c2 ON c2.claim = c.claim AND ac.CLM_CD = (CASE
																												   WHEN c2.loss = ' ' THEN
																													   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant))) + '-'
																													   + 'X' + '-' + 'X'
																												   WHEN c2.loss2 = ' ' THEN
																													   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant))) + '-'
																													   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss))) + '-' + 'X'
																												   ELSE
																													   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant))) + '-'
																													   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss2)))
																												END)
					WHERE	ac.source_key=@p_source_key
							AND ac.end_date = '9999-12-31'
							AND c2.claim IS NULL
			END
			IF @p_source_key = 7
			BEGIN
			/**********************************************************************
			--this section is added by Punna
			Fetch the Claim records that got changed in source, so they not get updated in edw build as part of SCD
			**********************************************************************/
					INSERT INTO #claims_revised
					(
					    clm_cd,
					    clm_mstr_ref,
					    clm_stat,
					    old_be_id,
					    is_missing,
					    source_key
					)
					SELECT	DISTINCT ac.clm_cd,ac.clm_mstr_ref,ac.clm_stat,ac.old_be_id, 1 AS is_missing,@p_source_key AS source_key
					FROM	EDW_PREPROD.cognos.att_CLM AS ac 
							LEFT JOIN AW_SRC.premium_hongkong.clm100_delta c ON c.claim = ac.CLM_MSTR_REF
							LEFT JOIN AW_SRC.premium_hongkong.clm120_delta c2 ON c2.claim = c.claim AND ac.CLM_CD = CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(c2.loss2))),' '),'X')
					WHERE	ac.source_key=@p_source_key
							AND ac.end_date = '9999-12-31'
							AND c2.archived = 1
				AND NOT EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm120_delta c_new
								WHERE c_new.claim = c2.claim
								AND c_new.clmant = c2.clmant
								AND c_new.clitem = c2.clitem
								AND ISNULL(c_new.loss,'X') = ISNULL(c2.loss,'X')
				                AND ISNULL(c_new.loss2,'X') = ISNULL(c2.loss2,'X')
								AND c_new.archived = 0
				              )
							--AND c2.claim IS NULL
			END

			/**********************************************************************
			Update those Claim records "Status" value to the current Status
			This help is resolving duplicate STATUS in reporting
			**********************************************************************/

			;WITH latest_status AS 
			(
			SELECT	cr.old_be_id,
					cr.clm_cd,
					cr.source_key,
					MAX(ac.CLM_STAT) AS actual_CLM_STAT
			FROM	#claims_revised AS cr
					INNER JOIN EDW_PREPROD.cognos.att_CLM AS ac ON	ac.CLM_MSTR_REF = cr.CLM_MSTR_REF COLLATE SQL_Latin1_General_CP1_CI_AS 
																	AND ac.source_key = cr.source_key
																	AND ac.clm_cd != cr.clm_cd COLLATE SQL_Latin1_General_CP1_CI_AS
			WHERE	ac.source_key= @p_source_key
					AND ac.end_date='9999-12-31'
			GROUP BY 
					cr.old_be_id,cr.clm_cd,cr.source_key
			)

			UPDATE	cl
			SET		cl.CLM_STAT = cr.actual_CLM_STAT
			FROM	latest_status AS cr
					INNER JOIN EDW_PREPROD.cognos.att_CLM AS cl ON cl.old_be_id = cr.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
			WHERE	cl.source_key= @p_source_key
					AND cl.end_date='9999-12-31';

			/**********************************************************************
			Remove duplicate Claim entry from MAP_CLM_EDW table
			**********************************************************************/
			DELETE FROM EDW_PREPROD.dbo.map_claim_edw
			WHERE CLAIM_SOURCE = 'PREMIUM' AND CLM IN (SELECT old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS FROM #claims_revised);

			DELETE FROM EDW_PREPROD.dbo.MAP_CLM_EDW
			WHERE CLAIM_SOURCE = 'PREMIUM' AND CLM IN (SELECT old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS FROM #claims_revised);

			DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			WHERE	source_key = @p_source_key
					AND accounting_period_date = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
					AND CLM_SECT_OID IN 
										(SELECT	acs.old_be_id
										FROM	EDW_PREPROD.cognos.att_clm_sect AS acs
												INNER JOIN #claims_revised AS cr ON cr.old_be_id = 'P' + CAST(acs.CLM AS VARCHAR(10))
										WHERE	acs.end_date = '9999-12-31'
												AND cr.source_key = @p_source_key);
			
			UPDATE	tdc
			SET		tdc.insert_datetime = '1900-01-01'
			FROM	EDW_PREPROD.edw2.tds_direct_claim AS tdc
					INNER JOIN EDW_PREPROD.dbo.accounting_periods AS ap ON ap.BE_ID = tdc.accounting_period_key
			WHERE	tdc.source_key = @p_source_key
					AND ap.accounting_period_date = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
					AND tdc.CLAIM_SECTION IN 
													(SELECT	acs.old_be_id
													FROM	EDW_PREPROD.cognos.att_clm_sect AS acs
													INNER JOIN #claims_revised AS cr ON cr.old_be_id = 'P' + CAST(acs.CLM AS VARCHAR(10))
													WHERE	acs.end_date = '9999-12-31'
															AND cr.source_key = @p_source_key);			

/******************************************************************************************************************************************************************/

		/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading ATT_TXN_TYPE_EDW table  failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
