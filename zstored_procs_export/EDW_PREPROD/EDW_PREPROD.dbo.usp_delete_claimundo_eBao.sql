-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_delete_claimundo_eBao


CREATE  PROCEDURE  [dbo].[usp_delete_claimundo_eBao] (@p_source_key TINYINT)
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		10/2024	        Punna Reddy           CDP-783 and 784.Initial Version
**************************************************************************************************/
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
 

 		BEGIN TRANSACTION 		
		/* ************Get current period date*********** */
		DECLARE @accounting_period_date DATETIME;
        SELECT @accounting_period_date = current_partition_date
        FROM EDW_PREPROD.dbo.partition_manager
        WHERE table_name = 'ALL';			

		IF @p_source_key = 17
		BEGIN

			IF EXISTS ( SELECT  1 FROM    tempdb.dbo.sysobjects WHERE   id = OBJECT_ID('tempdb.dbo.#src_claims_revised') )
			DROP TABLE #src_claims_revised;

			CREATE TABLE #src_claims_revised
			(
			clm_sect_cd VARCHAR(200) NOT NULL
            );
			INSERT INTO #src_claims_revised
			SELECT CONCAT_WS(
                    '-',
                    CAST(claim_no AS VARCHAR),
                    CAST(SUBCLAIM.seq_no AS VARCHAR),
                    CAST(SUBCLAIM.insured_id_two AS VARCHAR)
                )
			FROM AW_SRC.ebao.claim_t_clm_case CLAIM
				INNER JOIN AW_SRC.ebao.claim_t_clm_object SUBCLAIM
					ON SUBCLAIM.case_id = CLAIM.case_id
					   AND SUBCLAIM.region_source = CLAIM.region_source
			WHERE CLAIM.region_source IN ( 1, 2, 3 )
				  AND SUBCLAIM.status_code IS NOT NULL
				  AND UPPER(SUBCLAIM.status_code) IN ( '5', '6', 'CLOSED', 'OPEN', 'REOPEN' )
				  AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT', 'REJECTED' )
				  AND CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401' --EXCLUDE PRODUCT_TYPE_CODE <> 'GNRC'	
            ;

			IF NOT EXISTS(SELECT 1 FROM #src_claims_revised)
			RETURN;
			 
			/**********************************************************************
			Fetch the Claim records that got changed in source, so they not get updated in edw build as part of SCD
			**********************************************************************/
				INSERT INTO EDW_PREPROD.dbo.Claim_undo_log
				(
					Source_key,
					clm_sect_cd,
					old_be_id,
					has_transactions,
					accounting_period_date,
					loaded_by_sub_query,
					processedDate
				)
					--scenario-1	When no financials available
					SELECT acs.source_key,
							acs.clm_sect_cd,
							acs.old_be_id,
							0 has_transactions,
							NULL AS accounting_period_date,
							1 AS loaded_by_sub_query,
							NULL AS processedDate
					FROM EDW_PREPROD.cognos.att_clm_sect AS acs
					WHERE acs.source_key = 17
					AND acs.end_date = '9999-12-31'
					AND NOT EXISTS
							(
								SELECT 1 FROM #src_claims_revised AS s WHERE s.clm_sect_cd = acs.clm_sect_cd COLLATE DATABASE_DEFAULT
							)   -- deleted at source
					AND NOT EXISTS
							(
								SELECT 1
								FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS RSC
								WHERE RSC.CLM_SECT_OID = acs.old_be_id
									  AND RSC.source_key = 17
							)

					UNION
					--scenario-2	Have financials added and Item Number modified with in current Accounting Period close
							SELECT acs.source_key,
								   acs.clm_sect_cd,
								   acs.old_be_id,
								   1 has_transactions,
								   RSC.accounting_period_date,
								   2 AS loaded_by_sub_query,
								   NULL AS processedDate
							FROM EDW_PREPROD.cognos.att_clm_sect AS acs
								INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS RSC
									ON RSC.CLM_SECT_OID = acs.old_be_id
							WHERE acs.source_key = 17
								  AND acs.end_date = '9999-12-31'
								  AND RSC.OUTSTANDING_PAYMENT_OID = '508671'
								  AND RSC.source_key = 17
								  AND ISNULL(RSC.is_procede,0) = 0
								  AND RSC.accounting_period_date = @accounting_period_date
								  AND NOT EXISTS (
												SELECT 1 FROM #src_claims_revised AS s WHERE s.clm_sect_cd = acs.clm_sect_cd COLLATE DATABASE_DEFAULT
												)   -- deleted at source

					UNION
					--scenario-3	Have financials and Item Number modified-after Accounting Period close of first financial entry
							SELECT acs.source_key,
									acs.clm_sect_cd,
									acs.old_be_id,
									1 has_transactions,
									NULL AS accounting_period_date,
									3 AS loaded_by_sub_query,
									NULL AS processedDate
							FROM EDW_PREPROD.dbo.map_claim_edw AS mapClm
								INNER JOIN EDW_PREPROD.cognos.att_clm_sect AS acs
									ON mapClm.BE_ID = acs.old_be_id
								INNER JOIN EDW_PREPROD.cognos.att_CLM AS Ac
									ON acs.CLM = Ac.be_id
										AND acs.source_key = Ac.source_key										
								LEFT JOIN EDW_PREPROD.cognos.att_clm_stat AS c_st
									ON Ac.CLM_STAT = c_st.be_id
										AND c_st.end_date = '9999-12-31 00:00:00.000'
							WHERE mapclm.CLAIM_SOURCE = 'EBAO'
							AND acs.source_key = @p_source_key
									AND acs.end_date = '9999-12-31'
									AND Ac.end_date = '9999-12-31 00:00:00.000'
									AND mapClm.CLM_SECT <> '$NOOID'
									AND mapclm.CLM_STAT_NAME <> 'Finalised' ---Claim Sections "open" & Claim status closed
									AND mapClm.CLM_STATUS_CD <> c_st.clm_status_cd COLLATE DATABASE_DEFAULT
									AND EXISTS (
													SELECT 1
													FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS RSC
													WHERE RSC.CLM_SECT_OID = acs.old_be_id
															AND RSC.source_key = 17
															AND ISNULL(RSC.is_procede,0) = 0
															AND RSC.accounting_period_date > '2023-01-01'
															AND RSC.accounting_period_date < @accounting_period_date
												)   -- Historical financials
									AND NOT EXISTS
												(
												SELECT 1 FROM #src_claims_revised AS s WHERE s.clm_sect_cd = acs.clm_sect_cd COLLATE DATABASE_DEFAULT
												)   -- deleted at source
					UNION 
					--scenario-4	When Riskgp/Riskno details got modifed
					  SELECT  rsc.source_key,
				              clm.CLM_SECT_CD COLLATE DATABASE_DEFAULT,
						      rsc.CLM_SECT_OID COLLATE DATABASE_DEFAULT,
						      1 has_transactions,
						      rsc.accounting_period_date AS accounting_period_date,
							  4 AS loaded_by_sub_query,
							  NULL AS processedDate
				  FROM EDW_Staging.ebao.TdsClaims AS T
					  INNER JOIN EDW_PREPROD.whsusr.RS_DIRECT_CLAIM	AS RSC ON RSC.TRANSACTION_REFERENCE = T.CLM_TRN_HDR_CD COLLATE DATABASE_DEFAULT 
					  INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT    AS POL (NOLOCK)  ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID				  
					  INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW                 AS CLM    ON RSC.CLM_SECT_OID=CLM.BE_ID
				  WHERE T.TRANSACTION_TYPE = 'RES'
					  AND T.loaded_by_sub_query = 2
					  AND ISNULL(RSC.is_procede,0) = 0
					  AND T.DIRECT_SECT_DTL_CD NOT LIKE '%_0'
					  AND OUTSTANDING_PAYMENT_OID = '508671'
					  AND pol.policy_source = 'PREMIUM'
					  AND clm.CLAIM_SOURCE = 'EBAO'			
					  AND  RSC.source_key = 17
					  AND RSC.accounting_period_date = @accounting_period_date
					  AND t.DIRECT_SECT_DTL_CD <> pol.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT
					;



/**********************************************************************
Update Orphan Claim sect records 
**********************************************************************/
UPDATE acs
SET acs.end_date = GETDATE()
FROM EDW_PREPROD.cognos.att_clm_sect AS acs
WHERE acs.source_key = @p_source_key
      AND acs.end_date = '9999-12-31'
      AND acs.old_be_id IN
          (
              SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
              FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
              WHERE cul.source_key = 17
                    AND cul.processedDate IS NULL
                    AND cul.has_transactions = 0
          );

	/**********************************************************************
	Remove orphan Claim section entry from MAP_CLM_EDW table
	**********************************************************************/
	DELETE FROM EDW_PREPROD.dbo.map_claim_edw
	WHERE CLAIM_SOURCE = 'EBAO'
	AND  CLM_SECT <> '$NOOID'
	AND BE_ID IN
			  (
				  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
				  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
				  WHERE cul.source_key = 17
						AND cul.processedDate IS NULL
						AND cul.has_transactions = 0
			  );

	DELETE FROM EDW_PREPROD.dbo.MAP_CLM_EDW
	WHERE CLAIM_SOURCE = 'EBAO'
	AND  CLM_SECT <> '$NOOID'
    AND BE_ID IN
			  (
				  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
				  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
				  WHERE cul.source_key = 17
						AND cul.processedDate IS NULL
						AND cul.has_transactions = 0
			  );

		/**********************************************************************
		Update status of Orphan CLM_SECT_CD with Financials: Orphan CLM_SECT no longer part of staging
		**********************************************************************/
			UPDATE mapClm
			SET mapClm.CLM_STAT = c_st.old_be_id,
				mapClm.CLM_STAT_NAME = c_st.be_name,
				mapClm.CLM_STATUS_CD = c_st.clm_status_cd,
				mapClm.CLAIM_CLOSED_DATE = ac.CLAIM_CLOSED_DATE
			FROM EDW_PREPROD.dbo.map_claim_edw AS mapClm
				INNER JOIN EDW_PREPROD.cognos.att_clm_sect AS acs
					ON mapClm.BE_ID = acs.old_be_id
				INNER JOIN EDW_PREPROD.cognos.att_CLM AS Ac
					ON acs.CLM = Ac.be_id
					   AND acs.source_key = Ac.source_key
					   AND Ac.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.cognos.att_clm_stat AS c_st
					ON Ac.CLM_STAT = c_st.be_id
					   AND c_st.end_date = '9999-12-31 00:00:00.000'
			WHERE acs.source_key = @p_source_key
				  AND mapClm.CLAIM_SOURCE = 'EBAO'
				  AND mapClm.CLM_SECT <> '$NOOID'
				   AND mapclm.CLM_STAT_NAME <> 'Finalised' ---open Claim Sections
				  AND acs.end_date = '9999-12-31 00:00:00.000'
				  AND mapClm.CLM_STATUS_CD <> c_st.clm_status_cd COLLATE DATABASE_DEFAULT
				  AND mapClm.BE_ID IN
					  (
						  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
						  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
						  WHERE cul.source_key = 17
								AND cul.processedDate IS NULL
								AND has_transactions = 1
					  );

			UPDATE mapClm
			SET mapClm.CLM_STAT = c_st.old_be_id,
				mapClm.CLM_STAT_NAME = c_st.be_name,
				mapClm.CLM_STATUS_CD = c_st.clm_status_cd,
				mapClm.CLAIM_CLOSED_DATE = ac.CLAIM_CLOSED_DATE
			--SELECT acs.old_be_id, acs.clm_sect_cd,mapClm.CLM_STAT , c_st.old_be_id,mapClm.CLM_STAT_NAME , c_st.be_name,mapClm.CLM_STATUS_CD ,c_st.clm_status_cd
			FROM EDW_PREPROD.dbo.MAP_CLM_EDW AS mapClm
				INNER JOIN EDW_PREPROD.cognos.att_clm_sect AS acs
					ON mapClm.BE_ID = acs.old_be_id
				INNER JOIN EDW_PREPROD.cognos.att_CLM AS Ac
					ON acs.CLM = Ac.be_id
					   AND acs.source_key = Ac.source_key
					   AND Ac.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.cognos.att_clm_stat AS c_st
					ON Ac.CLM_STAT = c_st.be_id
					   AND c_st.end_date = '9999-12-31 00:00:00.000'
			WHERE acs.source_key = @p_source_key
				  AND mapClm.CLAIM_SOURCE = 'EBAO'
				  AND mapClm.CLM_SECT <> '$NOOID'
				  AND mapClm.CLM_STATUS_CD <> '4' ---open Claim Sections
				  AND acs.end_date = '9999-12-31 00:00:00.000'
				  AND mapClm.BE_ID IN
					  (
						  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
						  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
						  WHERE cul.source_key = 17
								AND cul.processedDate IS NULL
								AND has_transactions = 1
					  )
				  AND mapClm.CLM_STATUS_CD <> c_st.clm_status_cd COLLATE DATABASE_DEFAULT;


            /*************************Delete current Period TransCTIONS*********/
			DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			WHERE source_key = @p_source_key
			AND ISNULL(is_procede,0) = 0
			AND OUTSTANDING_PAYMENT_OID = '508671'
				  AND accounting_period_date = @accounting_period_date
				  AND CLM_SECT_OID IN
					  (
						  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
						  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
						  WHERE cul.source_key = 17
								AND cul.processedDate IS NULL
								AND cul.accounting_period_date = @accounting_period_date
					  );

			UPDATE tdc
			SET tdc.insert_datetime = '1900-01-01'
			FROM EDW_PREPROD.edw2.tds_direct_claim AS tdc
				INNER JOIN EDW_PREPROD.dbo.accounting_periods AS ap
					ON ap.BE_ID = tdc.accounting_period_key
			WHERE tdc.source_key = @p_source_key
			AND tdc.OUTSTANDING_PAYMENT = '508671'
				  AND ap.accounting_period_date = @accounting_period_date
				  AND tdc.CLAIM_SECTION IN
					  (
						  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
						  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
						  WHERE cul.source_key = 17
								AND cul.processedDate IS NULL
								AND cul.loaded_by_sub_query = 2
								AND cul.accounting_period_date = @accounting_period_date
								
					  );
             --TO allow Scenario#4 to reinsert txn again
			UPDATE tdc
			SET tdc.insert_datetime = '1900-01-01',
			tdc.audit_number = 'R'+tdc.audit_number
			FROM EDW_PREPROD.edw2.tds_direct_claim AS tdc
				INNER JOIN EDW_PREPROD.dbo.accounting_periods AS ap
					ON ap.BE_ID = tdc.accounting_period_key
			WHERE tdc.source_key = @p_source_key
			AND tdc.OUTSTANDING_PAYMENT = '508671'
			AND tdc.insert_datetime <>'1900-01-01'
				  AND ap.accounting_period_date = @accounting_period_date
				  AND tdc.CLAIM_SECTION IN
					  (
						  SELECT cul.old_be_id COLLATE SQL_Latin1_General_CP1_CI_AS
						  FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
						  WHERE cul.source_key = 17
								AND cul.processedDate IS NULL
								AND cul.loaded_by_sub_query = 4
								AND cul.accounting_period_date = @accounting_period_date
								
					  );
			--Mark Log records as Processed
			UPDATE cul
			SET cul.processedDate = GETDATE()
			FROM EDW_PREPROD.dbo.Claim_undo_log AS cul
			WHERE (
					  cul.has_transactions = 0
					  OR cul.has_transactions = 1
					  OR cul.accounting_period_date = @accounting_period_date
				  )
				  AND source_key = @p_source_key
				  AND cul.processedDate IS NULL;

       END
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
