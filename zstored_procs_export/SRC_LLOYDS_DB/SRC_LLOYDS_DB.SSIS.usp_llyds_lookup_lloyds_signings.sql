-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_signings


-- EXEC SRC_LLOYDS_DB.[SSIS].[usp_llyds_lookup_lloyds_signings]

CREATE   PROCEDURE [SSIS].[usp_llyds_lookup_lloyds_signings]
AS 

/**********************************************************************************
**     Name:    SSIS.usp_llyds_lookup_lloyds_signings.sql
**     Desc:    Build Lookup tables for LOOKUP_LLOYDS_SIGNINGS.
**     Tables:  
**	 	   
**		   EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS
**
**		Date:     	Author:         Description:
**		----------	------------    -------------------------------------
**		08/04/2011	Rohit Motiani   Initial Version
**		08/04/2011	Sekhar Mandava  SD-146214_SM_Signin_narative_EDW
**		2025-01-15	Maxwell Hill	SF-328 Add Actuarial LOB and Lloyd's LOB
**		2025-10-03	Steven Tevault	DPD-128 - add aggregation logic for narrative table
**		2025-10-16	Steven Tevault	DPLAT-174 - refresh into temporary "staging" table to minimize blocking on the target table
**		2025-10-28	Vl.Savchuk		Aggregation moved out from transaction
**		2025-11-07	Vl.Savchuk		Delta load implemented
**********************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = 'SSIS.usp_llyds_lookup_lloyds_signings'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

		-- Calculate aggregated narratives
		TRUNCATE TABLE rt.AGG_LS_u1_5_narrative

		INSERT INTO rt.AGG_LS_u1_5_narrative
		(
			u1_r_transn_key_date,
			u1_r_transn_key_no,
			sNarrative1,
			sNarrative2,
			sNarrative3,
			sNarrative4,
			sNarrative5,
			sNarrative6,
			sNarrative7,
			sNarrative8,
			sNarrative9 
		)
		SELECT
			TRX.u1_r_transn_key_date,TRX.u1_r_transn_key_no,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '1' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative1,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '2' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative2,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '3' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative3,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '4' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative4,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '5' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative5,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '6' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative6,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '7' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative7,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '8' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative8,
			SUBSTRING(STRING_AGG(CASE WHEN TRX.u1_r_lld_narr_lineno = '9' THEN u1_s_lld_narr ELSE NULL END,'') WITHIN GROUP(ORDER BY TRX.u1_n_lineno_lld_narr ASC),1,255) sNarrative9
		FROM rt.RPT_LS_u1_5_narrative TRX
		GROUP BY TRX.u1_r_transn_key_date,TRX.u1_r_transn_key_no

		-- calculate hashes
		TRUNCATE TABLE rt.RPT_policy_signings_hash

		INSERT INTO rt.RPT_policy_signings_hash
		SELECT SRC.transn_id, CONVERT(VARCHAR, B.HashValue,2) AS hash_value FROM
		(
			SELECT * FROM SSIS.vw_LLYDS_LKP_Signings
		) SRC 
		CROSS APPLY ( VALUES ( HASHBYTES('SHA1',(SELECT SRC.* FOR JSON PATH) ) ) ) B(HashValue) 

        BEGIN TRANSACTION 

			DECLARE @vs_print_message NVARCHAR(2000)= ''

			-- Trancate of the first run (with new transn_id field)
			IF EXISTS (SELECT TOP(1) * FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS WHERE transn_id IS NULL)
			BEGIN
				TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS
			END

			-- Delete
			UPDATE LLS
				SET 
					modify_datetime = GETDATE(),
					deleted = 1
			FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS LLS
				LEFT JOIN SSIS.vw_LLYDS_LKP_Signings SRC ON SRC.transn_id = LLS.transn_id
			WHERE SRC.transn_id IS NULL

			SET @v_rows_processed = ROWCOUNT_BIG()

			-- Update
			UPDATE LLS
				SET 
					SectionReference = SRC.SectionReference,
					SettlementCcy = SRC.SettlementCcy,
					ProcessMonth = SRC.ProcessMonth,
					Confirmed = SRC.Confirmed,
					RecordType = SRC.RecordType ,
					CategoryCode = SRC.CategoryCode ,
					CategoryQualifier = SRC.CategoryQualifier ,
					LPSONumber = SRC.LPSONumber ,
					LPSODate = SRC.LPSODate ,
					LPSOVersion = SRC.LPSOVersion ,
					SignedLinePCT = SRC.SignedLinePCT ,
					OrderPCT = SRC.OrderPCT ,
					Broker = SRC.Broker ,
					YearOfAccount = SRC.YearOfAccount ,
					TrustFund = SRC.TrustFund ,
					RCC = SRC.RCC ,
					FILCode2 = SRC.FILCode2 ,
					FILCode4 = SRC.FILCode4 ,
					OriginalCcy = SRC.OriginalCcy ,
					Amount100Percent = SRC.Amount100Percent ,
					ROE = SRC.ROE ,
					Discount = SRC.Discount ,
					AmountSyndNet = SRC.AmountSyndNet ,
					CatCode = SRC.CatCode ,
					SettlementDueDate = SRC.SettlementDueDate ,
					ActualPaymentDate = SRC.ActualPaymentDate ,
					Delinked = SRC.Delinked ,
					OriginalROE = SRC.OriginalROE,
					original_uw_ref = SRC.original_uw_ref,
					umr = SRC.umr,
					dti_code = SRC.dti_code,
					method_sett = SRC.method_sett,
					policynumber = SRC.policynumber,
					assured = SRC.assured,
					sNarrative1 = SRC.sNarrative1,
					sNarrative2 = SRC.sNarrative2,
					sNarrative3 = SRC.sNarrative3,
					sNarrative4 = SRC.sNarrative4,
					sNarrative5 = SRC.sNarrative5,
					sNarrative6 = SRC.sNarrative6,
					sNarrative7 = SRC.sNarrative7,
					sNarrative8 = SRC.sNarrative8,
					sNarrative9 = SRC.sNarrative9,
					HashValue = H.hash_value,
					modify_datetime = GETDATE(),
					deleted = 0 -- Clear if it was deleted
			FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS LLS
				INNER JOIN SRC_LLOYDS_DB.rt.RPT_policy_signings_hash H ON H.transn_id = LLS.transn_id AND H.hash_value <> LLS.HashValue COLLATE DATABASE_DEFAULT
				INNER JOIN SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_Signings SRC ON SRC.transn_id = LLS.transn_id

			SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
			
			-- Insert
				
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS
			(
				transn_id,
				SectionReference,
				SettlementCcy,
				ProcessMonth,
				Confirmed,
				RecordType,
				CategoryCode,
				CategoryQualifier,
				LPSONumber,
				LPSODate,
				LPSOVersion,
				SignedLinePCT,
				OrderPCT,
				Broker,
				YearOfAccount,
				TrustFund,
				RCC,
				FILCode2,
				FILCode4,
				OriginalCcy,
				Amount100Percent,
				ROE,
				Discount,
				AmountSyndNet,
				CatCode,
				SettlementDueDate,
				ActualPaymentDate,
				Delinked,
				OriginalROE,
				original_uw_ref,
				umr,
				dti_code,
				method_sett,
				policynumber,
				assured,
				sNarrative1,
				sNarrative2,
				sNarrative3,
				sNarrative4,
				sNarrative5,
				sNarrative6,
				sNarrative7,
				sNarrative8,
				sNarrative9,
				HashValue,
				deleted,
				modify_datetime
			)
			SELECT  
				SRC.transn_id,
				SRC.SectionReference,
				SRC.SettlementCcy,
				SRC.ProcessMonth,
				SRC.Confirmed,
				SRC.RecordType,
				SRC.CategoryCode,
				SRC.CategoryQualifier,
				SRC.LPSONumber,
				SRC.LPSODate,
				SRC.LPSOVersion,
				SRC.SignedLinePCT,
				SRC.OrderPCT,
				SRC.Broker,
				SRC.YearOfAccount,
				SRC.TrustFund,
				SRC.RCC,
				SRC.FILCode2,
				SRC.FILCode4,
				SRC.OriginalCcy,
				SRC.Amount100Percent,
				SRC.ROE,
				SRC.Discount,
				SRC.AmountSyndNet,
				SRC.CatCode,
				SRC.SettlementDueDate,
				SRC.ActualPaymentDate,
				SRC.Delinked,
				SRC.OriginalROE,
				SRC.original_uw_ref,
				SRC.umr,
				SRC.dti_code,
				SRC.method_sett,
				SRC.policynumber,
				SRC.assured,
				SRC.sNarrative1,
				SRC.sNarrative2,
				SRC.sNarrative3,
				SRC.sNarrative4,
				SRC.sNarrative5,
				SRC.sNarrative6,
				SRC.sNarrative7,
				SRC.sNarrative8,
				SRC.sNarrative9,
				H.hash_value, 
				0, 
				GETDATE() 
			FROM SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_Signings SRC
				INNER JOIN SRC_LLOYDS_DB.rt.RPT_policy_signings_hash H ON H.transn_id = SRC.transn_id
			WHERE SRC.transn_id IN
			(
				SELECT H.transn_id
				FROM SRC_LLOYDS_DB.rt.RPT_policy_signings_hash H
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS LLS ON H.transn_id = LLS.transn_id
				WHERE LLS.transn_id IS NULL 
			)
			
			SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()

			/*Avoid risk of duplication (looking at you [MAP_CONTRACT_EDW]) by applying as update*/
			UPDATE	lls
			SET		[Actuarial_LOB] = COALESCE(ape.Actuarial_LOB, mce.ActuarialLOB, lds.[Actuarial LOB_Code] COLLATE DATABASE_DEFAULT),
					[Lloyds_LOB_Name] = alob.[Lloyds Line Of Business_Name] COLLATE DATABASE_DEFAULT,
					[Lloyds_LOB_Code] = alob.[Lloyds Line Of Business_Code] COLLATE DATABASE_DEFAULT
			FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS lls
			LEFT JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ape ON ape.PLCY_NBR = lls.policynumber
			LEFT JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mce ON mce.SECTION_REFERENCE = lls.SectionReference
			LEFT JOIN [MDS].[mdm].[Lloyds_Dummy_Signings] lds ON lds.[name] COLLATE DATABASE_DEFAULT = SUBSTRING(lls.SectionReference, 1, LEN(lds.[name])) AND lds.[lloyds risk code_Code] COLLATE DATABASE_DEFAULT = RTRIM(lls.[RCC])
			LEFT JOIN [MDS].[mdm].[Actuarial_LOB] alob ON alob.[code] COLLATE DATABASE_DEFAULT = COALESCE(ape.[Actuarial_LOB], mce.[ActuarialLOB], lds.[Actuarial LOB_Code] COLLATE DATABASE_DEFAULT)

			/* End of Logic */
						
		/*Gather info for etl_controller*/
			
        -- SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        /*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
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
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


