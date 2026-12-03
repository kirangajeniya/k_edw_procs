-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_northamerica_claim_transactions


--exec AW_STG.[actuarial].[usp_load_northamerica_claim_transactions]

CREATE PROCEDURE [actuarial].[usp_load_northamerica_claim_transactions]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_northamerica_claim_transactions
	*		Desc:	Loads policy fact table which is then pushed to shared services server.
	*		Tables:  
	*			actuarial.northamerica_claim_transactions
	*
	*		Date:		    Author:			       Description:
	*		----------	------------	     ---------------------------------------
  **  11/23/2015	Robert Mc Gonigle  Initial version.
  **                                 Add monthly task to populate and push
  **                                 new northamerica tables to shared services server.
  **                                 AccuRev 1802. INC0248599, CCB #5915.
  **  02/02/2016	Robert Mc Gonigle  Updates.
  **                                 AccuRev 1908. INC0263431, CCB #6257.
  **  06/08/2017	Robert Mc Gonigle  Include records with ActuarialLOB LIKE 'LlyBermuda%'.
	**	                               AccuRev #3606, Jira #: SD-2987, CCB #: 8727
	******************************************************************************/

	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @v_object_name VARCHAR(50),
        @v_date_time datetime = GETDATE()

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT @v_data_datetime = CAST(etlData AS DATETIME)
    FROM edw_staging.dbo.[_ETLControl]
    WHERE etlKey = 'Build_date'
    
    BEGIN TRY 

      -- **************************************
      -- northamerica Claims Ref Data
      -- **************************************

      TRUNCATE TABLE [AW_STG].[actuarial].northamerica_Claim_Transactions

INSERT INTO [AW_STG].[actuarial].[NorthAmerica_Claim_Transactions]
           ([ClaimMasterReference]
           ,[ActuarialLOB]
           ,[FinancialProductGroup]
           ,[Coverage]
           ,[ReserveGroup]
           ,[CededPolicyNumber]
           ,[CededPolicyCode]
           ,[CededPolicyName]
           ,[AWWFlag]
           ,[IssuingBranch]
           ,[AmountRetainedFlagName]
           ,[ClaimsEntryDate]
           ,[PostingDate]
           ,[ClaimsReportingDate]
           ,[ClaimTransactionDate]
           ,[ClaimTransactionASLOB]
           ,[ClaimTransactionICPFlag]
           ,[ClaimTransactionICP]
           ,[GrossLossALAEIncurredUSD]
           ,[CededLossALAEIncurredUSD]
           ,[NetLossALAEIncurredUSD]
           ,[GrossLossALAEPaidUSD]
           ,[CededLossALAEPaidUSD]
           ,[NetLossALAEPaidUSD]
           ,[GrossLossALAEReserveUSD]
           ,[CededLossALAEReserveUSD]
           ,[NetLossALAEReserveUSD]
           ,[GrossIndemnityPaidUSD]
           ,[NetIndemnityPaidUSD]
           ,[GrossIndemnityReserveUSD]
           ,[NetIndemnityReserveUSD]
           ,[ClaimIndemnityReserveFGUUSD]
           ,[GrossDefensePaidUSD]
           ,[NetDefensePaidUSD]
           ,[GrossDefenseReserveUSD]
           ,[NetDefenseReserveUSD]
           ,[ClaimDefenseReserveFGUUSD]
           ,[GrossALAEPaidUSD]
           ,[NetALAEPaidUSD]
           ,[GrossALAEReserveUSD]
           ,[NetALAEReserveUSD]
           ,[ClaimALAEReserveFGUUSD]
           ,[GrossLegalPaidUSD]
           ,[NetLegalPaidUSD]
           ,[GrossLegalReserveUSD]
           ,[NetLegalReserveUSD]
           ,[GrossLegalReserveFGUUSD]
           ,[GrossLitigationPaidUSD]
           ,[NetLitigationPaidUSD]
           ,[GrossLitigationReserveUSD]
           ,[NetLitigationReserveUSD]
           ,[GrossLitigationReserveFGUUSD]
           ,[GrossExpensePaidUSD]
           ,[NetExpensePaidUSD]
           ,[GrossExpenseReserveUSD]
           ,[NetExpenseReserveUSD]
           ,[GrossExpenseReserveFGUUSD]
           ,[GrossSalvagePaidUSD]
           ,[NetSalvagePaidUSD]
           ,[GrossSalvageReserveUSD]
           ,[NetSalvageReserveUSD]
           ,[ClaimSalvageReserveFGUUSD]
           ,[GrossSubrogationPaidUSD]
           ,[NetSubrogationPaidUSD]
           ,[GrossSubrogationReserveUSD]
           ,[NetSubrogationReserveUSD]
           ,[ClaimSubrogationReserveFGUUSD]
           ,[DefenseWithinDeductiblePaidUSD]
           ,[DefenseWithinDeductibleReserveUSD]
           ,[DefenseWithinDeductibleRecoveredUSD]
           ,[IndemnityWithinDeductiblePaidUSD]
           ,[IndemnityWithinDeductibleReserveUSD]
           ,[IndemnityWithinDeductibleRecoveredUSD]
           ,[LAERecoveredUSD]
           ,[IndemnityOtherRecoveredUSD])
    SELECT 
        mce.CLM_MSTR_REF AS ClaimMasterReference ,
        ACTUARIAL_LOB AS ActuarialLOB ,
        mce.FINPRODGRP AS FinancialProductGroup ,
        mce.DRG_COVERAGE AS Coverage ,
        rsc.RESERVEGROUP AS ReserveGroup ,
        mpr.PLCY_NBR AS CededPolicyNumber ,
        mpr.PLCY_CD AS CededPolicyCode ,
        mpr.PLCY_NAME AS CededPolicyName ,
        attp.AwwFlag AS AWWFlag ,
        CASE WHEN attp.MasterAffiliateFlag IN ( 'A', 'S' )
             THEN aff.AFFILIATE_BRANCH_NAME
             ELSE mpd.BRANCH_NAME
        END AS IssuingBranch ,
        arflag.AMOUNT_RETAINED_FLAG_NAME AS AmountRetainedFlagName ,
        mt_entry.K2PERIOD_OF_TIME AS ClaimsEntryDate ,
        mt_post.K2PERIOD_OF_TIME AS PostingDate ,
        mt_rpt.K2PERIOD_OF_TIME AS ClaimsReportingDate ,
        mt_txn.K2PERIOD_OF_TIME AS ClaimTransactionDate ,
        rsc.CLM_TXN_ASLOB AS ClaimTransactionASLOB ,
        rsc.TRANSACTIONICPFLAG AS ClaimTransactionICPFlag ,
        rsc.TRANSACTIONICP AS ClaimTransactionICP ,
        rsc.CLM_PD_USD + rsc.CLM_RES_USD AS GrossLossALAEIncurredUSD ,
        rsc.CLM_PD_RI_USD + rsc.CLM_RES_RI_USD AS CededLossALAEIncurredUSD ,
        rsc.CLM_PD_USD + rsc.CLM_RES_USD + rsc.CLM_PD_RI_USD
        + rsc.CLM_RES_RI_USD AS NetLossALAEIncurredUSD ,
        rsc.CLM_PD_USD AS GrossLossALAEPaidUSD ,
        rsc.CLM_PD_RI_USD AS CededLossALAEPaidUSD ,
        rsc.CLM_PD_USD + rsc.CLM_PD_RI_USD AS NetLossALAEPaidUSD ,
        rsc.CLM_RES_USD AS GrossLossALAEReserveUSD ,
        rsc.CLM_RES_RI_USD AS CededLossALAEReserveUSD ,
        rsc.CLM_RES_USD + rsc.CLM_RES_RI_USD AS NetLossALAEReserveUSD ,
        rsc.CLM_IND_PD_USD AS GrossIndemnityPaidUSD ,
        rsc.CLM_IND_PD_USD + rsc.CLM_IND_PD_RI_USD AS NetIndemnityPaidUSD ,
        rsc.CLM_IND_RES_USD AS GrossIndemnityReserveUSD ,
        rsc.CLM_IND_RES_USD + rsc.CLM_IND_RES_RI_USD AS NetIndemnityReserveUSD ,
        rsc.CLM_IND_RES_FGU_USD AS ClaimIndemnityReserveFGUUSD ,
        rsc.CLM_DEF_PD_USD AS GrossDefensePaidUSD ,
        rsc.CLM_DEF_PD_USD + rsc.CLM_DEF_PD_RI_USD AS NetDefensePaidUSD ,
        rsc.CLM_DEF_RES_USD AS GrossDefenseReserveUSD ,
        rsc.CLM_DEF_RES_USD + rsc.CLM_DEF_RES_RI_USD AS NetDefenseReserveUSD ,
        rsc.CLM_DEF_RES_FGU_USD AS ClaimDefenseReserveFGUUSD ,
        rsc.CLM_ALAE_PD_USD AS GrossALAEPaidUSD ,
        rsc.CLM_ALAE_PD_USD + rsc.CLM_ALAE_PD_RI_USD AS NetALAEPaidUSD ,
        rsc.CLM_ALAE_RES_USD AS GrossALAEReserveUSD ,
        rsc.CLM_ALAE_RES_USD + rsc.CLM_ALAE_RES_RI_USD AS NetALAEReserveUSD ,
        rsc.CLM_ALAE_RES_FGU_USD AS ClaimALAEReserveFGUUSD ,
        rsc.CLM_LEG_PD_USD AS GrossLegalPaidUSD ,
        rsc.CLM_LEG_PD_USD + rsc.CLM_LEG_PD_RI_USD AS NetLegalPaidUSD ,
        rsc.CLM_LEG_RES_USD AS GrossLegalReserveUSD ,
        rsc.CLM_LEG_RES_USD + rsc.CLM_LEG_RES_RI_USD AS NetLegalReserveUSD ,
        rsc.CLM_LEG_RES_FGU_USD AS GrossLegalReserveFGUUSD ,
        rsc.CLM_LIT_PD_USD AS GrossLitigationPaidUSD ,
        rsc.CLM_LIT_PD_USD + rsc.CLM_LIT_PD_RI_USD AS NetLitigationPaidUSD ,
        rsc.CLM_LIT_RES_USD AS GrossLitigationReserveUSD ,
        rsc.CLM_LIT_RES_USD + rsc.CLM_LIT_RES_RI_USD AS NetLitigationReserveUSD ,
        rsc.CLM_LIT_RES_FGU_USD AS GrossLitigationReserveFGUUSD ,
        rsc.CLM_EXP_PD_USD AS GrossExpensePaidUSD ,
        rsc.CLM_EXP_PD_USD + rsc.CLM_EXP_PD_RI_USD AS NetExpensePaidUSD ,
        rsc.CLM_EXP_RES_USD AS GrossExpenseReserveUSD ,
        rsc.CLM_EXP_RES_USD + rsc.CLM_EXP_RES_RI_USD AS NetExpenseReserveUSD ,
        rsc.CLM_EXP_RES_FGU_USD AS GrossExpenseReserveFGUUSD ,
        rsc.CLM_SAL_PD_USD AS GrossSalvagePaidUSD ,
        rsc.CLM_SAL_PD_USD + rsc.CLM_SAL_PD_RI_USD AS NetSalvagePaidUSD ,
        rsc.CLM_SAL_RES_USD AS GrossSalvageReserveUSD ,
        rsc.CLM_SAL_RES_USD + rsc.CLM_SAL_RES_RI_USD AS NetSalvageReserveUSD ,
        rsc.CLM_SAL_RES_FGU_USD AS ClaimSalvageReserveFGUUSD ,
        rsc.CLM_SUB_PD_USD AS GrossSubrogationPaidUSD ,
        rsc.CLM_SUB_PD_USD + rsc.CLM_SUB_PD_RI_USD AS NetSubrogationPaidUSD ,
        rsc.CLM_SUB_RES_USD AS GrossSubrogationReserveUSD ,
        rsc.CLM_SUB_RES_USD + rsc.CLM_SUB_RES_RI_USD AS NetSubrogationReserveUSD ,
        rsc.CLM_SUB_RES_FGU_USD AS ClaimSubrogationReserveFGUUSD ,
        rsc.DEF_DED_PD AS DefenseWithinDeductiblePaidUSD ,
        rsc.DEF_DED_RES AS DefenseWithinDeductibleReserveUSD ,
        rsc.DEF_DED_RECOVERED AS DefenseWithinDeductibleRecoveredUSD ,
        rsc.IND_DED_PD AS IndemnityWithinDeductiblePaidUSD ,
        rsc.IND_DED_RES AS IndemnityWithinDeductibleReserveUSD ,
        rsc.IND_DED_RECOVERED AS IndemnityWithinDeductibleRecoveredUSD ,
        rsc.LAE_RECOVERED AS LAERecoveredUSD ,
        rsc.IND_OTHER_RECOVERED AS IndemnityOtherRecoveredUSD
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsc
        INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW mce ON rsc.CLM_SECT_OID = mce.BE_ID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rsc.DIRECT_MSTR_PLCY_OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI mpr ON mpr.BE_ID = rsc.CEDED_MSTR_PLCY_OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON sd.BE_ID = mpd.BE_ID
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
        LEFT OUTER JOIN EDW_PREPROD..ATT_PLCY_AFFILIATE_EDW aff ON aff.PLCY_NBR = mpd.PLCY_NBR
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mt_entry ON mt_entry.BE_ID = rsc.ENTRY_DATE_DAY__OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mt_rpt ON mt_rpt.BE_ID = rsc.REPORTING_DAY__OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mt_post ON mt_post.BE_ID = rsc.POSTING_DAY__OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mt_txn ON mt_txn.BE_ID = rsc.TRANSACTION_DATE_DAY__OID
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_AMOUNT_RETAINED_FLAG arflag ON arflag.BE_ID = rsc.AMOUNT_RETAINED_FLAG_OID
                                                              AND arflag.END_DATE = '12/31/9999'
WHERE   ( ( attp.POLICY_SOURCE = 'DRAGON' )
--)
          OR ( attp.POLICY_SOURCE = 'GENIUS'
               AND ( attp.ACTUARIAL_LOB LIKE 'US%'
                     OR attp.ACTUARIAL_LOB LIKE 'Bermuda%'
                     OR attp.ACTUARIAL_LOB LIKE 'BDA/SWI%'
                     OR attp.ACTUARIAL_LOB LIKE 'LlyBermuda%'
                   )
             )
          OR ( attp.AwwFlag = 'Y'
               AND mpd.BRCH_GRP_NAME IN ( 'Bermuda', 'USA' )
             )
        );

        					
		    /*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						

    END TRY

    BEGIN CATCH
        

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading fact table dbo.northamerica_claims for northamerica Reporting'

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
            @status = 0, @remedy = 'Contact EDW team.'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	


