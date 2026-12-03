-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_STG_EarnedPremium_Websure_Ceded_sap

CREATE     PROCEDURE [legacy].[usp_STG_EarnedPremium_Websure_Ceded_sap]
AS 
  DECLARE
	@vs_process_name			VARCHAR(100) , 
    @vn_last_processed_event_id BIGINT , 
    @vn_max_event_id			BIGINT , 
    @vdt_process_start_datetime DATETIME , 
    @vdt_process_end_datetime	DATETIME , 
    @vn_rows_processed			BIGINT , 
    @vdt_data_datetime			DATETIME , 
    @vs_user_message			VARCHAR(8000) , 
    @vn_error					INT , 
    @vn_error_severity			INT , 
    @vn_error_state				INT , 
    @vs_object_name				VARCHAR(50) , 
    @vdtCloseDate				DATETIME , 
    @vn_earnings_max_period		VARCHAR(10) , 
    @vdtProcessFromDate			DATETIME , 
    @vdtProcessToDate			DATETIME , 
    @vnEarnedBaseCheck			INT = 0, 
    @vnEarnedPremCheck			INT = 0, 
    @vnTransactionASLOBCheck	INT = 0, 
    @vnTransactionICPCheck		INT = 0, 
    @vsAuditBody				VARCHAR(4000)

  SET @vn_error				= 0
  SET @vs_process_name		= OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
  SET @vn_rows_processed	= 0
  SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

  BEGIN TRY

    BEGIN TRANSACTION 
					
	/***********************************
	Get current data date
	************************************/
	SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)

	DROP TABLE IF EXISTS #Parameters

	SELECT ProcessingDate = SYSDATETIME()
	INTO #Parameters

	-- get the period(s) available for processing
	DROP TABLE IF EXISTS #ProcessPeriod

	SELECT DISTINCT ges.AccountingPeriod
	INTO #ProcessPeriod
	FROM AW_STG.[sap].[websure_earnings_final] ges
	WHERE IsCeded = 1

	-- remove any Ceded entries from the period if it has been processed already
	DELETE geps
	FROM legacy.Websure_earned_premiums_sap		geps
							 
	INNER JOIN #ProcessPeriod	pp				ON pp.AccountingPeriod = geps.AccountingPeriod
	WHERE IsCeded = 1

	INSERT INTO legacy.Websure_earned_premiums_sap

	(			  [PolicySectionDetailCode]
				, [RIPolicySectionDetailCode]
				, [PolicyNumber]
				, [ParticipantCode]
				, [OriginalCurrencyCode]
				, [TransactionASLOB]
				, [TransactionBranchCode]
				, [TransactionBranchName]
				, [TransactionBranchGroup]
				, [TransactionInsurerCode]
				, [TransactionAssuredCode]
				, [TransactionLOBCode]
				, [TransactionICPFlag]
				, [TransactionICP]
				, [TransactionProdDeptCode]
				, [solvency_II_regulatory_key]
				, [AccountingPeriod]
				, [AccountingDate]
				, [AdjAccountPeriod]
				, [EarnedPremUSD]
				, [EarnedCededPremUSD]
				, [EarnedPremOrig]
				, [EarnedCededPremOrig]
				, [EarnedAcquisitionCostUSD]
				, [EarnedCededAcquisitionCostUSD]
				, [EarnedAcquisitionCostOrig]
				, [EarnedCededAcquisitionCostOrig]
				, [MBU]
				, [L01]
				, [L02]
				, [L03]
				, [L04]
				, [L05]
				, [L06]
				, [L07]
				, [L08]
				, [L09]
				, [L10]
				, [GD1]
				, [GD8]
				, [RPTCURR1_CD]
				, [EarnedPremRPTCURR1]
				, [EarnedAcquisitionCostRPTCURR1]
				, [EarnedCededPremRPTCURR1]
				, [EarnedCededAcquisitionCostRPTCURR1]
				, [RPTCURR2_CD]
				, [EarnedPremRPTCURR2]
				, [EarnedAcquisitionCostRPTCURR2]
				, [EarnedCededPremRPTCURR2]
				, [EarnedCededAcquisitionCostRPTCURR2]
				, [REINSDESIGNATIONCODE1] 
				, [REINSDESIGNATIONCODE2] 
				, [ORIGN_BRKR_CD]		
				, [TransactionREVCD]
				, [CreatedDate]
	)

    SELECT
		PolicySectionDetailCode , 
        RIPolicySectionDetailCode , 
        CAST(PolicyNumber AS VARCHAR(75))				AS PolicyNumber , 
        CAST(RTRIM(ParticipantNameCode) AS VARCHAR(25)) AS ParticipantCode , 
        CAST(OriginalCurrencyCode AS VARCHAR(10))		AS OriginalCurrencyCode , 
        TransactionASLOB , 
        TransactionBranchCode , 
        CAST(MAP_TRX_BRCH.TXN_BRCH_NAME AS VARCHAR(100)) COLLATE database_default AS TransactionBranchName , 
        BrchGrp.BranchGroup COLLATE database_default	AS TransactionBranchGroup , 
        TransactionInsurerCode , 
        TransactionAssuredCode , 
        CAST(TransactionLOBCode AS VARCHAR(30))			AS TransactionLOBCode , 
        TransactionICPFlag , 
        TransactionICP , 
        CAST(TXN_PROD_DEPT_CD AS VARCHAR(30))			AS TransactionProdDeptCode , 
        solvency_II_regulatory_key , 
        AccountingPeriod , 
        AccountingDate , 
        AccountingPeriod					AS AdjAccountPeriod , 
        SUM(EarnedPremUSD)					AS EarnedPremUSD , 
        SUM(EarnedCededPremUSD)				AS EarnedCededPremUSD , 
        SUM(EarnedPremOrig)					AS EarnedPremOrig , 
        SUM(EarnedCededPremOrig)			AS EarnedCededPremOrig , 
        SUM(EarnedAcquisitionCostUSD)		AS EarnedAcquisitionCostUSD , 
        SUM(EarnedCededAcquisitionCostUSD)	AS EarnedCededAcquisitionCostUSD , 
        SUM(EarnedAcquisitionCostOrig)		AS EarnedAcquisitionCostOrig , 
        SUM(EarnedCededAcquisitionCostOrig) AS EarnedCededAcquisitionCostOrig , 
        MBU , 
        L01 , 
        L02 , 
        L03 , 
        L04 , 
        L05 , 
        L06 , 
        L07 , 
        L08 , 
        L09 , 
        L10 , 
        GD1 , 
        GD8 , 
        RPTCURR1_CD , 
        SUM(EarnedPremRPTCURR1)					AS EarnedPremRPTCURR1 , 
        SUM(EarnedAcquisitionCostRPTCURR1)		AS EarnedAcquisitionCostRPTCURR1 , 
        SUM(EarnedCededPremRPTCURR1)			AS EarnedCededPremRPTCURR1 , 
        SUM(EarnedCededAcquisitionCostRPTCURR1) AS EarnedCededAcquisitionCostRPTCURR1 , 
        RPTCURR2_CD , 
        SUM(EarnedPremRPTCURR2)					AS EarnedPremRPTCURR2 , 
        SUM(EarnedAcquisitionCostRPTCURR2)		AS EarnedAcquisitionCostRPTCURR2 , 
        SUM(EarnedCededPremRPTCURR2)			AS EarnedCededPremRPTCURR2 , 
        SUM(EarnedCededAcquisitionCostRPTCURR2)	AS EarnedCededAcquisitionCostRPTCURR2, 
        REINSDESIGNATIONCODE1, 
        REINSDESIGNATIONCODE2, 
        ORIGN_BRKR_CD,
        TransactionREVCD,
		CreatedDate = prm.ProcessingDate
        
    FROM AW_STG.sap.websure_earnings_final		EP
	CROSS JOIN #Parameters						prm
     LEFT JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH		MAP_TRX_BRCH	ON ep.TransactionBranchCode COLLATE database_default = MAP_TRX_BRCH.TXN_BRCH_CD AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
     LEFT JOIN EDW_STAGING.dbo.tmp_Branches		BrchGrp			ON ep.TransactionBranchCode COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch
    
    WHERE ep.IsCeded = 1



    GROUP BY
		 PolicySectionDetailCode , 
         RIPolicySectionDetailCode , 
         PolicyNumber , 
         ParticipantNameCode , 
         OriginalCurrencyCode , 
         TransactionASLOB , 
         TransactionBranchCode , 
         MAP_TRX_BRCH.TXN_BRCH_NAME , 
         BrchGrp.BranchGroup , 
         TransactionInsurerCode , 
         TransactionAssuredCode , 
         TransactionLOBCode , 
         TransactionICPFlag , 
         TransactionICP , 
         TXN_PROD_DEPT_CD , 
         solvency_II_regulatory_key , 
         AccountingPeriod , 
         AccountingDate , 
         MBU , 
         L01 , 
         L02 , 
         L03 , 
         L04 , 
         L05 , 
         L06 , 
         L07 , 
         L08 , 
         L09 , 
         L10 , 
         GD1 , 
         GD8 , 
         RPTCURR1_CD , 
         RPTCURR2_CD , 
         REINSDESIGNATIONCODE1, 
         REINSDESIGNATIONCODE2, 
         ORIGN_BRKR_CD,
         TransactionREVCD,
		 prm.ProcessingDate

	SET @vn_rows_processed = @@ROWCOUNT

	/*Gather info for etl_controller*/			
   
	SET @vn_last_processed_event_id = SCOPE_IDENTITY()
	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
								   
        
	DECLARE @vsAccountingPeriod VARCHAR(10) = (SELECT MAX(AccountingPeriod) FROM #ProcessPeriod)
	SET @vs_user_message = 'Websure Ceded earnings for ' + @vsAccountingPeriod + ' has been loaded into legacy.Websure_earned_premiums_sap'
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

	COMMIT TRANSACTION 

												  
                     
	/*Update etl_controller:*/            
			
	EXEC etl.dbo.update_etl_controller 
		@ps_process_name			= @vs_process_name, 
		@pn_rows_processed			= @vn_rows_processed, 
		@pdt_data_datetime			= @vdt_data_datetime, 
		@pdt_process_start_datetime = @vdt_process_start_datetime, 
		@pdt_process_end_datetime	= @vdt_process_end_datetime, 
		@pn_error_number			= @vn_error,
		@ps_comment					= @vs_user_message, 
		@pn_max_processed_event_id	= @vn_max_event_id						
	  
					

  END TRY

  BEGIN CATCH
    
    IF @@TRANCOUNT > 0 
      BEGIN
        ROLLBACK TRANSACTION ;
      END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

    SET @vs_user_message = 'Error: Loading destination_table_name between '
      + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
      + CAST(@vn_max_event_id AS VARCHAR) + '.'

	/*Update etl_controller:*/
     EXEC etl.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name, 
			@pn_rows_processed			= @vn_rows_processed, 
			@pdt_process_start_datetime = @vdt_process_start_datetime, 
			@pdt_data_datetime			= @vdt_data_datetime, 
			@pdt_process_end_datetime	= @vdt_process_end_datetime, 
			@pn_error_number			= @vn_error,
			@ps_comment					= @vs_user_message, 
			@pn_max_processed_event_id	= @vn_max_event_id
      
	/*Log error in error_log table */
    EXEC etl.dbo.insert_error_log 
			@process_name	= @vs_process_name, 
			@object_name	= @vs_object_name, 
			@user_message	= @vs_user_message, 
			@status			= 0, 
			@remedy			= 'Contact EDW team'

	/*Raise error to SQL Agent*/
    SET @vs_user_message	= ERROR_MESSAGE() ;
    SET @vn_error_severity	= ERROR_SEVERITY() ;
    SET @vn_error_state		= ERROR_STATE() ;

							  

											
											   
										 

    RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

  END CATCH

