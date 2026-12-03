-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_openbox


/*
EXEC [dbo].[usp_load_rs_direct_claim_openbox]
SELECT TOP 10 * FROM WHSUSR.RS_DIRECT_CLAIM_IN

SELECT TOP 10 * FROM INSIGHT.dbo.accounting_periods

SELECT source_key, accounting_period_date, COUNT(*)
FROM WHSUSR.RS_DIRECT_CLAIM_IN
GROUP BY source_key, accounting_period_date
ORDER BY source_key, accounting_period_date
*/

CREATE PROCEDURE [dbo].[usp_load_rs_direct_claim_openbox]

/**********************************************************************************************************
**     Name:    usp_load_rs_direct_claim_openbox
**     Desc:    Populates EDW_PREPROD.whsusr.rs_direct_claim with LLOYDS AND TIRS data.
**     Tables:  
** 				EDW_PREPROD.whsusr.rs_direct_claim
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		02/03/2011	Emil Pinkhasov  Initial Version 
**		08/24/2011	Rohit Motiani	Modified logic to force USD Paid Amount=Settlement Amount for 
									Settlement currency=USD
**		09/15/2011	Rohit Motiani	Modified logic to change movement type=ALA for Fees based
**		01/24/2014	Kevin Broderick Added update statement to set RS_DIRECT_CLAIM field REINSDESIGNATIONCODE2
**		09/02/2015  Robert Mc Gonigle  This proc was formerly SRC_LLOYDS_DB.ssis.usp_LLYDS_RS_Direct_Claim.
**                                   Renamed it and moved it to edw_preprod to be consistent with similar procs.
**                                   Updated to take advantage of partitioning of edw_preprod.whsusr.rs_direct_claim.
**                                   AccuRev #1658. INC0229633, CCB #5552.
**		07/05/2016	Kevin Broderick Added insert for LAE_Recovered reversals and corrections to be removed after month end July 2016
--		05/15/2017	Gray Eastaugh	Changed the delete from IN table logic to use source key
**		09/20/2021  Robert Mc Gonigle  Updated to populate subrogation fields.
**		05/20/2022  Pavan Modem     Loss Fund updates to RS Claim 
--    2022-07-26  ststeedman      SD-186301 Removed update to TRANSACTION_DATE_DAY__OID
--    2022-08-08  ststeedman      SD-186301 Updated to TRANSACTION_DATE_DAY__OID to be_id from DAY_CODE
--    2023-09-05  Tom Pickrell    Update to load transactions from RS_DIRECT_CLAIM_reconciliation table using current partition date
*********************************************************************************************************/

AS

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION;

        DECLARE @vdt_partition_date DATETIME;
		DECLARE @vst_LLF_BEID VARCHAR(10);
		DECLARE @vst_ENTRY_DATE_DAY__OID VARCHAR(10) ;  -- ENTRY_DATE_DAY__OID

        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

        SELECT @vst_LLF_BEID=[BE_ID]
		FROM [EDW_PREPROD].[dbo].[ATT_CLAIM_MVMT_TYPE_2]
		where end_date = '12/31/9999' and [CLM_MVMT_TYP2_CD] = 'LLF'


		select @vst_ENTRY_DATE_DAY__OID  =  BE_ID from EDW_PREPROD.dbo.MAP_TIME time 
			where K2PERIOD_oF_TIME = '2022/05/25'


		DELETE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN  WHERE source_key=1 and isnull(is_procede,0)=0 -- Openbox


        --Create a temporary table with all the external keys and accounting_period_key and their ranks.
        IF EXISTS (SELECT *  
               FROM   TEMPDB.DBO.SYSOBJECTS  
               WHERE  ID = OBJECT_ID('tempdb.dbo.#ClaimTransactions'))  
         DROP TABLE #ClaimTransactions  
            
        SELECT RANK() OVER ( PARTITION BY ct.external_key ORDER BY ct.insert_datetime ASC ) AS rnk ,
               ct.external_key ,
               ct.insert_datetime ,
               ct.movement_date ,
               ct.accounting_period_key,
               ap1.accounting_period_date
        INTO #ClaimTransactions
        FROM Insight.mapping.claim_transactions ct
        JOIN Insight.dbo.accounting_periods ap1 ON ap1.accounting_period_key = ct.accounting_period_key
        --WHERE ap1.accounting_period_date >= @vdt_partition_date

        DELETE FROM #ClaimTransactions
        WHERE rnk != 1

        --*********************************
        -- Direct Claim Transactions
        --*********************************
        -- Indemnity
        INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
        (
          DIRECT_MSTR_PLCY_OID, 
          CEDED_MSTR_PLCY_OID, 
          CLAIM_MVMT_TYPE_2_OID, 
          CLM_SECT_OID, 
          CLM_PAID_FROM_DAY__OID, 
          CLM_PAID_TO_DAY__OID, 
          ENTRY_DATE_DAY__OID, 
          FGU_AMOUNT_OID, 
          GGN_OUTSTANDING_TYPE_OID, 
          ORIG_ORIG_CURR_OID, 
          OUTSTANDING_PAYMENT_OID, 
          RI_ATTACHMENT_SEQUENCE_OI, 
          PAYMENT_DAY__OID, 
          PAYEE_OID, 
          PART_OID,
          OS_STATUS_OID, 
          POSTING_DAY__OID, 
          REPORTING_DAY__OID, 
          TRANSACTION_DATE_DAY__OID, 
          AUTH_STATUS_OID, 
          CLM_USR_OID, 
          AMOUNT_RETAINED_FLAG_OID, 
          CLAIM_PAYMENT_AUTH_OID, 
          TRANSACTION_REFERENCE, 
          TRANSACTION_DATE, 
          PAYMENT_AUTH_DATE, 
          PAYMENT_AUTH_TIME, 
          CLM_TXN_ASLOB, 
          STATSHEADERSEQ, 
          STATSSECTIONSEQ, 
          CLM_TXN_HDR, 
          CLM_TXN_AMT, 
          CLAIMTRANSACTIONFXRATE, 
          TRANSACTIONICPFLAG, 
          TRANSACTIONICP, 
          CLM_INC_TOT_USD, 
          CLM_IND_PD_RI_ORIG, 
          CLM_IND_RES_FGU_ORIG, 
          CLM_IND_RES_RI_USD, 
          CLM_PD_RI_ORIG, 
          CLM_PD_RI_USD, 
          CLM_PD_RI_SETT,
          CLM_PD_USD, 
          CLM_RES_FGU_ORIG, 
          CLM_RES_FGU_USD, 
          CLM_IND_PD_ORIG, 
          CLM_IND_PD_RI_USD, 
          CLM_IND_RES_FGU_USD, 
          CLM_IND_RES_ORIG,
          CLM_IND_RES_RI_ORIG, 
          CLM_RES_RI_ORIG,
          CLM_RES_RI_USD,
          CLM_RES_ORIG, 
          CLM_IND_RES_USD, 
          CLM_PD_GR_USD,
          CLM_PD_GR_ORIG, 
          CLM_PD_ORIG,
          CLM_PD_SETT, 
          CLM_SAL_RES_USD, 
          CLM_SUB_PD_ORIG,
          CLM_SUB_PD_RI_ORIG,
          CLM_EXP_PD_RI_USD, 
          CLM_EXP_PD_RI_ORIG, 
          CLM_EXP_PD_ORIG, 
          CLM_EXP_PD_USD, 
          CLM_INC_TOT_ORIG, 
          CLM_INC_TOT_RI_ORIG, 
          CLM_INC_TOT_RI_USD, 
          CLM_IND_PD_USD, 
          CLM_SUB_PD_RI_USD, 
          CLM_SAL_PD_ORIG, 
          CLM_LEG_RES_FGU_ORIG,
          CLM_LEG_RES_FGU_USD,
          CLM_LEG_RES_ORIG,
          CLM_ALAE_PD_RI_USD,
          CLM_ALAE_PD_USD, 
          CLM_ALAE_RES_FGU_ORIG,
          CLM_EXP_RES_FGU_ORIG, 
          CLM_EXP_RES_FGU_USD, 
          CLM_EXP_RES_ORIG, 
          CLM_SUB_RES_RI_ORIG, 
          CLM_LEG_RES_RI_ORIG,
          CLM_LEG_RES_RI_USD, 
          CLM_EXP_RES_RI_ORIG, 
          CLM_EXP_RES_RI_USD,
          CLM_EXP_RES_USD, 
          CLM_LEG_PD_ORIG, 
          CLM_LEG_PD_RI_ORIG, 
          CLM_LEG_RES_USD, 
          CLM_LEG_PD_RI_USD, 
          CLM_LIT_PD_ORIG, 
          CLM_LEG_PD_USD, 
          CLM_LIT_PD_RI_ORIG, 
          CLM_LIT_PD_RI_USD, 
          CLM_LIT_PD_USD, 
          CLM_LIT_RES_FGU_ORIG,
          CLM_LIT_RES_FGU_USD,
          CLM_LIT_RES_ORIG,
          CLM_LIT_RES_RI_ORIG,
          CLM_SAL_PD_RI_ORIG, 
          CLM_SAL_PD_USD, 
          CLM_SAL_RES_FGU_ORIG,
          CLM_SAL_RES_FGU_USD,
          CLM_SAL_RES_RI_ORIG, 
          CLM_SAL_RES_RI_USD, 
          MVMT_AMT_USD,       --
          CLM_LIT_RES_RI_USD, 
          CLM_LIT_RES_USD, 
          CLM_SUB_PD_USD, 
          CLM_SUB_RES_FGU_USD, 
          CLM_DEF_RES_USD, 
          CLM_ALAE_RES_FGU_USD,
          CLM_ALAE_RES_ORIG,
          CLM_ALAE_RES_RI_ORIG,
          CLM_SUB_RES_ORIG,
          CLM_INC_TOT_GRS_ORIG, 
          CLM_INC_TOT_GRS_USD, 
          CLM_ALAE_RES_RI_USD,
          CLM_SUB_RES_RI_USD,
          CLM_ALAE_RES_USD, 
          CLM_SUB_RES_USD, 
          CLM_DEF_PD_ORIG, 
          MVMT_AMT, 
          MVMT_AMT_SETT,
          CLM_DEF_PD_RI_ORIG,
          CLM_DEF_PD_RI_USD, 
          CLM_DEF_PD_USD, 
          CLM_DEF_RES_FGU_ORIG,
          CLM_DEF_RES_FGU_USD, 
          CLM_DEF_RES_ORIG, 
          CLM_SUB_RES_FGU_ORIG,
          CLM_DEF_RES_RI_ORIG,
          CLM_DEF_RES_RI_USD, 
          TRN_AMT, 
          CLM_RES_USD,
          TRAN_AMT_USD, 
          CLM_SAL_PD_RI_USD, 
          CLM_SAL_RES_ORIG, 
          CLM_ALAE_PD_ORIG,
          CLM_ALAE_PD_RI_ORIG,
          DEF_DED_PD,
          IND_DED_PD,
          DEF_DED_RES,
          IND_DED_RES,
          IND_DED_RECOVERED,
          DEF_DED_RECOVERED,
          LAE_RECOVERED,
		  LAE_RECOVERED_ORIG,
          IND_OTHER_RECOVERED,
          TRANSACTION_INS_CD,
          FINPRODGROUP,
          RESERVEGROUP,
          COVERAGE,
          INVOICE_NUMBER,
          MEDICAL_1099,			 
          ATTORNEY_1099,			
          CLAIMANT_OTHER_INCOME_1099,
          PAYMENTMETHOD,
          BANK_ACCT_DESC,
          dSettROE,
          SettCurrCode,
          dSignedLinePC,
          lClaimMovementKey,
          accounting_period_date,
				  source_key,
          is_procede
          )
        SELECT 
          CAST(SD.SectionDetailCode AS VARCHAR(20)) AS DIRECT_MSTR_PLCY_OID, --Direct_Master_Policy
        		
        	
          '9033237' AS CEDED_MSTR_PLCY_OID ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '614226' -- PAYMENT--associated with IND
                          WHEN '16' THEN '614230' -- SALVAGE RECOVERY
                          WHEN '17' THEN '614234' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '614234' -- RECOVERY
                          WHEN '10' THEN '614226' -- RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '614226' -- INITIAL RESERVE	                
          END AS CLAIM_MVMT_TYPE_2_OID,
        	
          CONVERT(VARCHAR(20),'LCLS'+ CONVERT(VARCHAR,CS.lClaimSectionKey)) AS CLM_SECT_OID,
        	
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS CLM_PAID_FROM_DAY__OID ,
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS CLM_PAID_TO_DAY__OID  ,
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID ,

          CAST('508664' AS VARCHAR(10)) AS FGU_AMOUNT_OID  ,--Uncoded
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '7203509' -- PAYMENT
                          WHEN '16' THEN '7203509' -- SALVAGE RECOVERY
                          WHEN '17' THEN '7203509' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '7203509' -- RECOVERY
                          WHEN '10' THEN '508685' --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '508685' --  INITIAL RESERVE	                
          END AS GGN_OUTSTANDING_TYPE_OID,
          CAST(curr.BE_ID AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID  ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '508678' -- PAYMENT
                          WHEN '16' THEN '508678' -- SALVAGE RECOVERY
                          WHEN '17' THEN '508678' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '508678' -- RECOVERY
                          WHEN '10' THEN '508671' -- RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '508671' -- INITIAL RESERVE	                
          END AS OUTSTANDING_PAYMENT_OID,
          CAST('508699' AS VARCHAR(10)) AS RI_ATTACHMENT_SEQUENCE_OI  ,	
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS PAYMENT_DAY__OID ,
          CAST('LR'+ convert(VARCHAR(14), CM.lPayeeContactKey) AS VARCHAR(10)) AS PAYEE_OID  ,
          CAST('7061534' AS VARCHAR(50))  AS PART_OID, --Uncoded
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '7203529' -- PAYMENT
                          WHEN '16' THEN '7203529' -- SALVAGE RECOVERY
                          WHEN '17' THEN '7203529' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '7203529' -- RECOVERY
                          WHEN '10' THEN '7203533' --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '7203533' --  INITIAL RESERVE	                
          END AS 	OS_STATUS_OID,	
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS POSTING_DAY__OID  ,
        	
          CASE WHEN cm.dtMovementDate > '2014-03-15' THEN 
          CAST(RIGHT(CONVERT(VARCHAR,d.new_transaction_date,101),4) + 'M' + LEFT(CONVERT(VARCHAR,d.new_transaction_date,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,d.new_transaction_date,101),4,2) AS VARCHAR(10)) 
          ELSE CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) 
          END AS REPORTING_DAY__OID  ,
        	
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID  ,	
          CAST('7203567' AS VARCHAR(10)) AS AUTH_STATUS_OID ,	
          CAST('7203604' AS VARCHAR(10)) AS CLM_USR_OID  ,
          CAST('28598837' AS VARCHAR(10)) AS AMOUNT_RETAINED_FLAG_OID  ,
          CAST('48014236' AS VARCHAR(10)) AS CLAIM_PAYMENT_AUTH_OID  ,
          CAST(cm.sMovementReference AS VARCHAR(255)) AS TRANSACTION_REFERENCE ,
          CAST(cm.dtMovementDate AS DATETIME) AS TRANSACTION_DATE  ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST(cm.dtMovementDate AS DATETIME ) -- PAYMENT
                          WHEN '16' THEN CAST(cm.dtMovementDate AS DATETIME ) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST(cm.dtMovementDate AS DATETIME ) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST(cm.dtMovementDate AS DATETIME ) -- RECOVERY
                          WHEN '10' THEN CAST('01/01/1900' AS DATETIME ) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST('01/01/1900' AS DATETIME ) --  INITIAL RESERVE	                
          END AS 	PAYMENT_AUTH_DATE,		
          CAST('00:00:00' AS VARCHAR(255)) AS PAYMENT_AUTH_TIME ,
          '0' AS CLM_TXN_ASLOB,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST(null AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST(null AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	STATSHEADERSEQ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST(null AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST(null AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	STATSSECTIONSEQ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	CLM_TXN_HDR,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	CLM_TXN_AMT,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- PAYMENT
                          WHEN '16' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- RECOVERY
                          WHEN '10' THEN CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)) --  INITIAL RESERVE	                
          END AS 	CLAIMTRANSACTIONFXRATE,			
          CAST('-9999' AS VARCHAR(255)) AS TRANSACTIONICPFLAG  , -- fill out FROM ATT_PLCY_LLYDS.ICP_FLAG?
          CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),''),''))=0 THEN '0.00' ELSE CAST('' AS DECIMAL(18, 5)) END  AS TRANSACTIONICP, -- fill out FROM ATT_PLCY_LLYDS.ICP?
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_PD_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_FGU_ORIG,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_RI_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_RI_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_RI_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_RI_SETT,
          CAST(CASE cm.dSettROE WHEN 1.00 THEN cm.dPaidThisTimeSettShare ELSE cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig END AS DECIMAL(20, 2))  AS CLM_PD_USD,-- fill out for both indemnity AND fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_FGU_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_FGU_USD,
          CAST(cm.dPaidThisTimeOrigShare AS DECIMAL(20, 2))  AS CLM_IND_PD_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_PD_RI_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_FGU_USD,
          CAST((cm.dTotalReserveMovementOrigShare ) AS DECIMAL(20, 2)) AS CLM_IND_RES_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_RI_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_RI_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_RI_USD,
          CAST((cm.dTotalReserveMovementOrigShare )  AS DECIMAL(20, 2)) AS CLM_RES_ORIG,-- fill out for both indemnity AND fee
          movement_USD AS CLM_IND_RES_USD,
            CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_GR_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_GR_ORIG ,
          CAST((cm.dPaidThisTimeOrigShare ) AS DECIMAL(20, 2))  AS CLM_PD_ORIG,
          CAST((cm.dPaidThisTimeSettShare ) AS DECIMAL(20, 2))  AS CLM_PD_SETT,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_USD ,
          --Subrogation
          CASE CM.lPaymentTypeKey
                    WHEN '16' THEN CAST((cm.dPaidThisTimeOrigShare ) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                    WHEN '15' THEN CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2)) -- RECOVERY
                    WHEN '17' THEN CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	    
          END AS CLM_SUB_PD_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_PD_RI_ORIG  ,
          -- fee		
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_RI_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_RI_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_USD , 
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_RI_USD ,
          CAST(CASE cm.dSettROE WHEN 1.00 THEN cm.dPaidThisTimeSettShare ELSE cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig END AS DECIMAL(20, 2))  AS CLM_IND_PD_USD,-- fill out for both indemnity AND fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_PD_RI_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_FGU_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_FGU_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_ORIG ,	
          -- Fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_PD_RI_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_PD_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_RES_FGU_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_FGU_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_FGU_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_RI_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_RI_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_RI_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_RI_USD  ,
          -- Fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_RI_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_RI_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_FGU_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_FGU_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_RI_ORIG,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_RI_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_FGU_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_FGU_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_RI_USD ,
          movement_USD AS MVMT_AMT_USD  ,
          CAST(0  AS DECIMAL(20, 2)) AS CLM_LIT_RES_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_USD  ,		
          --Subrogation
          CASE CM.lPaymentTypeKey
                    WHEN '16' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                    WHEN '15' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2)) -- RECOVERY
                    WHEN '17' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	                
          END AS CLM_SUB_PD_USD  ,
          CAST(0  AS DECIMAL(20, 2)) AS CLM_SUB_RES_FGU_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_USD  ,	
          CAST(0 AS DECIMAL(20, 2))  AS CLM_ALAE_RES_FGU_USD ,
          -- fee	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_RES_ORIG ,	
          CAST(0  AS DECIMAL(20, 2)) AS CLM_ALAE_RES_RI_ORIG ,	
          --Subrogation
          CASE CM.lPaymentTypeKey
                    WHEN '16' THEN CAST((cm.dTotalReserveMovementOrigShare ) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                    WHEN '15' THEN CAST((cm.dTotalReserveMovementOrigShare) AS DECIMAL(20, 2)) -- RECOVERY
                    WHEN '17' THEN CAST((cm.dTotalReserveMovementOrigShare) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	  
          END AS CLM_SUB_RES_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_GRS_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_GRS_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_RES_RI_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_RI_USD  ,
          -- fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_RES_USD  ,
          --Subrogation
          CASE CM.lPaymentTypeKey
                    WHEN '16' THEN CAST((movement_USD ) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                    WHEN '15' THEN CAST((movement_USD) AS DECIMAL(20, 2)) -- RECOVERY
                    WHEN '17' THEN CAST((movement_USD) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	    
          END AS CLM_SUB_RES_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_ORIG  ,
          CAST((cm.dTotalReserveMovementOrigShare) AS DECIMAL(20, 2)) AS MVMT_AMT  ,
          CAST((cm.dTotalReserveMovementSettShare) AS DECIMAL(20, 2)) AS MVMT_AMT_SETT  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_RI_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_FGU_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_FGU_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_FGU_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_RI_USD  ,
          CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2))  AS TRN_AMT,
          movement_USD AS CLM_RES_USD  ,-- fill out for both indemnity AND fee
          CAST(CASE cm.dSettROE WHEN 1.00 THEN cm.dPaidThisTimeSettShare ELSE cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig END AS DECIMAL(20, 2))  AS TRAN_AMT_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_RI_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_ORIG  ,
          -- fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_PD_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_PD_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS DEF_DED_PD  ,
          CAST(0 AS DECIMAL(20, 2)) AS IND_DED_PD  ,
          CAST(0 AS DECIMAL(20, 2)) AS DEF_DED_RES  ,
          CAST(0 AS DECIMAL(20, 2)) AS IND_DED_RES  ,
          CAST(0 AS DECIMAL(20, 2)) AS IND_DED_RECOVERED  ,
          CAST(0 AS DECIMAL(20, 2)) AS DEF_DED_RECOVERED  ,
          -- fee
          CASE CM.lPaymentTypeKey
        	                
                          WHEN '16' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                          WHEN '15' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2)) -- RECOVERY
                          WHEN '17' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	                
            END 	AS LAE_RECOVERED  ,
		  CASE CM.lPaymentTypeKey
        	                
                          WHEN '16' THEN CAST((cm.dPaidThisTimeOrigShare ) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                          WHEN '15' THEN CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2)) -- RECOVERY
                          WHEN '17' THEN CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	                
            END 	AS LAE_RECOVERED_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) 
        AS IND_OTHER_RECOVERED  ,
        	
          CAST('48071511' AS VARCHAR(50)) AS TRANSACTION_INS_CD,
          CAST('7085464' AS VARCHAR(50)) AS FINPRODGROUP,  --ATT_PROD_GRP	
          CAST('7085464' AS VARCHAR(50)) AS RESERVEGROUP,  --ATT_PROD_GRP	
          '' AS COVERAGE,
          'LCLM' + CAST(CM.lClaimMovementKey AS VARCHAR(35)) AS INVOICE_NUMBER,
          CAST('' AS VARCHAR(2))	AS MEDICAL_1099,
          CAST('' AS VARCHAR(2))	AS ATTORNEY_1099,
          CAST('' AS VARCHAR(2)) AS CLAIMANT_OTHER_INCOME_1099,
          CAST('11826249' AS VARCHAR(25)) AS PAYMENTMETHOD, -- Uncoded
            'Uncoded' AS BANK_ACCT_DESC,
            CAST(cm.dSettROE AS numeric(18,8)) AS dSettROE,
            CAST(cur.SCCY AS VARCHAR(3)) AS SettCurrCode,
          CAST(0 AS numeric(18,8)) AS dSignedLinePC,
          cm.lClaimMovementKey AS lClaimMovementKey,
          icm.accounting_period_date AS accounting_period_date,
          1 AS source_key,  -- openbox
          0 AS is_procede
        FROM
          SRC_LLOYDS_DB.dbo.ClaimMovement CM
          INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS 
          ON cs.lClaimSectionKey = cm.lClaimSectionKey
          --accounting_period_date JOIN
          INNER JOIN #ClaimTransactions icm ON
          cm.lClaimMovementKey = icm.External_Key
          --INNER JOIN INSIGHT.dbo.accounting_periods ap ON
          --ap.accounting_period_key = icm.accounting_period_key
          INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
          ON CS.lPolicySectionKey=PS.lPolicySectionKey 
          LEFT JOIN SRC_LLOYDS_DB..policy pol ON ps.lPolicyKey = pol.lPolicyKey 
          INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD  -- to identify only "direct claims" using this table
          ON SD.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey
          INNER JOIN SRC_LLOYDS_DB.dbo.TRANSACTIONTYPE tr 
          ON tr.lTransactionTypeKey = CM.lTransactionTypeKey 
          INNER JOIN SRC_LLOYDS_DB.dbo.Currency c 
          ON c.LCURRENCYKEY = cm.lPaidCcyOrigKey
          --INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY curr 
          --ON curr.OLD_ORIG_CURR_CD collate database_default = c.SCCY AND curr.END_DATE ='12/31/9999' 
		  INNER JOIN EDW_PREPROD.dbo.vw_MAP_ORIGINAL_CURRENCY curr
		  ON curr.ISO_CODE = c.SCCY COLLATE DATABASE_DEFAULT

          INNER JOIN SRC_LLOYDS_DB.dbo.PaymentType pt
            ON pt.lPaymentTypeKey = cm.lPaymentTypeKey
            INNER JOIN SRC_LLOYDS_DB.dbo.Currency cur 
          ON cur.LCURRENCYKEY = cm.lSettCcyKey
          CROSS APPLY aw_stg.dbo.get_transaction_date(cm.dtMovementDate, isnull(pol.dtPeriodFrom,cm.dtMovementDate)) d
          WHERE cm.lTransactionTypeKey = 15       --Indemnity 
          AND icm.accounting_period_date >= @vdt_partition_date
           
        -- FEE
        INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
        (
          DIRECT_MSTR_PLCY_OID, 
          CEDED_MSTR_PLCY_OID, 
          CLAIM_MVMT_TYPE_2_OID, 
          CLM_SECT_OID, 
          CLM_PAID_FROM_DAY__OID, 
          CLM_PAID_TO_DAY__OID, 
          ENTRY_DATE_DAY__OID, 
          FGU_AMOUNT_OID, 
          GGN_OUTSTANDING_TYPE_OID, 
          ORIG_ORIG_CURR_OID, 
          OUTSTANDING_PAYMENT_OID, 
          RI_ATTACHMENT_SEQUENCE_OI, 
          PAYMENT_DAY__OID, 
          PAYEE_OID, 
          PART_OID,
          OS_STATUS_OID, 
          POSTING_DAY__OID, 
          REPORTING_DAY__OID, 
          TRANSACTION_DATE_DAY__OID, 
          AUTH_STATUS_OID, 
          CLM_USR_OID, 
          AMOUNT_RETAINED_FLAG_OID, 
          CLAIM_PAYMENT_AUTH_OID, 
          TRANSACTION_REFERENCE, 
          TRANSACTION_DATE, 
          PAYMENT_AUTH_DATE, 
          PAYMENT_AUTH_TIME, 
          CLM_TXN_ASLOB, 
          STATSHEADERSEQ, 
          STATSSECTIONSEQ, 
          CLM_TXN_HDR, 
          CLM_TXN_AMT, 
          CLAIMTRANSACTIONFXRATE, 
          TRANSACTIONICPFLAG, 
          TRANSACTIONICP, 
          CLM_INC_TOT_USD, 
          CLM_IND_PD_RI_ORIG, 
          CLM_IND_RES_FGU_ORIG, 
          CLM_IND_RES_RI_USD, 
          CLM_PD_RI_ORIG, 
          CLM_PD_RI_USD, 
          CLM_PD_RI_SETT,
          CLM_PD_USD, 
          CLM_RES_FGU_ORIG, 
          CLM_RES_FGU_USD, 
          CLM_IND_PD_ORIG, 
          CLM_IND_PD_RI_USD, 
          CLM_IND_RES_FGU_USD, 
          CLM_IND_RES_ORIG,
          CLM_IND_RES_RI_ORIG, 
          CLM_RES_RI_ORIG,
          CLM_RES_RI_USD,
          CLM_RES_ORIG, 
          CLM_IND_RES_USD, 
          CLM_PD_GR_USD,
          CLM_PD_GR_ORIG, 
          CLM_PD_ORIG,
          CLM_PD_SETT, 
          CLM_SAL_RES_USD, 
          CLM_SUB_PD_ORIG,
          CLM_SUB_PD_RI_ORIG,
          CLM_EXP_PD_RI_USD, 
          CLM_EXP_PD_RI_ORIG, 
          CLM_EXP_PD_ORIG, 
          CLM_EXP_PD_USD, 
          CLM_INC_TOT_ORIG, 
          CLM_INC_TOT_RI_ORIG, 
          CLM_INC_TOT_RI_USD, 
          CLM_IND_PD_USD, 
          CLM_SUB_PD_RI_USD, 
          CLM_SAL_PD_ORIG, 
          CLM_LEG_RES_FGU_ORIG,
          CLM_LEG_RES_FGU_USD,
          CLM_LEG_RES_ORIG,
          CLM_ALAE_PD_RI_USD,
          CLM_ALAE_PD_USD, 
          CLM_ALAE_RES_FGU_ORIG,
          CLM_EXP_RES_FGU_ORIG, 
          CLM_EXP_RES_FGU_USD, 
          CLM_EXP_RES_ORIG, 
          CLM_SUB_RES_RI_ORIG, 
          CLM_LEG_RES_RI_ORIG,
          CLM_LEG_RES_RI_USD, 
          CLM_EXP_RES_RI_ORIG, 
          CLM_EXP_RES_RI_USD,
          CLM_EXP_RES_USD, 
          CLM_LEG_PD_ORIG, 
          CLM_LEG_PD_RI_ORIG, 
          CLM_LEG_RES_USD, 
          CLM_LEG_PD_RI_USD, 
          CLM_LIT_PD_ORIG, 
          CLM_LEG_PD_USD, 
          CLM_LIT_PD_RI_ORIG, 
          CLM_LIT_PD_RI_USD, 
          CLM_LIT_PD_USD, 
          CLM_LIT_RES_FGU_ORIG,
          CLM_LIT_RES_FGU_USD,
          CLM_LIT_RES_ORIG,
          CLM_LIT_RES_RI_ORIG,
          CLM_SAL_PD_RI_ORIG, 
          CLM_SAL_PD_USD, 
          CLM_SAL_RES_FGU_ORIG,
          CLM_SAL_RES_FGU_USD,
          CLM_SAL_RES_RI_ORIG, 
          CLM_SAL_RES_RI_USD, 
          MVMT_AMT_USD,       --
          CLM_LIT_RES_RI_USD, 
          CLM_LIT_RES_USD, 
          CLM_SUB_PD_USD, 
          CLM_SUB_RES_FGU_USD, 
          CLM_DEF_RES_USD, 
          CLM_ALAE_RES_FGU_USD,
          CLM_ALAE_RES_ORIG,
          CLM_ALAE_RES_RI_ORIG,
          CLM_SUB_RES_ORIG,
          CLM_INC_TOT_GRS_ORIG, 
          CLM_INC_TOT_GRS_USD, 
          CLM_ALAE_RES_RI_USD,
          CLM_SUB_RES_RI_USD,
          CLM_ALAE_RES_USD, 
          CLM_SUB_RES_USD, 
          CLM_DEF_PD_ORIG, 
          MVMT_AMT, 
          MVMT_AMT_SETT,
          CLM_DEF_PD_RI_ORIG,
          CLM_DEF_PD_RI_USD, 
          CLM_DEF_PD_USD, 
          CLM_DEF_RES_FGU_ORIG,
          CLM_DEF_RES_FGU_USD, 
          CLM_DEF_RES_ORIG, 
          CLM_SUB_RES_FGU_ORIG,
          CLM_DEF_RES_RI_ORIG,
          CLM_DEF_RES_RI_USD, 
          TRN_AMT, 
          CLM_RES_USD,
          TRAN_AMT_USD, 
          CLM_SAL_PD_RI_USD, 
          CLM_SAL_RES_ORIG, 
          CLM_ALAE_PD_ORIG,
          CLM_ALAE_PD_RI_ORIG,
          DEF_DED_PD,
          IND_DED_PD,
          DEF_DED_RES,
          IND_DED_RES,
          IND_DED_RECOVERED,
          DEF_DED_RECOVERED,
          LAE_RECOVERED,
		  LAE_RECOVERED_ORIG,
          IND_OTHER_RECOVERED,
          TRANSACTION_INS_CD,
          FINPRODGROUP,
          RESERVEGROUP,
          COVERAGE,
          INVOICE_NUMBER,
          MEDICAL_1099,			 
          ATTORNEY_1099,			
          CLAIMANT_OTHER_INCOME_1099,
          PAYMENTMETHOD,
          BANK_ACCT_DESC,
          dSettROE,
          SettCurrCode,
          dSignedLinePC,
          lClaimMovementKey,
          accounting_period_date,
          source_key,
          is_procede
          )
        SELECT 
          CAST(SD.SectionDetailCode AS VARCHAR(20)) AS DIRECT_MSTR_PLCY_OID, --Direct_Master_Policy ,
          '9033237' AS CEDED_MSTR_PLCY_OID ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '614218' -- PAYMENT
                          WHEN '16' THEN '614230' -- SALVAGE RECOVERY
                          WHEN '17' THEN '614234' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '614218' -- RECOVERY
                          WHEN '10' THEN '614218' -- RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '614218' -- INITIAL RESERVE	                
          END AS CLAIM_MVMT_TYPE_2_OID,
          CONVERT(VARCHAR(20),'LCLS'+ CONVERT(VARCHAR,CS.lClaimSectionKey)) AS CLM_SECT_OID,
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS CLM_PAID_FROM_DAY__OID ,
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS CLM_PAID_TO_DAY__OID  ,
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID ,
          CAST('508664' AS VARCHAR(10)) AS FGU_AMOUNT_OID  ,--Uncoded
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '7203509' -- PAYMENT
                          WHEN '16' THEN '7203509' -- SALVAGE RECOVERY
                          WHEN '17' THEN '7203509' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '7203509' -- RECOVERY
                          WHEN '10' THEN '508685' --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '508685' --  INITIAL RESERVE	                
          END AS GGN_OUTSTANDING_TYPE_OID,
          CAST(curr.BE_ID AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID  ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '508678' -- PAYMENT
                          WHEN '16' THEN '508678' -- SALVAGE RECOVERY
                          WHEN '17' THEN '508678' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '508678' -- RECOVERY
                          WHEN '10' THEN '508671' --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '508671' --  INITIAL RESERVE	                
          END AS OUTSTANDING_PAYMENT_OID,
          CAST('508699' AS VARCHAR(10)) AS RI_ATTACHMENT_SEQUENCE_OI  ,	
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS PAYMENT_DAY__OID ,
          CAST('LR'+ convert(VARCHAR(14), CM.lPayeeContactKey) AS VARCHAR(10)) AS PAYEE_OID  ,
          CAST('7061534' AS VARCHAR(50))  AS PART_OID, --Uncoded
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN '7203529' -- PAYMENT
                          WHEN '16' THEN '7203529' -- SALVAGE RECOVERY
                          WHEN '17' THEN '7203529' -- SUBROGATION RECOVERY
                          WHEN '15' THEN '7203529' -- RECOVERY
                          WHEN '10' THEN '7203533' --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN '7203533' --  INITIAL RESERVE	                
          END AS 	OS_STATUS_OID,	
          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS POSTING_DAY__OID  ,

        	
          CASE WHEN cm.dtMovementDate > '2014-03-15' THEN 
          CAST(RIGHT(CONVERT(VARCHAR,d.new_transaction_date,101),4) + 'M' + LEFT(CONVERT(VARCHAR,d.new_transaction_date,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,d.new_transaction_date,101),4,2) AS VARCHAR(10)) 
          ELSE CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) 
          END AS REPORTING_DAY__OID  ,
        	

          CAST(RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2) AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID  ,	
          CAST('7203567' AS VARCHAR(10)) AS AUTH_STATUS_OID ,	
          CAST('7203604' AS VARCHAR(10)) AS CLM_USR_OID  ,
          CAST('28598837' AS VARCHAR(10)) AS AMOUNT_RETAINED_FLAG_OID  ,
          CAST('48014236' AS VARCHAR(10)) AS CLAIM_PAYMENT_AUTH_OID  ,
          CAST(cm.sMovementReference AS VARCHAR(255)) AS TRANSACTION_REFERENCE ,
          CAST(cm.dtMovementDate AS DATETIME) AS TRANSACTION_DATE  ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST(cm.dtMovementDate AS DATETIME ) -- PAYMENT
                          WHEN '16' THEN CAST(cm.dtMovementDate AS DATETIME ) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST(cm.dtMovementDate AS DATETIME ) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST(cm.dtMovementDate AS DATETIME ) -- RECOVERY
                          WHEN '10' THEN CAST('01/01/1900' AS DATETIME ) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST('01/01/1900' AS DATETIME ) --  INITIAL RESERVE	                
          END AS 	PAYMENT_AUTH_DATE,		
          CAST('00:00:00' AS VARCHAR(255)) AS PAYMENT_AUTH_TIME ,
          '0' AS CLM_TXN_ASLOB,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST(null AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST(null AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	STATSHEADERSEQ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST(null AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST(null AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	STATSSECTIONSEQ,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	CLM_TXN_HDR,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- PAYMENT
                          WHEN '16' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) -- RECOVERY
                          WHEN '10' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) --  INITIAL RESERVE	                
          END AS 	CLM_TXN_AMT,
          CASE CM.lPaymentTypeKey
                          WHEN '20' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- PAYMENT
                          WHEN '16' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- SALVAGE RECOVERY
                          WHEN '17' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- SUBROGATION RECOVERY
                          WHEN '15' THEN CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)) -- RECOVERY
                          WHEN '10' THEN CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)) --  RESERVE AMENDMENT ONLY
                          WHEN '18' THEN CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)) --  INITIAL RESERVE	                
          END AS 	CLAIMTRANSACTIONFXRATE,			
          CAST('-9999' AS VARCHAR(255)) AS TRANSACTIONICPFLAG  ,
        	
          CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),''),''))=0 THEN '0.00' ELSE CAST('' AS DECIMAL(18, 5)) END  AS TRANSACTIONICP,

          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_PD_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_FGU_ORIG,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_RI_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_RI_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_RI_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_RI_SETT,
          CAST(CASE cm.dSettROE WHEN 1.00 THEN cm.dPaidThisTimeSettShare ELSE cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig END AS DECIMAL(20, 2))  AS CLM_PD_USD,-- fill out for both indemnity AND fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_FGU_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_FGU_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_PD_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_PD_RI_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_FGU_USD,
          CAST(0  AS DECIMAL(20, 2)) AS CLM_IND_RES_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_RI_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_RI_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_RES_RI_USD,
          CAST((cm.dTotalReserveMovementOrigShare)  AS DECIMAL(20, 2)) AS CLM_RES_ORIG,-- fill out for both indemnity AND fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_RES_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_GR_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_GR_ORIG ,
          CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2)) AS CLM_PD_ORIG,-- fill out for both indemnity AND fee
          CAST((cm.dPaidThisTimeSettShare) AS DECIMAL(20, 2)) AS CLM_PD_SETT,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_USD ,	
          CAST(0 AS DECIMAL(20, 2))  AS CLM_SUB_PD_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_PD_RI_ORIG  ,	
          -- fee	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_RI_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_RI_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_PD_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_RI_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_IND_PD_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_PD_RI_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_FGU_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_FGU_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_PD_RI_USD ,
          -- Fee	
          CAST(CASE cm.dSettROE WHEN 1.00 THEN cm.dPaidThisTimeSettShare ELSE cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig END AS DECIMAL(20, 2))  AS CLM_ALAE_PD_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_RES_FGU_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_FGU_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_FGU_USD ,
          -- Fee	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_RI_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_RI_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_RI_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_RI_USD  ,
          -- Fee
          CAST(0 AS DECIMAL(20, 2)) AS CLM_EXP_RES_USD ,
            CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_RI_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_RES_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LEG_PD_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_RI_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_PD_USD ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_FGU_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_FGU_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_ORIG  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_RI_ORIG,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_RI_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_FGU_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_FGU_USD ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_RI_USD ,
          movement_USD AS MVMT_AMT_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_RI_USD  ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_LIT_RES_USD  ,		
          CAST(0 AS DECIMAL(20, 2))  AS CLM_SUB_PD_USD ,
          CAST(0  AS DECIMAL(20, 2)) AS CLM_SUB_RES_FGU_USD,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_USD  ,	
          CAST(0 AS DECIMAL(20, 2))  AS CLM_ALAE_RES_FGU_USD ,
          -- fee	
          CAST((cm.dTotalReserveMovementOrigShare) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_ORIG ,
          CAST(0  AS DECIMAL(20, 2)) AS CLM_ALAE_RES_RI_ORIG ,	
          CAST(0  AS DECIMAL(20, 2)) AS CLM_SUB_RES_ORIG ,	
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_GRS_ORIG ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_GRS_USD  ,
            CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_RES_RI_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_RI_USD  ,
          -- fee
          movement_USD AS CLM_ALAE_RES_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_ORIG  ,
          CAST((cm.dTotalReserveMovementOrigShare ) AS DECIMAL(20, 2)) AS MVMT_AMT  ,
          CAST((cm.dTotalReserveMovementSettShare ) AS DECIMAL(20, 2)) AS MVMT_AMT_SETT  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_RI_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_PD_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_FGU_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_FGU_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SUB_RES_FGU_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_DEF_RES_RI_USD  ,
          CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2))  AS TRN_AMT,
          movement_USD AS CLM_RES_USD  ,-- fill out for both indemnity AND fee
          CAST(CASE cm.dSettROE WHEN 1.00 THEN cm.dPaidThisTimeSettShare ELSE cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig END AS DECIMAL(20, 2))  AS TRAN_AMT_USD,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_PD_RI_USD  ,
          CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_ORIG  ,
          -- fee
          CAST((cm.dPaidThisTimeOrigShare ) AS DECIMAL(20, 2))  AS CLM_ALAE_PD_ORIG,
          --
          CAST(0 AS DECIMAL(20, 2)) AS CLM_ALAE_PD_RI_ORIG  ,
          CAST(0 AS DECIMAL(20, 2)) AS DEF_DED_PD  ,
          CAST(0 AS DECIMAL(20, 2)) AS IND_DED_PD  ,
          CAST(0 AS DECIMAL(20, 2)) AS DEF_DED_RES  ,
          CAST(0 AS DECIMAL(20, 2)) AS IND_DED_RES  ,
          CAST(0 AS DECIMAL(20, 2)) AS IND_DED_RECOVERED  ,
          CAST(0 AS DECIMAL(20, 2)) AS DEF_DED_RECOVERED  ,
          -- fee
          CASE CM.lPaymentTypeKey
        	                
                          WHEN '16' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                          WHEN '15' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2)) -- RECOVERY
                          WHEN '17' THEN CAST((cm.dPaidThisTimeOrigShare/cm.dPaidROEOrig) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	                
            END AS LAE_RECOVERED,
		  CASE CM.lPaymentTypeKey
        	                
                          WHEN '16' THEN CAST((cm.dPaidThisTimeOrigShare ) AS DECIMAL(20, 2)) -- SALVAGE RECOVERY
                          WHEN '15' THEN CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2)) -- RECOVERY
                          WHEN '17' THEN CAST((cm.dPaidThisTimeOrigShare) AS DECIMAL(20, 2))-- SUBROGATION RECOVERY	                
            END AS LAE_RECOVERED_ORIG,
          CAST(0 AS DECIMAL(20, 2)) AS IND_OTHER_RECOVERED  ,
          CAST('48071511' AS VARCHAR(50)) AS TRANSACTION_INS_CD,
          CAST('7085464' AS VARCHAR(50)) AS FINPRODGROUP,  --ATT_PROD_GRP	
          CAST('7085464' AS VARCHAR(50)) AS RESERVEGROUP,  --ATT_PROD_GRP	
          '' AS COVERAGE,
          'LCLM' + CAST(CM.lClaimMovementKey AS VARCHAR(35)) AS INVOICE_NUMBER,
          CAST('' AS VARCHAR(2))	AS MEDICAL_1099,
          CAST('' AS VARCHAR(2))	AS ATTORNEY_1099,
          CAST('' AS VARCHAR(2)) AS CLAIMANT_OTHER_INCOME_1099,
          CAST('11826249' AS VARCHAR(25)) AS PAYMENTMETHOD, -- Uncoded
            'Uncoded' AS BANK_ACCT_DESC,
            CAST(cm.dSettROE AS numeric(18,8)) AS dSettROE,
            CAST(cur.SCCY AS VARCHAR(3)) AS SettCurrCode,
          CAST(0 AS numeric(18,8)) AS dSignedLinePC,
          cm.lClaimMovementKey AS lClaimMovementKey,
          icm.accounting_period_date AS accounting_period_date,
          1 AS source_key,  -- openbox
          0 AS is_procede
        FROM
          SRC_LLOYDS_DB.dbo.ClaimMovement CM
          INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS 
          ON cs.lClaimSectionKey = cm.lClaimSectionKey
          --accounting_period_date JOIN
          INNER JOIN #ClaimTransactions icm ON
          cm.lClaimMovementKey = icm.External_Key
--          INNER JOIN INSIGHT.dbo.accounting_periods ap ON
--          ap.accounting_period_key = icm.accounting_period_key
          INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
          ON CS.lPolicySectionKey=PS.lPolicySectionKey 
          LEFT JOIN SRC_LLOYDS_DB..policy pol ON ps.lPolicyKey = pol.lPolicyKey 
          INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
          ON SD.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey 
            INNER JOIN SRC_LLOYDS_DB.dbo.TRANSACTIONTYPE tr 
          ON tr.lTransactionTypeKey = CM.lTransactionTypeKey 
          INNER JOIN SRC_LLOYDS_DB.dbo.Currency c 
          ON c.LCURRENCYKEY = cm.lPaidCcyOrigKey
          --INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY curr 
          --ON curr.OLD_ORIG_CURR_CD collate database_default = c.SCCY AND curr.END_DATE ='12/31/9999' 
		  INNER JOIN EDW_PREPROD.dbo.vw_MAP_ORIGINAL_CURRENCY curr
		ON curr.ISO_CODE = c.SCCY COLLATE DATABASE_DEFAULT

          INNER JOIN SRC_LLOYDS_DB.dbo.PaymentType pt
            ON pt.lPaymentTypeKey = cm.lPaymentTypeKey
            INNER JOIN SRC_LLOYDS_DB.dbo.Currency cur 
          ON cur.LCURRENCYKEY = cm.lSettCcyKey
          CROSS APPLY aw_stg.dbo.get_transaction_date(cm.dtMovementDate, isnull(pol.dtPeriodFrom,cm.dtMovementDate)) d
        WHERE cm.lTransactionTypeKey = 16       --Fee 
          AND icm.accounting_period_date >= @vdt_partition_date
                  
        --*********** End Direct Claim Transactions *******************


        --*************************************************************
        -- Ceded Claim Transactions
        --*************************************************************

      INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
			(DIRECT_MSTR_PLCY_OID ,
			   CEDED_MSTR_PLCY_OID ,
			   CLAIM_MVMT_TYPE_2_OID ,
			   CLM_SECT_OID ,
			   CLM_PAID_FROM_DAY__OID ,
			   CLM_PAID_TO_DAY__OID ,
			   ENTRY_DATE_DAY__OID ,
			   FGU_AMOUNT_OID ,
			   GGN_OUTSTANDING_TYPE_OID ,
			   ORIG_ORIG_CURR_OID ,
			   OUTSTANDING_PAYMENT_OID ,
			   RI_ATTACHMENT_SEQUENCE_OI ,
			   PAYMENT_DAY__OID ,
			   PAYEE_OID ,
			   OS_STATUS_OID ,
			   POSTING_DAY__OID ,
			   REPORTING_DAY__OID ,
			   TRANSACTION_DATE_DAY__OID ,
			   AUTH_STATUS_OID ,
			   CLM_USR_OID ,
			   AMOUNT_RETAINED_FLAG_OID ,
			   CLAIM_PAYMENT_AUTH_OID ,
			   TRANSACTION_REFERENCE ,
			   TRANSACTION_DATE ,
			   PAYMENT_AUTH_DATE ,
			   PAYMENT_AUTH_TIME ,
			   CLM_TXN_ASLOB ,
			   STATSHEADERSEQ ,
			   STATSSECTIONSEQ ,
			   CLM_TXN_HDR ,
			   CLM_TXN_AMT ,
			   CLAIMTRANSACTIONFXRATE ,
			   TRANSACTIONICPFLAG ,
			   TRANSACTIONICP ,
			   CLM_INC_TOT_USD ,
			   CLM_IND_PD_RI_ORIG ,
			   CLM_IND_RES_FGU_ORIG ,
			   CLM_IND_RES_RI_USD ,
			   CLM_PD_RI_ORIG ,
			   CLM_PD_RI_USD ,
			   CLM_PD_USD ,
			   CLM_RES_FGU_ORIG ,
			   CLM_RES_FGU_USD ,
			   CLM_IND_PD_ORIG ,
			   CLM_IND_PD_RI_USD ,
			   CLM_IND_RES_FGU_USD ,
			   CLM_IND_RES_ORIG ,
			   CLM_IND_RES_RI_ORIG ,
			   CLM_RES_RI_ORIG ,
			   CLM_RES_RI_USD ,
			   CLM_IND_RES_USD ,
			   CLM_PD_GR_USD ,
			   CLM_PD_GR_ORIG ,
			   CLM_PD_ORIG ,
			   CLM_SAL_RES_USD ,
			   CLM_SUB_PD_ORIG ,
			   CLM_SUB_PD_RI_ORIG ,
			   CLM_EXP_PD_RI_USD ,
			   CLM_EXP_PD_RI_ORIG ,
			   CLM_EXP_PD_ORIG ,
			   CLM_EXP_PD_USD ,
			   CLM_INC_TOT_ORIG ,
			   CLM_INC_TOT_RI_ORIG ,
			   CLM_INC_TOT_RI_USD ,
			   CLM_IND_PD_USD ,
			   CLM_SUB_PD_RI_USD ,
			   CLM_SAL_PD_ORIG ,
			   CLM_LEG_RES_FGU_ORIG ,
			   CLM_LEG_RES_FGU_USD ,
			   CLM_LEG_RES_ORIG ,
			   CLM_ALAE_PD_RI_USD ,
			   CLM_ALAE_PD_USD ,
			   CLM_ALAE_RES_FGU_ORIG ,
			   CLM_EXP_RES_FGU_ORIG ,
			   CLM_EXP_RES_FGU_USD ,
			   CLM_EXP_RES_ORIG ,
			   CLM_SUB_RES_RI_ORIG ,
			   CLM_LEG_RES_RI_ORIG ,
			   CLM_LEG_RES_RI_USD ,
			   CLM_EXP_RES_RI_ORIG ,
			   CLM_EXP_RES_RI_USD ,
			   CLM_EXP_RES_USD ,
			   CLM_LEG_PD_ORIG ,
			   CLM_LEG_PD_RI_ORIG ,
			   CLM_LEG_RES_USD ,
			   CLM_LEG_PD_RI_USD ,
			   CLM_LIT_PD_ORIG ,
			   CLM_LEG_PD_USD ,
			   CLM_LIT_PD_RI_ORIG ,
			   CLM_LIT_PD_RI_USD ,
			   CLM_LIT_PD_USD ,
			   CLM_LIT_RES_FGU_ORIG ,
			   CLM_LIT_RES_FGU_USD ,
			   CLM_LIT_RES_ORIG ,
			   CLM_LIT_RES_RI_ORIG ,
			   CLM_SAL_PD_RI_ORIG ,
			   CLM_SAL_PD_USD ,
			   CLM_SAL_RES_FGU_ORIG ,
			   CLM_SAL_RES_FGU_USD ,
			   CLM_SAL_RES_RI_ORIG ,
			   CLM_SAL_RES_RI_USD ,
			   MVMT_AMT_USD ,
			   CLM_LIT_RES_RI_USD ,
			   CLM_LIT_RES_USD ,
			   CLM_SUB_PD_USD ,
			   CLM_SUB_RES_FGU_USD ,
			   CLM_DEF_RES_USD ,
			   CLM_ALAE_RES_FGU_USD ,
			   CLM_ALAE_RES_ORIG ,
			   CLM_ALAE_RES_RI_ORIG ,
			   CLM_SUB_RES_ORIG ,
			   CLM_INC_TOT_GRS_ORIG ,
			   CLM_INC_TOT_GRS_USD ,
			   CLM_ALAE_RES_RI_USD ,
			   CLM_SUB_RES_RI_USD ,
			   CLM_ALAE_RES_USD ,
			   CLM_SUB_RES_USD ,
			   CLM_DEF_PD_ORIG ,
			   MVMT_AMT ,
			   CLM_DEF_PD_RI_ORIG ,
			   CLM_DEF_PD_RI_USD ,
			   CLM_DEF_PD_USD ,
			   CLM_DEF_RES_FGU_ORIG ,
			   CLM_DEF_RES_FGU_USD ,
			   CLM_DEF_RES_ORIG ,
			   CLM_SUB_RES_FGU_ORIG ,
			   CLM_DEF_RES_RI_ORIG ,
			   CLM_DEF_RES_RI_USD ,
			   TRN_AMT ,
			   CLM_RES_USD ,
			   TRAN_AMT_USD ,
			   CLM_SAL_PD_RI_USD ,
			   CLM_SAL_RES_ORIG ,
			   CLM_ALAE_PD_ORIG ,
			   CLM_ALAE_PD_RI_ORIG ,
			   DEF_DED_PD ,
			   IND_DED_PD ,
			   DEF_DED_RES ,
			   IND_DED_RES ,
			   DEF_DED_RECOVERED ,
			   IND_DED_RECOVERED ,
			   LAE_RECOVERED ,
			   IND_OTHER_RECOVERED ,
			   TRANSACTION_INS_CD ,
			   FINPRODGROUP ,
			   RESERVEGROUP ,
			   COVERAGE ,
			   INVOICE_NUMBER ,
			   MEDICAL_1099 ,
			   ATTORNEY_1099 ,
			   CLAIMANT_OTHER_INCOME_1099 ,
			   PAYMENTMETHOD ,
			   CLM_DEF_RES_USD_CALC ,
			   CLM_IND_RES_USD_CALC ,
			   CLM_LEG_RES_USD_CALC ,
			   CLM_LIT_RES_USD_CALC ,
			   CLM_PD_RI_SETT ,
			   CLM_PD_SETT ,
			   CLM_RES_ORIG ,
			   CLM_RES_USD_CALC ,
			   CLM_SAL_RES_USD_CALC ,
			   CLM_SUB_RES_USD_CALC ,
			   MVMT_AMT_SETT ,
			   CLM_ALAE_RES_USD_CALC ,
			   CLM_EXP_RES_USD_CALC ,
			   PART_OID ,
			   SettCurrCode ,
			   BANK_ACCT_DESC ,
			   dSettROE ,
			   dSignedLinePC ,
			   lClaimMovementKey ,
			   REINSDESIGNATIONCODE1 ,
			   REINSDESIGNATIONCODE2 ,
			   DEF_DED_PD_ORIG ,
			   IND_DED_PD_ORIG ,
			   DEF_DED_RES_ORIG ,
			   IND_DED_RES_ORIG ,
			   DEF_DED_RECOVERED_ORIG ,
			   IND_DED_RECOVERED_ORIG ,
			   LAE_RECOVERED_ORIG ,
			   IND_OTHER_RECOVERED_ORIG ,
			   solvency_II_regulatory_key ,
			   DRG_TRANSACTIONTYPE ,
			   PAYMENTDELIVERYTYPE ,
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
			   RPTCURR1 ,
			   RPTCURR1_CD ,
			   RPTCURR2 ,
			   RPTCURR2_CD ,       
			   --SETTL_RPTCURR1 ,
			   --SETTL_RPTCURR2 ,
			   accounting_period_date ,
			   source_key ,
			   is_procede)	
		SELECT 	rsdcob.DIRECT_MSTR_PLCY_OID ,
			rsdcob.CEDED_MSTR_PLCY_OID ,
			rsdcob.CLAIM_MVMT_TYPE_2_OID ,
			rsdcob.CLM_SECT_OID ,
			rsdcob.CLM_PAID_FROM_DAY__OID ,
			rsdcob.CLM_PAID_TO_DAY__OID ,
			rsdcob.ENTRY_DATE_DAY__OID ,
			rsdcob.FGU_AMOUNT_OID ,
			rsdcob.GGN_OUTSTANDING_TYPE_OID ,
			rsdcob.ORIG_ORIG_CURR_OID ,
			rsdcob.OUTSTANDING_PAYMENT_OID ,
			rsdcob.RI_ATTACHMENT_SEQUENCE_OI ,
			rsdcob.PAYMENT_DAY__OID ,
			rsdcob.PAYEE_OID ,
			rsdcob.OS_STATUS_OID ,
			rsdcob.POSTING_DAY__OID ,
			rsdcob.REPORTING_DAY__OID ,
			rsdcob.TRANSACTION_DATE_DAY__OID ,
			rsdcob.AUTH_STATUS_OID ,
			rsdcob.CLM_USR_OID ,
			rsdcob.AMOUNT_RETAINED_FLAG_OID ,
			rsdcob.CLAIM_PAYMENT_AUTH_OID ,
			rsdcob.TRANSACTION_REFERENCE ,
			rsdcob.TRANSACTION_DATE ,
			rsdcob.PAYMENT_AUTH_DATE ,
			rsdcob.PAYMENT_AUTH_TIME ,
			rsdcob.CLM_TXN_ASLOB ,
			rsdcob.STATSHEADERSEQ ,
			rsdcob.STATSSECTIONSEQ ,
			rsdcob.CLM_TXN_HDR ,
			rsdcob.CLM_TXN_AMT ,
			rsdcob.CLAIMTRANSACTIONFXRATE ,
			rsdcob.TRANSACTIONICPFLAG ,
			rsdcob.TRANSACTIONICP ,
			rsdcob.CLM_INC_TOT_USD ,
			rsdcob.CLM_IND_PD_RI_ORIG ,
			rsdcob.CLM_IND_RES_FGU_ORIG ,
			rsdcob.CLM_IND_RES_RI_USD ,
			rsdcob.CLM_PD_RI_ORIG ,
			rsdcob.CLM_PD_RI_USD ,
			rsdcob.CLM_PD_USD ,
			rsdcob.CLM_RES_FGU_ORIG ,
			rsdcob.CLM_RES_FGU_USD ,
			rsdcob.CLM_IND_PD_ORIG ,
			rsdcob.CLM_IND_PD_RI_USD ,
			rsdcob.CLM_IND_RES_FGU_USD ,
			rsdcob.CLM_IND_RES_ORIG ,
			rsdcob.CLM_IND_RES_RI_ORIG ,
			rsdcob.CLM_RES_RI_ORIG ,
			rsdcob.CLM_RES_RI_USD ,
			rsdcob.CLM_IND_RES_USD ,
			rsdcob.CLM_PD_GR_USD ,
			rsdcob.CLM_PD_GR_ORIG ,
			rsdcob.CLM_PD_ORIG ,
			rsdcob.CLM_SAL_RES_USD ,
			rsdcob.CLM_SUB_PD_ORIG ,
			rsdcob.CLM_SUB_PD_RI_ORIG ,
			rsdcob.CLM_EXP_PD_RI_USD ,
			rsdcob.CLM_EXP_PD_RI_ORIG ,
			rsdcob.CLM_EXP_PD_ORIG ,
			rsdcob.CLM_EXP_PD_USD ,
			rsdcob.CLM_INC_TOT_ORIG ,
			rsdcob.CLM_INC_TOT_RI_ORIG ,
			rsdcob.CLM_INC_TOT_RI_USD ,
			rsdcob.CLM_IND_PD_USD ,
			rsdcob.CLM_SUB_PD_RI_USD ,
			rsdcob.CLM_SAL_PD_ORIG ,
			rsdcob.CLM_LEG_RES_FGU_ORIG ,
			rsdcob.CLM_LEG_RES_FGU_USD ,
			rsdcob.CLM_LEG_RES_ORIG ,
			rsdcob.CLM_ALAE_PD_RI_USD ,
			rsdcob.CLM_ALAE_PD_USD ,
			rsdcob.CLM_ALAE_RES_FGU_ORIG ,
			rsdcob.CLM_EXP_RES_FGU_ORIG ,
			rsdcob.CLM_EXP_RES_FGU_USD ,
			rsdcob.CLM_EXP_RES_ORIG ,
			rsdcob.CLM_SUB_RES_RI_ORIG ,
			rsdcob.CLM_LEG_RES_RI_ORIG ,
			rsdcob.CLM_LEG_RES_RI_USD ,
			rsdcob.CLM_EXP_RES_RI_ORIG ,
			rsdcob.CLM_EXP_RES_RI_USD ,
			rsdcob.CLM_EXP_RES_USD ,
			rsdcob.CLM_LEG_PD_ORIG ,
			rsdcob.CLM_LEG_PD_RI_ORIG ,
			rsdcob.CLM_LEG_RES_USD ,
			rsdcob.CLM_LEG_PD_RI_USD ,
			rsdcob.CLM_LIT_PD_ORIG ,
			rsdcob.CLM_LEG_PD_USD ,
			rsdcob.CLM_LIT_PD_RI_ORIG ,
			rsdcob.CLM_LIT_PD_RI_USD ,
			rsdcob.CLM_LIT_PD_USD ,
			rsdcob.CLM_LIT_RES_FGU_ORIG ,
			rsdcob.CLM_LIT_RES_FGU_USD ,
			rsdcob.CLM_LIT_RES_ORIG ,
			rsdcob.CLM_LIT_RES_RI_ORIG ,
			rsdcob.CLM_SAL_PD_RI_ORIG ,
			rsdcob.CLM_SAL_PD_USD ,
			rsdcob.CLM_SAL_RES_FGU_ORIG ,
			rsdcob.CLM_SAL_RES_FGU_USD ,
			rsdcob.CLM_SAL_RES_RI_ORIG ,
			rsdcob.CLM_SAL_RES_RI_USD ,
			rsdcob.MVMT_AMT_USD ,
			rsdcob.CLM_LIT_RES_RI_USD ,
			rsdcob.CLM_LIT_RES_USD ,
			rsdcob.CLM_SUB_PD_USD ,
			rsdcob.CLM_SUB_RES_FGU_USD ,
			rsdcob.CLM_DEF_RES_USD ,
			rsdcob.CLM_ALAE_RES_FGU_USD ,
			rsdcob.CLM_ALAE_RES_ORIG ,
			rsdcob.CLM_ALAE_RES_RI_ORIG ,
			rsdcob.CLM_SUB_RES_ORIG ,
			rsdcob.CLM_INC_TOT_GRS_ORIG ,
			rsdcob.CLM_INC_TOT_GRS_USD ,
			rsdcob.CLM_ALAE_RES_RI_USD ,
			rsdcob.CLM_SUB_RES_RI_USD ,
			rsdcob.CLM_ALAE_RES_USD ,
			rsdcob.CLM_SUB_RES_USD ,
			rsdcob.CLM_DEF_PD_ORIG ,
			rsdcob.MVMT_AMT ,
			rsdcob.CLM_DEF_PD_RI_ORIG ,
			rsdcob.CLM_DEF_PD_RI_USD ,
			rsdcob.CLM_DEF_PD_USD ,
			rsdcob.CLM_DEF_RES_FGU_ORIG ,
			rsdcob.CLM_DEF_RES_FGU_USD ,
			rsdcob.CLM_DEF_RES_ORIG ,
			rsdcob.CLM_SUB_RES_FGU_ORIG ,
			rsdcob.CLM_DEF_RES_RI_ORIG ,
			rsdcob.CLM_DEF_RES_RI_USD ,
			rsdcob.TRN_AMT ,
			rsdcob.CLM_RES_USD ,
			rsdcob.TRAN_AMT_USD ,
			rsdcob.CLM_SAL_PD_RI_USD ,
			rsdcob.CLM_SAL_RES_ORIG ,
			rsdcob.CLM_ALAE_PD_ORIG ,
			rsdcob.CLM_ALAE_PD_RI_ORIG ,
			rsdcob.DEF_DED_PD ,
			rsdcob.IND_DED_PD ,
			rsdcob.DEF_DED_RES ,
			rsdcob.IND_DED_RES ,
			rsdcob.DEF_DED_RECOVERED ,
			rsdcob.IND_DED_RECOVERED ,
			rsdcob.LAE_RECOVERED ,
			rsdcob.IND_OTHER_RECOVERED ,
			rsdcob.TRANSACTION_INS_CD ,
			rsdcob.FINPRODGROUP ,
			rsdcob.RESERVEGROUP ,
			rsdcob.COVERAGE ,
			rsdcob.INVOICE_NUMBER ,
			rsdcob.MEDICAL_1099 ,
			rsdcob.ATTORNEY_1099 ,
			rsdcob.CLAIMANT_OTHER_INCOME_1099 ,
			rsdcob.PAYMENTMETHOD ,
			rsdcob.CLM_DEF_RES_USD_CALC ,
			rsdcob.CLM_IND_RES_USD_CALC ,
			rsdcob.CLM_LEG_RES_USD_CALC ,
			rsdcob.CLM_LIT_RES_USD_CALC ,
			rsdcob.CLM_PD_RI_SETT ,
			rsdcob.CLM_PD_SETT ,
			rsdcob.CLM_RES_ORIG ,
			rsdcob.CLM_RES_USD_CALC ,
			rsdcob.CLM_SAL_RES_USD_CALC ,
			rsdcob.CLM_SUB_RES_USD_CALC ,
			rsdcob.MVMT_AMT_SETT ,
			rsdcob.CLM_ALAE_RES_USD_CALC ,
			rsdcob.CLM_EXP_RES_USD_CALC ,
			rsdcob.PART_OID ,
			rsdcob.SettCurrCode ,
			rsdcob.BANK_ACCT_DESC ,
			rsdcob.dSettROE ,
			rsdcob.dSignedLinePC ,
			rsdcob.lClaimMovementKey ,
			rsdcob.REINSDESIGNATIONCODE1 ,
			rsdcob.REINSDESIGNATIONCODE2 ,
			rsdcob.DEF_DED_PD_ORIG ,
			rsdcob.IND_DED_PD_ORIG ,
			rsdcob.DEF_DED_RES_ORIG ,
			rsdcob.IND_DED_RES_ORIG ,
			rsdcob.DEF_DED_RECOVERED_ORIG ,
			rsdcob.IND_DED_RECOVERED_ORIG ,
			rsdcob.LAE_RECOVERED_ORIG ,
			rsdcob.IND_OTHER_RECOVERED_ORIG ,
			rsdcob.solvency_II_regulatory_key ,
			rsdcob.DRG_TRANSACTIONTYPE ,
			rsdcob.PAYMENTDELIVERYTYPE ,
			rsdcob.MBU ,
			rsdcob.L01 ,
			rsdcob.L02 ,
			rsdcob.L03 ,
			rsdcob.L04 ,
			rsdcob.L05 ,
			rsdcob.L06 ,
			rsdcob.L07 ,
			rsdcob.L08 ,
			rsdcob.L09 ,
			rsdcob.L10 ,
			rsdcob.GD1 ,
			rsdcob.RPTCURR1 ,
			rsdcob.RPTCURR1_CD ,
			rsdcob.RPTCURR2 ,
			rsdcob.RPTCURR2_CD ,
			--rsdcob.SETTL_RPTCURR1 ,
			--rsdcob.SETTL_RPTCURR2 
			icm.accounting_period_date AS accounting_period_date ,
			1 AS source_key , -- openbox
			0 AS is_procede
		FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_OB rsdcob
		  --accounting_period_date JOIN
		  INNER JOIN #ClaimTransactions icm ON
		  rsdcob.lClaimMovementKey = icm.External_Key
		  INNER JOIN INSIGHT.dbo.accounting_periods ap ON
		  ap.accounting_period_key = icm.accounting_period_key
        WHERE icm.accounting_period_date >= @vdt_partition_date

        --*************************************************************
        -- direct claims
        UPDATE C  -- payments
        SET 
        CLM_TXN_HDR = CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLM_TXN_AMT =CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLAIMTRANSACTIONFXRATE = CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)),
        PAYMENT_AUTH_DATE = CAST(cm.dtMovementDate AS DATETIME ),
        STATSHEADERSEQ = CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        STATSSECTIONSEQ = CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255))
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        WHERE 1=1
        AND CEDED_MSTR_PLCY_OID = '9033237' 
        AND cm.dPaidThisTimeOrigShare <> 0

        UPDATE C  -- reserve
        SET 
        CLM_TXN_HDR = CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLM_TXN_AMT =CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLAIMTRANSACTIONFXRATE = CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)),
        PAYMENT_AUTH_DATE =CAST('01/01/1900' AS DATETIME ),
        STATSHEADERSEQ = CAST(null AS VARCHAR(255)),
        STATSSECTIONSEQ = CAST(null AS VARCHAR(255))
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        WHERE 1=1
        AND CEDED_MSTR_PLCY_OID = '9033237' -- direct claims
        AND cm.dPaidThisTimeOrigShare = 0 
        AND cm.dTotalReserveMovementOrigShare <> 0


        -- ceded claims
        -- Treaty
        UPDATE C -- payments
        SET 
        CLM_TXN_HDR = CAST('LCPRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLM_TXN_AMT =CAST('LCPRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLAIMTRANSACTIONFXRATE = CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)),
        PAYMENT_AUTH_DATE = CAST(cm.dtMovementDate AS DATETIME ),
        STATSHEADERSEQ = CAST('LCCRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        STATSSECTIONSEQ = CAST('LCPRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255))
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        WHERE 1=1
        AND CEDED_MSTR_PLCY_OID <> '9033237' 
        AND cm.dPropRIPaidThisTimeOrigShare <> 0

        UPDATE C -- reserve
        SET 
        CLM_TXN_HDR = CAST('LCRRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLM_TXN_AMT =CAST('LCRRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLAIMTRANSACTIONFXRATE = CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)),
        PAYMENT_AUTH_DATE =CAST('01/01/1900' AS DATETIME ),
        STATSHEADERSEQ = CAST(null AS VARCHAR(255)),
        STATSSECTIONSEQ = CAST(null AS VARCHAR(255))
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        WHERE 1=1
        AND CEDED_MSTR_PLCY_OID <> '9033237' 
        AND cm.dPropRIReserveOrigShare <> 0
        AND cm.dPropRIPaidThisTimeOrigShare = 0

        -- Facultative
        UPDATE C -- payments
        SET 
        CLM_TXN_HDR = CAST('LCPRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLM_TXN_AMT =CAST('LCPRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLAIMTRANSACTIONFXRATE = CAST(CM.dPaidROEOrig AS DECIMAL(38, 15)),
        PAYMENT_AUTH_DATE = CAST(cm.dtMovementDate AS DATETIME ),
        STATSHEADERSEQ = CAST('LCCRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        STATSSECTIONSEQ = CAST('LCPRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255))
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        WHERE 1=1
        AND CEDED_MSTR_PLCY_OID <> '9033237' 
        AND cm.dFacRIPaidThisTimeOrigShare <> 0

        UPDATE C -- reserve
        SET 
        CLM_TXN_HDR = CAST('LCRRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLM_TXN_AMT =CAST('LCRRI' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
        CLAIMTRANSACTIONFXRATE = CAST(CM.dReserveROEOrig AS DECIMAL(38, 15)),
        PAYMENT_AUTH_DATE =CAST('01/01/1900' AS DATETIME ),
        STATSHEADERSEQ = CAST(null AS VARCHAR(255)),
        STATSSECTIONSEQ = CAST(null AS VARCHAR(255))
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        WHERE 1=1
        AND CEDED_MSTR_PLCY_OID <> '9033237' 
        AND cm.dFacRIReserveOrigShare <> 0
        AND cm.dFacRIPaidThisTimeOrigShare = 0

        --*************


        ;with CTE_Trust AS
            (
            SELECT            
               cm.lClaimMovementKey AS lClaimMovementKey,
               psi.lTypeOfTrustFundKey AS lTypeOfTrustFundKey,
               ROW_NUMBER() over (PARTITION BY lClaimMovementKey ORDER BY lTypeOfTrustFundKey DESC) AS RowNum  
            FROM        SRC_LLOYDS_DB.dbo.ClaimMovement cm
            INNER JOIN  SRC_LLOYDS_DB.dbo.PolicySigning psi 
            ON CONVERT(VARCHAR(8), psi.dtSigningDate, 112) + CAST(psi.nSigningNo AS VARCHAR(6)) = cm.sPaymentReference
           
            )

        UPDATE C
        SET BANK_ACCT_DESC = lba.BankAccountDesc
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
        LEFT JOIN CTE_Trust trust
        ON trust.lClaimMovementKey = CM.lClaimMovementKey
        LEFT JOIN SRC_LLOYDS_DB.lkp.LOOKUP_BANK_ACCOUNT lba
        ON 
            ( 
             trust.lTypeOfTrustFundKey = lba.lTypeOfTrustFundKey
             AND
             CM.lSettCcyKey = lba.lSettlementCurrencyKey
             ) 
        WHERE trust.RowNum = 1


        UPDATE  c
        SET     --SELECT 
                REPORTING_DAY__OID = CASE WHEN cm.dtMovementDate > '2014-03-15'
                                          THEN CAST(RIGHT(CONVERT(VARCHAR, x.new_transaction_date, 101),
                                                          4) + 'M'
                                               + LEFT(CONVERT(VARCHAR, x.new_transaction_date, 101),
                                                      2) + 'D'
                                               + SUBSTRING(CONVERT(VARCHAR, x.new_transaction_date, 101),
                                                           4, 2) AS VARCHAR(10))
                                          ELSE CAST(RIGHT(CONVERT(VARCHAR, cm.dtMovementDate, 101),
                                                          4) + 'M'
                                               + LEFT(CONVERT(VARCHAR, cm.dtMovementDate, 101),
                                                      2) + 'D'
                                               + SUBSTRING(CONVERT(VARCHAR, cm.dtMovementDate, 101),
                                                           4, 2) AS VARCHAR(10))
                                     END ,
                ENTRY_DATE_DAY__OID = CASE WHEN cm.dtMovementDate > '2014-03-15'
                                           THEN CAST(RIGHT(CONVERT(VARCHAR, x.new_transaction_date, 101),
                                                           4) + 'M'
                                                + LEFT(CONVERT(VARCHAR, x.new_transaction_date, 101),
                                                       2) + 'D'
                                                + SUBSTRING(CONVERT(VARCHAR, x.new_transaction_date, 101),
                                                            4, 2) AS VARCHAR(10))
                                           ELSE CAST(RIGHT(CONVERT(VARCHAR, cm.dtMovementDate, 101),
                                                           4) + 'M'
                                                + LEFT(CONVERT(VARCHAR, cm.dtMovementDate, 101),
                                                       2) + 'D'
                                                + SUBSTRING(CONVERT(VARCHAR, cm.dtMovementDate, 101),
                                                            4, 2) AS VARCHAR(10))
                                      END
          --,
          --x.new_transaction_date
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
                INNER JOIN SRC_LLOYDS_DB..ClaimMovement cm ON cm.lClaimMovementKey = c.lClaimMovementKey
                INNER JOIN ( SELECT external_key ,
                                    insert_datetime AS new_transaction_date ,
                                    CASE WHEN ap1.accounting_period_key < 160
                                         THEN ap1.accounting_period_key
                                         ELSE ap2.accounting_period_key
                                    END accounting_period_key ,
                                    CASE WHEN ap1.accounting_period_key < 160
                                         THEN ap1.accounting_period_start_date
                                         ELSE ap2.accounting_period_start_date
                                    END accounting_period_start_date
                             FROM   ( SELECT    RANK() OVER ( PARTITION BY external_key ORDER BY insert_datetime ASC ) AS rnk ,
                                                external_key ,
                                                insert_datetime ,
                                                movement_date ,
                                                accounting_period_key
                                      FROM      Insight.mapping.claim_transactions ct
                                    ) AS a
                                    CROSS APPLY AW_STG.dbo.get_transaction_date(a.insert_datetime,
                                                                      '2010-01-01') d
                                    INNER JOIN Insight.dbo.accounting_periods ap1 ON d.accounting_period_key = ap1.accounting_period_key
                                    INNER JOIN Insight.dbo.accounting_periods ap2 ON a.accounting_period_key = ap2.accounting_period_key
                             WHERE  rnk = 1
                           ) d ON d.external_key = c.lClaimMovementKey
                CROSS APPLY AW_STG.dbo.get_transaction_date(d.new_transaction_date,
                                                            '2010-01-01') x
        WHERE   c.lClaimMovementKey IS NOT NULL 

        ------------------------------------------------------------------------
        -- Update date id format from day_code to be_id
        ------------------------------------------------------------------------
        -- 2022-08-08 ststeedman SD-186301 The first section appears to be faulty
        --                                 and should update each field separately.
        --                                 So far, only two fields are individually
        --                                 updated.      
        ------------------------------------------------------------------------

        ------------------------------------------------------------------------
        -- Sets several dates to be the same as ENTRY_DATE_DAY__OID date 
        ------------------------------------------------------------------------
        UPDATE c
        SET c.ENTRY_DATE_DAY__OID = time.be_id,
            c.CLM_PAID_FROM_DAY__OID = time.be_id,
            c.CLM_PAID_TO_DAY__OID = time.be_id,
            c.PAYMENT_DAY__OID = time.be_id,
            c.POSTING_DAY__OID = time.be_id
            -- c.REPORTING_DAY__OID = time.be_id, [was removed prior - see below]
            -- c.TRANSACTION_DATE_DAY__OID = time.be_id -- 2022-07-26 ststeedman SD-186301 Removed
        FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c JOIN  
        EDW_PREPROD.dbo.MAP_TIME time 
        ON  time.DAY_CODE = c.ENTRY_DATE_DAY__OID	
        WHERE DIRECT_MSTR_PLCY_OID LIKE 'LSD%'

        ------------------------------------------------------------------------
        -- REPORTING_DAY__OID
        ------------------------------------------------------------------------
        -- 2022-08-08 ststeedman SD-186301 This existing section appears to have 
        --                                 corrected the faulty code in the above 
        --                                 for this date only
        ------------------------------------------------------------------------
        UPDATE c
        SET c.REPORTING_DAY__OID = time.be_id
        FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c JOIN  
        EDW_PREPROD.dbo.MAP_TIME time 
        ON  time.DAY_CODE = c.REPORTING_DAY__OID	
        WHERE DIRECT_MSTR_PLCY_OID LIKE 'LSD%'

        ------------------------------------------------------------------------
        -- TRANSACTION_DATE_DAY__OID
        ------------------------------------------------------------------------
        -- 2022-08-08 ststeedman SD-186301 Identical fix as previous for this
        --                                 date field only
        ------------------------------------------------------------------------
        UPDATE c
        SET c.TRANSACTION_DATE_DAY__OID = time.be_id
        FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c JOIN  
        EDW_PREPROD.dbo.MAP_TIME time 
        ON  time.DAY_CODE = c.TRANSACTION_DATE_DAY__OID	
        WHERE DIRECT_MSTR_PLCY_OID LIKE 'LSD%'


        UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN SET ENTRY_DATE_DAY__OID = '120481'
        where lclaimmovementkey in (7785,7790,7796,7787)

        UPDATE  c
        SET c.PAYEE_OID = p.be_id
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN EDW_PREPROD.dbo.ATT_PAYEE p
        ON c.PAYEE_OID = p.PAYEE_CD
        WHERE DIRECT_MSTR_PLCY_OID LIKE 'LSD%'



        UPDATE 
          EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
        SET
          CLM_INC_TOT_USD= CLM_PD_USD + CLM_RES_USD ,
          CLM_PD_GR_USD= CLM_PD_USD + CLM_PD_RI_USD,
          CLM_PD_GR_ORIG= CLM_PD_ORIG + CLM_PD_RI_ORIG,
          CLM_INC_TOT_ORIG= CLM_PD_USD + CLM_RES_USD,
          CLM_INC_TOT_RI_ORIG=CLM_PD_RI_USD + CLM_RES_RI_USD,
          CLM_INC_TOT_RI_USD=CLM_PD_RI_USD + CLM_RES_RI_USD,
          CLM_INC_TOT_GRS_ORIG= CLM_PD_ORIG+ CLM_RES_ORIG+ CLM_RES_RI_ORIG+ CLM_PD_RI_ORIG ,
          CLM_INC_TOT_GRS_USD= CLM_PD_USD+ CLM_RES_USD+ CLM_RES_RI_USD+ CLM_PD_RI_USD
        WHERE
          DIRECT_MSTR_PLCY_OID like 'LSD%'
        	
        UPDATE  rs
        SET     REINSDESIGNATIONCODE2 = rd.RD2Code
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
          INNER JOIN EDW_PREPROD.dbo.LOOKUP_OB_RD2CODES rd 
            ON rd.PolicyNumber = mpd.plcy_nbr
          INNER JOIN EDW_PREPROD.whsusr.RS_DIRECT_CLAIM_IN rs 
            ON rs.direct_mstr_plcy_oid = mpd.be_id	



/*Syndicate Fund update - PM */


UPDATE C
SET 
							CLAIM_MVMT_TYPE_2_OID = @vst_LLF_BEID,--416833437  ,
							CLM_INC_TOT_USD  =0,
							CLM_IND_PD_RI_ORIG =0,
							CLM_IND_RES_FGU_ORIG =0,
							CLM_IND_RES_RI_USD =0,
							CLM_PD_RI_ORIG =0,
							CLM_PD_RI_USD =0,
							CLM_PD_USD =0,
							CLM_RES_FGU_ORIG =0,
							CLM_RES_FGU_USD =0,
							CLM_IND_PD_ORIG =0,
							CLM_IND_PD_RI_USD =0,
							CLM_IND_RES_FGU_USD =0,
							CLM_IND_RES_ORIG =0,
							CLM_IND_RES_RI_ORIG =0,
							CLM_RES_RI_ORIG =0,
							CLM_RES_RI_USD  =0,
							CLM_IND_RES_USD =0, 
							CLM_PD_GR_USD =0,
							CLM_PD_GR_ORIG =0,
							CLM_PD_ORIG =0,
							CLM_SAL_RES_USD =0, 
							CLM_SUB_PD_ORIG =0,
							CLM_SUB_PD_RI_ORIG =0,
							CLM_EXP_PD_RI_USD =0,
							CLM_EXP_PD_RI_ORIG =0,
							CLM_EXP_PD_ORIG =0,
							CLM_EXP_PD_USD =0,
							CLM_INC_TOT_ORIG =0,
							CLM_INC_TOT_RI_ORIG =0,
							CLM_INC_TOT_RI_USD =0,
							CLM_IND_PD_USD =0,
							CLM_SUB_PD_RI_USD =0,
							CLM_SAL_PD_ORIG =0,
							CLM_LEG_RES_FGU_ORIG =0,
							CLM_LEG_RES_FGU_USD =0,
							CLM_LEG_RES_ORIG =0,
							CLM_ALAE_PD_RI_USD =0,
							CLM_ALAE_PD_USD =0,
							CLM_ALAE_RES_FGU_ORIG =0,
							CLM_EXP_RES_FGU_ORIG =0,
							CLM_EXP_RES_FGU_USD =0,
							CLM_EXP_RES_ORIG =0,
							CLM_SUB_RES_RI_ORIG =0,
							CLM_LEG_RES_RI_ORIG =0,
							CLM_LEG_RES_RI_USD =0,
							CLM_EXP_RES_RI_ORIG =0,
							CLM_EXP_RES_RI_USD =0,
							CLM_EXP_RES_USD =0,
							CLM_LEG_PD_ORIG =0,
							CLM_LEG_PD_RI_ORIG =0,
							CLM_LEG_RES_USD =0,
							CLM_LEG_PD_RI_USD =0,
							CLM_LIT_PD_ORIG =0,
							CLM_LEG_PD_USD =0,
							CLM_LIT_PD_RI_ORIG =0,
							CLM_LIT_PD_RI_USD =0,
							CLM_LIT_PD_USD =0,
							CLM_LIT_RES_FGU_ORIG =0,
							CLM_LIT_RES_FGU_USD =0,
							CLM_LIT_RES_ORIG =0,
							CLM_LIT_RES_RI_ORIG =0,
							CLM_SAL_PD_RI_ORIG =0,
							CLM_SAL_PD_USD =0,
							CLM_SAL_RES_FGU_ORIG =0,
							CLM_SAL_RES_FGU_USD =0,
							CLM_SAL_RES_RI_ORIG =0,
							CLM_SAL_RES_RI_USD =0,
							MVMT_AMT_USD =0,
							CLM_LIT_RES_RI_USD =0,
							CLM_LIT_RES_USD =0,
							CLM_SUB_PD_USD =0,
							CLM_SUB_RES_FGU_USD =0,
							CLM_DEF_RES_USD =0,
							CLM_ALAE_RES_FGU_USD =0,
							CLM_ALAE_RES_ORIG =0,
							CLM_ALAE_RES_RI_ORIG =0,
							CLM_SUB_RES_ORIG =0,
							CLM_INC_TOT_GRS_ORIG =0,
							CLM_INC_TOT_GRS_USD =0,
							CLM_ALAE_RES_RI_USD =0,
							CLM_SUB_RES_RI_USD =0,
							CLM_ALAE_RES_USD =0,
							CLM_SUB_RES_USD =0,
							CLM_DEF_PD_ORIG =0,
							MVMT_AMT =0,
							CLM_DEF_PD_RI_ORIG =0,
							CLM_DEF_PD_RI_USD =0,   -- CLM_DEF_PD_RI_USD
							CLM_DEF_PD_USD =0,
							CLM_DEF_RES_FGU_ORIG =0,
							CLM_DEF_RES_FGU_USD =0,
							CLM_DEF_RES_ORIG =0,
							CLM_SUB_RES_FGU_ORIG =0,
							CLM_DEF_RES_RI_ORIG =0,
							CLM_DEF_RES_RI_USD =0,
--							TRN_AMT =0,
							CLM_RES_USD =0,
--							TRAN_AMT_USD =0,
							CLM_SAL_PD_RI_USD =0,
							CLM_SAL_RES_ORIG =0,
							CLM_ALAE_PD_ORIG =0,
							CLM_ALAE_PD_RI_ORIG =0,
							DEF_DED_PD =0,
							IND_DED_PD =0,
							DEF_DED_RES =0,
							IND_DED_RES =0,
							DEF_DED_RECOVERED =0,
							IND_DED_RECOVERED =0,
							LAE_RECOVERED =0,
							IND_OTHER_RECOVERED =0,
							--TRANSACTION_INS_CD ,
							--FINPRODGROUP ,
							--RESERVEGROUP ,
							--COVERAGE ,
							--INVOICE_NUMBER ,
							--MEDICAL_1099 ,
							--ATTORNEY_1099 ,
							--CLAIMANT_OTHER_INCOME_1099 ,
							--PAYMENTMETHOD ,
							CLM_DEF_RES_USD_CALC =0,
							CLM_IND_RES_USD_CALC =0,
							CLM_LEG_RES_USD_CALC =0,
							CLM_LIT_RES_USD_CALC =0,
							CLM_PD_RI_SETT =0,
							CLM_PD_SETT =0,
							CLM_RES_ORIG =0,
							CLM_RES_USD_CALC =0,
							CLM_SAL_RES_USD_CALC =0,
							CLM_SUB_RES_USD_CALC =0,
							MVMT_AMT_SETT =0,
							CLM_ALAE_RES_USD_CALC =0,
							CLM_EXP_RES_USD_CALC =0,
							--PART_OID ,
							--SettCurrCode ,
							--BANK_ACCT_DESC ,
							--c.dSettROE ,
							--dSignedLinePC ,
							--c.lClaimMovementKey ,
							--REINSDESIGNATIONCODE1 ,
							--REINSDESIGNATIONCODE2 ,
							DEF_DED_PD_ORIG =0,
							IND_DED_PD_ORIG =0,
							DEF_DED_RES_ORIG =0,
							IND_DED_RES_ORIG =0,
							DEF_DED_RECOVERED_ORIG =0,
							IND_DED_RECOVERED_ORIG =0,
							LAE_RECOVERED_ORIG =0,
							IND_OTHER_RECOVERED_ORIG =0,
							--solvency_II_regulatory_key ,
							--DRG_TRANSACTIONTYPE ,
							--PAYMENTDELIVERYTYPE ,
							--MBU ,
							--L01 ,
							--L02 , 
							--L03 ,
							--L04 ,
							--L05 ,
							--L06 ,
							--L07 ,
							--L08 ,
							--L09 ,
							--L10 ,
							--GD1 ,
							--RPTCURR1,
							--RPTCURR1_CD ,
							--RPTCURR2 ,
							--RPTCURR2_CD ,
							--'04/01/2022'  accounting_period_date ,
							--source_key ,
							--is_procede ,
							--SETTL_RPTCURR1 ,
							--SETTL_RPTCURR2 ,
							--audit_number ,
							--GD8, 
							--PAYMENT_COMMENT ,
							--Routing_Number ,
							--Account_Number ,
							--Standard_Entry_Class_Code ,
							--ActuarialLOB ,
--							Medical_Transaction ,
--							GL_monthly_rate ,
							clm_res_usd_GL_monthly =0,
							clm_res_ri_usd_GL_monthly  =0,
							TRANSACTION_REFERENCE =TRANSACTION_REFERENCE +'-PS'

									FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
									JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
									ON c.lClaimMovementKey = CM.lClaimMovementKey
									INNER JOIN SRC_LLOYDS_DB.dbo.ClaimBureauLloyds CBL ON CBL.lClaimKey = CM.lClaimKey
									LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key
									WHERE TFIL4.sFILCode4  like 'LF%'
									and c.TRN_AMT !=0




        IF EXISTS ( SELECT 1
					FROM EDW_PREPROD.dbo.partition_manager
					WHERE table_name = 'ALL'
					AND current_partition_date = '2022-05-01 00:00:00.000' )
            BEGIN



							-------------Add Reversing and Add new transactons ----------------------------

							Insert into  
									EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
                        ( DIRECT_MSTR_PLCY_OID ,
                          CEDED_MSTR_PLCY_OID ,
                          CLAIM_MVMT_TYPE_2_OID ,
                          CLM_SECT_OID ,
                          CLM_PAID_FROM_DAY__OID ,
                          CLM_PAID_TO_DAY__OID ,
                          ENTRY_DATE_DAY__OID ,
                          FGU_AMOUNT_OID ,
                          GGN_OUTSTANDING_TYPE_OID ,
                          ORIG_ORIG_CURR_OID ,
                          OUTSTANDING_PAYMENT_OID ,
                          RI_ATTACHMENT_SEQUENCE_OI ,
                          PAYMENT_DAY__OID ,
                          PAYEE_OID ,
                          OS_STATUS_OID ,
                          POSTING_DAY__OID ,
                          REPORTING_DAY__OID ,
                          TRANSACTION_DATE_DAY__OID ,
                          AUTH_STATUS_OID ,
                          CLM_USR_OID ,
                          AMOUNT_RETAINED_FLAG_OID ,
                          CLAIM_PAYMENT_AUTH_OID ,
                          TRANSACTION_REFERENCE ,
                          TRANSACTION_DATE ,
                          PAYMENT_AUTH_DATE ,
                          PAYMENT_AUTH_TIME ,
                          CLM_TXN_ASLOB ,
                          STATSHEADERSEQ ,
                          STATSSECTIONSEQ ,
                          CLM_TXN_HDR ,
                          CLM_TXN_AMT ,
                          CLAIMTRANSACTIONFXRATE ,
                          TRANSACTIONICPFLAG ,
                          TRANSACTIONICP ,
                          CLM_INC_TOT_USD ,
                          CLM_IND_PD_RI_ORIG ,
                          CLM_IND_RES_FGU_ORIG ,
                          CLM_IND_RES_RI_USD ,
                          CLM_PD_RI_ORIG ,
                          CLM_PD_RI_USD ,
                          CLM_PD_USD ,
                          CLM_RES_FGU_ORIG ,
                          CLM_RES_FGU_USD ,
                          CLM_IND_PD_ORIG ,
                          CLM_IND_PD_RI_USD ,
                          CLM_IND_RES_FGU_USD ,
                          CLM_IND_RES_ORIG ,
                          CLM_IND_RES_RI_ORIG ,
                          CLM_RES_RI_ORIG ,
                          CLM_RES_RI_USD ,
                          CLM_IND_RES_USD ,
                          CLM_PD_GR_USD ,
                          CLM_PD_GR_ORIG ,
                          CLM_PD_ORIG ,
                          CLM_SAL_RES_USD ,
                          CLM_SUB_PD_ORIG ,
                          CLM_SUB_PD_RI_ORIG ,
                          CLM_EXP_PD_RI_USD ,
                          CLM_EXP_PD_RI_ORIG ,
                          CLM_EXP_PD_ORIG ,
                          CLM_EXP_PD_USD ,
                          CLM_INC_TOT_ORIG ,
                          CLM_INC_TOT_RI_ORIG ,
                          CLM_INC_TOT_RI_USD ,
                          CLM_IND_PD_USD ,
                          CLM_SUB_PD_RI_USD ,
                          CLM_SAL_PD_ORIG ,
                          CLM_LEG_RES_FGU_ORIG ,
                          CLM_LEG_RES_FGU_USD ,
                          CLM_LEG_RES_ORIG ,
                          CLM_ALAE_PD_RI_USD ,
                          CLM_ALAE_PD_USD ,
                          CLM_ALAE_RES_FGU_ORIG ,
                          CLM_EXP_RES_FGU_ORIG ,
                          CLM_EXP_RES_FGU_USD ,
                          CLM_EXP_RES_ORIG ,
                          CLM_SUB_RES_RI_ORIG ,
                          CLM_LEG_RES_RI_ORIG ,
                          CLM_LEG_RES_RI_USD ,
                          CLM_EXP_RES_RI_ORIG ,
                          CLM_EXP_RES_RI_USD ,
                          CLM_EXP_RES_USD ,
                          CLM_LEG_PD_ORIG ,
                          CLM_LEG_PD_RI_ORIG ,
                          CLM_LEG_RES_USD ,
                          CLM_LEG_PD_RI_USD ,
                          CLM_LIT_PD_ORIG ,
                          CLM_LEG_PD_USD ,
                          CLM_LIT_PD_RI_ORIG ,
                          CLM_LIT_PD_RI_USD ,
                          CLM_LIT_PD_USD ,
                          CLM_LIT_RES_FGU_ORIG ,
                          CLM_LIT_RES_FGU_USD ,
                          CLM_LIT_RES_ORIG ,
                          CLM_LIT_RES_RI_ORIG ,
                          CLM_SAL_PD_RI_ORIG ,
                          CLM_SAL_PD_USD ,
                          CLM_SAL_RES_FGU_ORIG ,
                          CLM_SAL_RES_FGU_USD ,
                          CLM_SAL_RES_RI_ORIG ,
                          CLM_SAL_RES_RI_USD ,
                          MVMT_AMT_USD ,
                          CLM_LIT_RES_RI_USD ,
                          CLM_LIT_RES_USD ,
                          CLM_SUB_PD_USD ,
                          CLM_SUB_RES_FGU_USD ,
                          CLM_DEF_RES_USD ,
                          CLM_ALAE_RES_FGU_USD ,
                          CLM_ALAE_RES_ORIG ,
                          CLM_ALAE_RES_RI_ORIG ,
                          CLM_SUB_RES_ORIG ,
                          CLM_INC_TOT_GRS_ORIG ,
                          CLM_INC_TOT_GRS_USD ,
                          CLM_ALAE_RES_RI_USD ,
                          CLM_SUB_RES_RI_USD ,
                          CLM_ALAE_RES_USD ,
                          CLM_SUB_RES_USD ,
                          CLM_DEF_PD_ORIG ,
                          MVMT_AMT ,
                          CLM_DEF_PD_RI_ORIG ,
                          CLM_DEF_PD_RI_USD ,
                          CLM_DEF_PD_USD ,
                          CLM_DEF_RES_FGU_ORIG ,
                          CLM_DEF_RES_FGU_USD ,
                          CLM_DEF_RES_ORIG ,
                          CLM_SUB_RES_FGU_ORIG ,
                          CLM_DEF_RES_RI_ORIG ,
                          CLM_DEF_RES_RI_USD ,
                          TRN_AMT ,
                          CLM_RES_USD ,
                          TRAN_AMT_USD ,
                          CLM_SAL_PD_RI_USD ,
                          CLM_SAL_RES_ORIG ,
                          CLM_ALAE_PD_ORIG ,
                          CLM_ALAE_PD_RI_ORIG ,
                          DEF_DED_PD ,
                          IND_DED_PD ,
                          DEF_DED_RES ,
                          IND_DED_RES ,
                          DEF_DED_RECOVERED ,
                          IND_DED_RECOVERED ,
                          LAE_RECOVERED ,
                          IND_OTHER_RECOVERED ,
                          TRANSACTION_INS_CD ,
                          FINPRODGROUP ,
                          RESERVEGROUP ,
                          COVERAGE ,
                          INVOICE_NUMBER ,
                          MEDICAL_1099 ,
                          ATTORNEY_1099 ,
                          CLAIMANT_OTHER_INCOME_1099 ,
                          PAYMENTMETHOD ,
                          CLM_DEF_RES_USD_CALC ,
                          CLM_IND_RES_USD_CALC ,
                          CLM_LEG_RES_USD_CALC ,
                          CLM_LIT_RES_USD_CALC ,
                          CLM_PD_RI_SETT ,
                          CLM_PD_SETT ,
                          CLM_RES_ORIG ,
                          CLM_RES_USD_CALC ,
                          CLM_SAL_RES_USD_CALC ,
                          CLM_SUB_RES_USD_CALC ,
                          MVMT_AMT_SETT ,
                          CLM_ALAE_RES_USD_CALC ,
                          CLM_EXP_RES_USD_CALC ,
                          PART_OID ,
                          SettCurrCode ,
                          BANK_ACCT_DESC ,
                          dSettROE ,
                          dSignedLinePC ,
                          lClaimMovementKey ,
                          REINSDESIGNATIONCODE1 ,
                          REINSDESIGNATIONCODE2 ,
                          DEF_DED_PD_ORIG ,
                          IND_DED_PD_ORIG ,
                          DEF_DED_RES_ORIG ,
                          IND_DED_RES_ORIG ,
                          DEF_DED_RECOVERED_ORIG ,
                          IND_DED_RECOVERED_ORIG ,
                          LAE_RECOVERED_ORIG ,
                          IND_OTHER_RECOVERED_ORIG ,
                          solvency_II_regulatory_key ,
                          DRG_TRANSACTIONTYPE ,
                          PAYMENTDELIVERYTYPE ,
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
                          RPTCURR1 ,
                          RPTCURR1_CD ,
                          RPTCURR2 ,
                          RPTCURR2_CD ,
                          accounting_period_date ,
                          source_key ,
                          is_procede ,
                          SETTL_RPTCURR1 ,
                          SETTL_RPTCURR2 ,
                          audit_number ,
                          GD8 ,
                          PAYMENT_COMMENT ,
                          Routing_Number ,
                          Account_Number ,
                          Standard_Entry_Class_Code ,
                          ActuarialLOB ,
                          Medical_Transaction ,
                          GL_monthly_rate ,
                          clm_res_usd_GL_monthly ,
                          clm_res_ri_usd_GL_monthly
                        )


							select 
							DIRECT_MSTR_PLCY_OID ,
							CEDED_MSTR_PLCY_OID ,
							CLAIM_MVMT_TYPE_2_OID ,
							CLM_SECT_OID ,
							CLM_PAID_FROM_DAY__OID ,
							CLM_PAID_TO_DAY__OID ,
							@vst_ENTRY_DATE_DAY__OID ENTRY_DATE_DAY__OID ,  -- to fix for May month 
							FGU_AMOUNT_OID ,
							GGN_OUTSTANDING_TYPE_OID ,
							ORIG_ORIG_CURR_OID ,
							OUTSTANDING_PAYMENT_OID ,
							RI_ATTACHMENT_SEQUENCE_OI ,
							PAYMENT_DAY__OID ,
							PAYEE_OID ,
							OS_STATUS_OID ,
							POSTING_DAY__OID ,
							@vst_ENTRY_DATE_DAY__OID REPORTING_DAY__OID ,
							TRANSACTION_DATE_DAY__OID ,
							AUTH_STATUS_OID ,
							CLM_USR_OID ,
							AMOUNT_RETAINED_FLAG_OID ,
							CLAIM_PAYMENT_AUTH_OID ,
							TRANSACTION_REFERENCE ,
							TRANSACTION_DATE ,
							PAYMENT_AUTH_DATE ,
							PAYMENT_AUTH_TIME ,
							CLM_TXN_ASLOB ,
							STATSHEADERSEQ ,
							STATSSECTIONSEQ ,
							CLM_TXN_HDR ,
							CLM_TXN_AMT ,
							CLAIMTRANSACTIONFXRATE ,
							TRANSACTIONICPFLAG ,
							TRANSACTIONICP ,
							CLM_INC_TOT_USD  *-1,
							CLM_IND_PD_RI_ORIG *-1,
							CLM_IND_RES_FGU_ORIG *-1,
							CLM_IND_RES_RI_USD *-1,
							CLM_PD_RI_ORIG *-1,
							CLM_PD_RI_USD *-1,
							CLM_PD_USD *-1,
							CLM_RES_FGU_ORIG *-1,
							CLM_RES_FGU_USD *-1,
							CLM_IND_PD_ORIG *-1,
							CLM_IND_PD_RI_USD *-1,
							CLM_IND_RES_FGU_USD *-1,
							CLM_IND_RES_ORIG *-1,
							CLM_IND_RES_RI_ORIG *-1,
							CLM_RES_RI_ORIG *-1,
							CLM_RES_RI_USD  *-1,
							CLM_IND_RES_USD *-1, 
							CLM_PD_GR_USD *-1,
							CLM_PD_GR_ORIG *-1,
							CLM_PD_ORIG *-1,
							CLM_SAL_RES_USD *-1, 
							CLM_SUB_PD_ORIG *-1,
							CLM_SUB_PD_RI_ORIG *-1,
							CLM_EXP_PD_RI_USD *-1,
							CLM_EXP_PD_RI_ORIG *-1,
							CLM_EXP_PD_ORIG *-1,
							CLM_EXP_PD_USD *-1,
							CLM_INC_TOT_ORIG *-1,
							CLM_INC_TOT_RI_ORIG *-1,
							CLM_INC_TOT_RI_USD *-1,
							CLM_IND_PD_USD *-1,
							CLM_SUB_PD_RI_USD *-1,
							CLM_SAL_PD_ORIG *-1,
							CLM_LEG_RES_FGU_ORIG *-1,
							CLM_LEG_RES_FGU_USD *-1,
							CLM_LEG_RES_ORIG *-1,
							CLM_ALAE_PD_RI_USD *-1,
							CLM_ALAE_PD_USD *-1,
							CLM_ALAE_RES_FGU_ORIG *-1,
							CLM_EXP_RES_FGU_ORIG *-1,
							CLM_EXP_RES_FGU_USD *-1,
							CLM_EXP_RES_ORIG *-1,
							CLM_SUB_RES_RI_ORIG *-1,
							CLM_LEG_RES_RI_ORIG *-1,
							CLM_LEG_RES_RI_USD *-1,
							CLM_EXP_RES_RI_ORIG *-1,
							CLM_EXP_RES_RI_USD *-1,
							CLM_EXP_RES_USD *-1,
							CLM_LEG_PD_ORIG *-1,
							CLM_LEG_PD_RI_ORIG *-1,
							CLM_LEG_RES_USD *-1,
							CLM_LEG_PD_RI_USD *-1,
							CLM_LIT_PD_ORIG *-1,
							CLM_LEG_PD_USD *-1,
							CLM_LIT_PD_RI_ORIG *-1,
							CLM_LIT_PD_RI_USD *-1,
							CLM_LIT_PD_USD *-1,
							CLM_LIT_RES_FGU_ORIG *-1,
							CLM_LIT_RES_FGU_USD *-1,
							CLM_LIT_RES_ORIG *-1,
							CLM_LIT_RES_RI_ORIG *-1,
							CLM_SAL_PD_RI_ORIG *-1,
							CLM_SAL_PD_USD *-1,
							CLM_SAL_RES_FGU_ORIG *-1,
							CLM_SAL_RES_FGU_USD *-1,
							CLM_SAL_RES_RI_ORIG *-1,
							CLM_SAL_RES_RI_USD *-1,
							MVMT_AMT_USD *-1,
							CLM_LIT_RES_RI_USD *-1,
							CLM_LIT_RES_USD *-1,
							CLM_SUB_PD_USD *-1,
							CLM_SUB_RES_FGU_USD *-1,
							CLM_DEF_RES_USD *-1,
							CLM_ALAE_RES_FGU_USD *-1,
							CLM_ALAE_RES_ORIG *-1,
							CLM_ALAE_RES_RI_ORIG *-1,
							CLM_SUB_RES_ORIG *-1,
							CLM_INC_TOT_GRS_ORIG *-1,
							CLM_INC_TOT_GRS_USD *-1,
							CLM_ALAE_RES_RI_USD *-1,
							CLM_SUB_RES_RI_USD *-1,
							CLM_ALAE_RES_USD *-1,
							CLM_SUB_RES_USD *-1,
							CLM_DEF_PD_ORIG *-1,
							MVMT_AMT *-1,
							CLM_DEF_PD_RI_ORIG *-1,
							CLM_DEF_PD_RI_USD * -1,
							CLM_DEF_PD_USD *-1,
							CLM_DEF_RES_FGU_ORIG *-1,
							CLM_DEF_RES_FGU_USD *-1,
							CLM_DEF_RES_ORIG *-1,
							CLM_SUB_RES_FGU_ORIG *-1,
							CLM_DEF_RES_RI_ORIG *-1,
							CLM_DEF_RES_RI_USD *-1,
							TRN_AMT *-1,
							CLM_RES_USD *-1,
							TRAN_AMT_USD *-1,
							CLM_SAL_PD_RI_USD *-1,
							CLM_SAL_RES_ORIG *-1,
							CLM_ALAE_PD_ORIG *-1,
							CLM_ALAE_PD_RI_ORIG *-1,
							DEF_DED_PD *-1,
							IND_DED_PD *-1,
							DEF_DED_RES *-1,
							IND_DED_RES *-1,
							DEF_DED_RECOVERED *-1,
							IND_DED_RECOVERED *-1,
							LAE_RECOVERED *-1,
							IND_OTHER_RECOVERED *-1,
							TRANSACTION_INS_CD ,
							FINPRODGROUP ,
							RESERVEGROUP ,
							COVERAGE ,
							INVOICE_NUMBER ,
							MEDICAL_1099 ,
							ATTORNEY_1099 ,
							CLAIMANT_OTHER_INCOME_1099 ,
							PAYMENTMETHOD ,
							CLM_DEF_RES_USD_CALC *-1,
							CLM_IND_RES_USD_CALC *-1,
							CLM_LEG_RES_USD_CALC *-1,
							CLM_LIT_RES_USD_CALC *-1,
							CLM_PD_RI_SETT *-1,
							CLM_PD_SETT *-1,
							CLM_RES_ORIG *-1,
							CLM_RES_USD_CALC *-1,
							CLM_SAL_RES_USD_CALC *-1,
							CLM_SUB_RES_USD_CALC *-1,
							MVMT_AMT_SETT *-1,
							CLM_ALAE_RES_USD_CALC *-1,
							CLM_EXP_RES_USD_CALC *-1,
							PART_OID ,
							SettCurrCode ,
							BANK_ACCT_DESC ,
							c.dSettROE ,
							dSignedLinePC ,
							c.lClaimMovementKey ,
							REINSDESIGNATIONCODE1 ,
							REINSDESIGNATIONCODE2 ,
							DEF_DED_PD_ORIG *-1,
							IND_DED_PD_ORIG *-1,
							DEF_DED_RES_ORIG *-1,
							IND_DED_RES_ORIG *-1,
							DEF_DED_RECOVERED_ORIG *-1,
							IND_DED_RECOVERED_ORIG *-1,
							LAE_RECOVERED_ORIG *-1,
							IND_OTHER_RECOVERED_ORIG *-1,
							solvency_II_regulatory_key ,
							DRG_TRANSACTIONTYPE ,
							PAYMENTDELIVERYTYPE ,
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
							RPTCURR1,
							RPTCURR1_CD ,
							RPTCURR2 ,
							RPTCURR2_CD ,
							'05/01/2022'  accounting_period_date ,
							source_key ,
							is_procede ,
							SETTL_RPTCURR1 ,
							SETTL_RPTCURR2 ,
							audit_number ,
							GD8, 
							PAYMENT_COMMENT ,
							Routing_Number ,
							Account_Number ,
							Standard_Entry_Class_Code ,
							ActuarialLOB ,
							Medical_Transaction ,
							GL_monthly_rate ,
							clm_res_usd_GL_monthly *-1,
							clm_res_ri_usd_GL_monthly  *-1

									FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM c
									JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
									ON c.lClaimMovementKey = CM.lClaimMovementKey
									INNER JOIN SRC_LLOYDS_DB.dbo.ClaimBureauLloyds CBL ON CBL.lClaimKey = CM.lClaimKey
									LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key
									WHERE TFIL4.sFILCode4  like 'LF%'
									and accounting_period_date < '5/01/2022' 
									and c.TRN_AMT !=0
									
									and CM.lClaimMovementKey not in (86964,
														164346,
														175748,
														60208,
														122617,
														165565,
														182285,
														182286,
														103005,
														162987,
														175765,
														89704,
														162972,
														177641,
														136361,
														158241,
														176525)



							----------------------- Insert with Claim code for LF------------
							Insert into  
									EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
                        ( DIRECT_MSTR_PLCY_OID ,
                          CEDED_MSTR_PLCY_OID ,
                          CLAIM_MVMT_TYPE_2_OID ,
                          CLM_SECT_OID ,
                          CLM_PAID_FROM_DAY__OID ,
                          CLM_PAID_TO_DAY__OID ,
                          ENTRY_DATE_DAY__OID ,
                          FGU_AMOUNT_OID ,
                          GGN_OUTSTANDING_TYPE_OID ,
                          ORIG_ORIG_CURR_OID ,
                          OUTSTANDING_PAYMENT_OID ,
                          RI_ATTACHMENT_SEQUENCE_OI ,
                          PAYMENT_DAY__OID ,
                          PAYEE_OID ,
                          OS_STATUS_OID ,
                          POSTING_DAY__OID ,
                          REPORTING_DAY__OID ,
                          TRANSACTION_DATE_DAY__OID ,
                          AUTH_STATUS_OID ,
                          CLM_USR_OID ,
                          AMOUNT_RETAINED_FLAG_OID ,
                          CLAIM_PAYMENT_AUTH_OID ,
                          TRANSACTION_REFERENCE ,
                          TRANSACTION_DATE ,
                          PAYMENT_AUTH_DATE ,
                          PAYMENT_AUTH_TIME ,
                          CLM_TXN_ASLOB ,
                          STATSHEADERSEQ ,
                          STATSSECTIONSEQ ,
                          CLM_TXN_HDR ,
                          CLM_TXN_AMT ,
                          CLAIMTRANSACTIONFXRATE ,
                          TRANSACTIONICPFLAG ,
                          TRANSACTIONICP ,
                          CLM_INC_TOT_USD ,
                          CLM_IND_PD_RI_ORIG ,
                          CLM_IND_RES_FGU_ORIG ,
                          CLM_IND_RES_RI_USD ,
                          CLM_PD_RI_ORIG ,
                          CLM_PD_RI_USD ,
                          CLM_PD_USD ,
                          CLM_RES_FGU_ORIG ,
                          CLM_RES_FGU_USD ,
                          CLM_IND_PD_ORIG ,
                          CLM_IND_PD_RI_USD ,
                          CLM_IND_RES_FGU_USD ,
                          CLM_IND_RES_ORIG ,
                          CLM_IND_RES_RI_ORIG ,
                          CLM_RES_RI_ORIG ,
                          CLM_RES_RI_USD ,
                          CLM_IND_RES_USD ,
                          CLM_PD_GR_USD ,
                          CLM_PD_GR_ORIG ,
                          CLM_PD_ORIG ,
                          CLM_SAL_RES_USD ,
                          CLM_SUB_PD_ORIG ,
                          CLM_SUB_PD_RI_ORIG ,
                          CLM_EXP_PD_RI_USD ,
                          CLM_EXP_PD_RI_ORIG ,
                          CLM_EXP_PD_ORIG ,
                          CLM_EXP_PD_USD ,
                          CLM_INC_TOT_ORIG ,
                          CLM_INC_TOT_RI_ORIG ,
                          CLM_INC_TOT_RI_USD ,
                          CLM_IND_PD_USD ,
                          CLM_SUB_PD_RI_USD ,
                          CLM_SAL_PD_ORIG ,
                          CLM_LEG_RES_FGU_ORIG ,
                          CLM_LEG_RES_FGU_USD ,
                          CLM_LEG_RES_ORIG ,
                          CLM_ALAE_PD_RI_USD ,
                          CLM_ALAE_PD_USD ,
                          CLM_ALAE_RES_FGU_ORIG ,
                          CLM_EXP_RES_FGU_ORIG ,
                          CLM_EXP_RES_FGU_USD ,
                          CLM_EXP_RES_ORIG ,
                          CLM_SUB_RES_RI_ORIG ,
                          CLM_LEG_RES_RI_ORIG ,
                          CLM_LEG_RES_RI_USD ,
                          CLM_EXP_RES_RI_ORIG ,
                          CLM_EXP_RES_RI_USD ,
                          CLM_EXP_RES_USD ,
                          CLM_LEG_PD_ORIG ,
                          CLM_LEG_PD_RI_ORIG ,
                          CLM_LEG_RES_USD ,
                          CLM_LEG_PD_RI_USD ,
                          CLM_LIT_PD_ORIG ,
                          CLM_LEG_PD_USD ,
                          CLM_LIT_PD_RI_ORIG ,
                          CLM_LIT_PD_RI_USD ,
                          CLM_LIT_PD_USD ,
                          CLM_LIT_RES_FGU_ORIG ,
                          CLM_LIT_RES_FGU_USD ,
                          CLM_LIT_RES_ORIG ,
                          CLM_LIT_RES_RI_ORIG ,
                          CLM_SAL_PD_RI_ORIG ,
                          CLM_SAL_PD_USD ,
                          CLM_SAL_RES_FGU_ORIG ,
                          CLM_SAL_RES_FGU_USD ,
                          CLM_SAL_RES_RI_ORIG ,
                          CLM_SAL_RES_RI_USD ,
                          MVMT_AMT_USD ,
                          CLM_LIT_RES_RI_USD ,
                          CLM_LIT_RES_USD ,
                          CLM_SUB_PD_USD ,
                          CLM_SUB_RES_FGU_USD ,
                          CLM_DEF_RES_USD ,
                          CLM_ALAE_RES_FGU_USD ,
                          CLM_ALAE_RES_ORIG ,
                          CLM_ALAE_RES_RI_ORIG ,
                          CLM_SUB_RES_ORIG ,
                          CLM_INC_TOT_GRS_ORIG ,
                          CLM_INC_TOT_GRS_USD ,
                          CLM_ALAE_RES_RI_USD ,
                          CLM_SUB_RES_RI_USD ,
                          CLM_ALAE_RES_USD ,
                          CLM_SUB_RES_USD ,
                          CLM_DEF_PD_ORIG ,
                          MVMT_AMT ,
                          CLM_DEF_PD_RI_ORIG ,
                          CLM_DEF_PD_RI_USD ,
                          CLM_DEF_PD_USD ,
                          CLM_DEF_RES_FGU_ORIG ,
                          CLM_DEF_RES_FGU_USD ,
                          CLM_DEF_RES_ORIG ,
                          CLM_SUB_RES_FGU_ORIG ,
                          CLM_DEF_RES_RI_ORIG ,
                          CLM_DEF_RES_RI_USD ,
                          TRN_AMT ,
                          CLM_RES_USD ,
                          TRAN_AMT_USD ,
                          CLM_SAL_PD_RI_USD ,
                          CLM_SAL_RES_ORIG ,
                          CLM_ALAE_PD_ORIG ,
                          CLM_ALAE_PD_RI_ORIG ,
                          DEF_DED_PD ,
                          IND_DED_PD ,
                          DEF_DED_RES ,
                          IND_DED_RES ,
                          DEF_DED_RECOVERED ,
                          IND_DED_RECOVERED ,
                          LAE_RECOVERED ,
                          IND_OTHER_RECOVERED ,
                          TRANSACTION_INS_CD ,
                          FINPRODGROUP ,
                          RESERVEGROUP ,
                          COVERAGE ,
                          INVOICE_NUMBER ,
                          MEDICAL_1099 ,
                          ATTORNEY_1099 ,
                          CLAIMANT_OTHER_INCOME_1099 ,
                          PAYMENTMETHOD ,
                          CLM_DEF_RES_USD_CALC ,
                          CLM_IND_RES_USD_CALC ,
                          CLM_LEG_RES_USD_CALC ,
                          CLM_LIT_RES_USD_CALC ,
                          CLM_PD_RI_SETT ,
                          CLM_PD_SETT ,
                          CLM_RES_ORIG ,
                          CLM_RES_USD_CALC ,
                          CLM_SAL_RES_USD_CALC ,
                          CLM_SUB_RES_USD_CALC ,
                          MVMT_AMT_SETT ,
                          CLM_ALAE_RES_USD_CALC ,
                          CLM_EXP_RES_USD_CALC ,
                          PART_OID ,
                          SettCurrCode ,
                          BANK_ACCT_DESC ,
                          dSettROE ,
                          dSignedLinePC ,
                          lClaimMovementKey ,
                          REINSDESIGNATIONCODE1 ,
                          REINSDESIGNATIONCODE2 ,
                          DEF_DED_PD_ORIG ,
                          IND_DED_PD_ORIG ,
                          DEF_DED_RES_ORIG ,
                          IND_DED_RES_ORIG ,
                          DEF_DED_RECOVERED_ORIG ,
                          IND_DED_RECOVERED_ORIG ,
                          LAE_RECOVERED_ORIG ,
                          IND_OTHER_RECOVERED_ORIG ,
                          solvency_II_regulatory_key ,
                          DRG_TRANSACTIONTYPE ,
                          PAYMENTDELIVERYTYPE ,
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
                          RPTCURR1 ,
                          RPTCURR1_CD ,
                          RPTCURR2 ,
                          RPTCURR2_CD ,
                          accounting_period_date ,
                          source_key ,
                          is_procede ,
                          SETTL_RPTCURR1 ,
                          SETTL_RPTCURR2 ,
                          audit_number ,
                          GD8 ,
                          PAYMENT_COMMENT ,
                          Routing_Number ,
                          Account_Number ,
                          Standard_Entry_Class_Code ,
                          ActuarialLOB ,
                          Medical_Transaction ,
                          GL_monthly_rate ,
                          clm_res_usd_GL_monthly ,
                          clm_res_ri_usd_GL_monthly
                        )



							select 
							DIRECT_MSTR_PLCY_OID ,
							CEDED_MSTR_PLCY_OID ,
							@vst_LLF_BEID  CLAIM_MVMT_TYPE_2_OID ,   --- LLF Lloyds Loss Fund   --416833437
							CLM_SECT_OID ,
							CLM_PAID_FROM_DAY__OID ,
							CLM_PAID_TO_DAY__OID ,
							ENTRY_DATE_DAY__OID ,
							FGU_AMOUNT_OID ,
							GGN_OUTSTANDING_TYPE_OID ,
							ORIG_ORIG_CURR_OID ,
							OUTSTANDING_PAYMENT_OID ,
							RI_ATTACHMENT_SEQUENCE_OI ,
							PAYMENT_DAY__OID ,
							PAYEE_OID ,
							OS_STATUS_OID ,
							POSTING_DAY__OID ,
							REPORTING_DAY__OID ,
							TRANSACTION_DATE_DAY__OID ,
							AUTH_STATUS_OID ,
							CLM_USR_OID ,
							AMOUNT_RETAINED_FLAG_OID ,
							CLAIM_PAYMENT_AUTH_OID ,
							TRANSACTION_REFERENCE + '-RS' as  TRANSACTION_REFERENCE ,
							TRANSACTION_DATE ,
							PAYMENT_AUTH_DATE ,
							PAYMENT_AUTH_TIME ,
							CLM_TXN_ASLOB ,
							STATSHEADERSEQ ,
							STATSSECTIONSEQ ,
							CLM_TXN_HDR ,
							CLM_TXN_AMT ,
							CLAIMTRANSACTIONFXRATE ,
							TRANSACTIONICPFLAG ,
							TRANSACTIONICP ,
							0 CLM_INC_TOT_USD ,
							0 CLM_IND_PD_RI_ORIG ,
							0 CLM_IND_RES_FGU_ORIG ,
							0 CLM_IND_RES_RI_USD,
							0 CLM_PD_RI_ORIG ,
							0 CLM_PD_RI_USD ,
							0 CLM_PD_USD ,
							0 CLM_RES_FGU_ORIG ,
							0 CLM_RES_FGU_USD ,
							0 CLM_IND_PD_ORIG ,
							0 CLM_IND_PD_RI_USD ,
							0 CLM_IND_RES_FGU_USD ,
							0 CLM_IND_RES_ORIG ,
							0 CLM_IND_RES_RI_ORIG ,
							0 CLM_RES_RI_ORIG ,
							0 CLM_RES_RI_USD  ,
							0 CLM_IND_RES_USD , 
							0 CLM_PD_GR_USD ,
							0 CLM_PD_GR_ORIG ,
							0 CLM_PD_ORIG ,
							0 CLM_SAL_RES_USD , 
							0 CLM_SUB_PD_ORIG ,
							0 CLM_SUB_PD_RI_ORIG ,
							0 CLM_EXP_PD_RI_USD  ,
							0 CLM_EXP_PD_RI_ORIG  ,
							0 CLM_EXP_PD_ORIG  ,
							0 CLM_EXP_PD_USD  ,
							0 CLM_INC_TOT_ORIG  ,
							0 CLM_INC_TOT_RI_ORIG  ,
							0 CLM_INC_TOT_RI_USD  ,
							0 CLM_IND_PD_USD  ,
							0 CLM_SUB_PD_RI_USD  ,
							0 CLM_SAL_PD_ORIG  ,
							0 CLM_LEG_RES_FGU_ORIG ,
							0 CLM_LEG_RES_FGU_USD  ,
							0 CLM_LEG_RES_ORIG  ,
							0 CLM_ALAE_PD_RI_USD  ,
							0 CLM_ALAE_PD_USD  ,
							0 CLM_ALAE_RES_FGU_ORIG  ,
							0 CLM_EXP_RES_FGU_ORIG  ,
							0 CLM_EXP_RES_FGU_USD  ,
							0 CLM_EXP_RES_ORIG  ,
							0 CLM_SUB_RES_RI_ORIG  ,
							0 CLM_LEG_RES_RI_ORIG  ,
							0 CLM_LEG_RES_RI_USD  ,
							0 CLM_EXP_RES_RI_ORIG  ,
							0 CLM_EXP_RES_RI_USD  ,
							0 CLM_EXP_RES_USD  ,
							0 CLM_LEG_PD_ORIG  ,
							0 CLM_LEG_PD_RI_ORIG  ,
							0 CLM_LEG_RES_USD  ,
							0 CLM_LEG_PD_RI_USD  ,
							0 CLM_LIT_PD_ORIG  ,
							0 CLM_LEG_PD_USD  ,
							0 CLM_LIT_PD_RI_ORIG  ,
							0 CLM_LIT_PD_RI_USD  ,
							0 CLM_LIT_PD_USD  ,
							0 CLM_LIT_RES_FGU_ORIG  ,
							0 CLM_LIT_RES_FGU_USD  ,
							0 CLM_LIT_RES_ORIG  ,
							0 CLM_LIT_RES_RI_ORIG  ,
							0 CLM_SAL_PD_RI_ORIG  ,
							0 CLM_SAL_PD_USD  ,
							0 CLM_SAL_RES_FGU_ORIG  ,
							0 CLM_SAL_RES_FGU_USD  ,
							0 CLM_SAL_RES_RI_ORIG  ,
							0 CLM_SAL_RES_RI_USD  ,
							0 MVMT_AMT_USD  ,
							0 CLM_LIT_RES_RI_USD  ,
							0 CLM_LIT_RES_USD  ,
							0 CLM_SUB_PD_USD  ,
							0 CLM_SUB_RES_FGU_USD  ,
							0 CLM_DEF_RES_USD  ,
							0 CLM_ALAE_RES_FGU_USD  ,
							0 CLM_ALAE_RES_ORIG  ,
							0 CLM_ALAE_RES_RI_ORIG  ,
							0 CLM_SUB_RES_ORIG  ,
							0 CLM_INC_TOT_GRS_ORIG  ,
							0 CLM_INC_TOT_GRS_USD  ,
							0 CLM_ALAE_RES_RI_USD  ,
							0 CLM_SUB_RES_RI_USD  ,
							0 CLM_ALAE_RES_USD  ,
							0 CLM_SUB_RES_USD  ,
							0 CLM_DEF_PD_ORIG  ,
							0 MVMT_AMT  ,
							0 CLM_DEF_PD_RI_ORIG  ,
							0 CLM_DEF_PD_RI_USD  ,
							0 CLM_DEF_PD_USD  ,
							0 CLM_DEF_RES_FGU_ORIG  ,
							0 CLM_DEF_RES_FGU_USD  ,
							0 CLM_DEF_RES_ORIG  ,
							0 CLM_SUB_RES_FGU_ORIG  ,
							0 CLM_DEF_RES_RI_ORIG  ,
							0 CLM_DEF_RES_RI_USD  ,
							TRN_AMT  ,                          -- Keep TRN AMT
							0 CLM_RES_USD  ,
							TRAN_AMT_USD  ,                     -- KEEP TRN_AMT_USD
							0 CLM_SAL_PD_RI_USD  ,
							0 CLM_SAL_RES_ORIG  ,
							0 CLM_ALAE_PD_ORIG  ,
							0 CLM_ALAE_PD_RI_ORIG  ,
							0 DEF_DED_PD  ,
							0 IND_DED_PD  ,
							0 DEF_DED_RES  ,
							0 IND_DED_RES  ,
							0 DEF_DED_RECOVERED  ,
							0 IND_DED_RECOVERED  ,
							0 LAE_RECOVERED  ,
							0 IND_OTHER_RECOVERED  ,
							TRANSACTION_INS_CD ,
							FINPRODGROUP ,
							RESERVEGROUP ,
							COVERAGE ,
							INVOICE_NUMBER ,
							MEDICAL_1099 ,
							ATTORNEY_1099 ,
							CLAIMANT_OTHER_INCOME_1099 ,
							PAYMENTMETHOD ,
							0 CLM_DEF_RES_USD_CALC  ,
							0 CLM_IND_RES_USD_CALC  ,
							0 CLM_LEG_RES_USD_CALC  ,
							0 CLM_LIT_RES_USD_CALC  ,
							0 CLM_PD_RI_SETT  ,
							0 CLM_PD_SETT  ,
							0 CLM_RES_ORIG  ,
							0 CLM_RES_USD_CALC  ,
							0 CLM_SAL_RES_USD_CALC  ,
							0 CLM_SUB_RES_USD_CALC  ,
							0 MVMT_AMT_SETT  ,
							0 CLM_ALAE_RES_USD_CALC  ,
							0 CLM_EXP_RES_USD_CALC  ,
							PART_OID ,
							SettCurrCode ,
							BANK_ACCT_DESC ,
							c.dSettROE ,
							dSignedLinePC ,
							c.lClaimMovementKey ,
							REINSDESIGNATIONCODE1 ,
							REINSDESIGNATIONCODE2 ,
							0 DEF_DED_PD_ORIG  ,
							0 IND_DED_PD_ORIG  ,
							0 DEF_DED_RES_ORIG  ,
							0 IND_DED_RES_ORIG  ,
							0 DEF_DED_RECOVERED_ORIG  ,
							0 IND_DED_RECOVERED_ORIG  ,
							0 LAE_RECOVERED_ORIG  ,
							0 IND_OTHER_RECOVERED_ORIG  ,
							solvency_II_regulatory_key ,
							DRG_TRANSACTIONTYPE ,
							PAYMENTDELIVERYTYPE ,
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
							RPTCURR1,
							RPTCURR1_CD ,
							RPTCURR2 ,
							RPTCURR2_CD ,
							'05/01/2022'  accounting_period_date ,
							source_key ,
							is_procede ,
							SETTL_RPTCURR1 ,
							SETTL_RPTCURR2 ,
							audit_number ,
							GD8, 
							PAYMENT_COMMENT ,
							Routing_Number ,
							Account_Number ,
							Standard_Entry_Class_Code ,
							ActuarialLOB ,
							Medical_Transaction ,
							GL_monthly_rate ,
							0 clm_res_usd_GL_monthly ,
							0 clm_res_ri_usd_GL_monthly  

									FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM c
									JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
									ON c.lClaimMovementKey = CM.lClaimMovementKey
									INNER JOIN SRC_LLOYDS_DB.dbo.ClaimBureauLloyds CBL ON CBL.lClaimKey = CM.lClaimKey
									LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key
									WHERE TFIL4.sFILCode4  like 'LF%'
									and accounting_period_date < '5/01/2022' 
									and c.TRN_AMT !=0

									and CM.lClaimMovementKey not in (86964,
														164346,
														175748,
														60208,
														122617,
														165565,
														182285,
														182286,
														103005,
														162987,
														175765,
														89704,
														162972,
														177641,
														136361,
														158241,
														176525)


-----------------------Ends Here Adding for LF-----------------------

/*
		UPDATE C -- reserve
        SET TRANSACTION_REFERENCE = TRANSACTION_REFERENCE + CASE WHEN TFIL4.sFILCode4  like 'LF%' then '-LF' else '' end  
		
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN c
        JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM
        ON c.lClaimMovementKey = CM.lClaimMovementKey
		INNER JOIN SRC_LLOYDS_DB.dbo.ClaimBureauLloyds CBL ON CBL.lClaimKey = CM.lClaimKey
		LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key
		WHERE TFIL4.sFILCode4  like 'LF%'


*/

/*Ends here - PM */


END


		/* Load reconciling records */

                INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
                        ( DIRECT_MSTR_PLCY_OID ,
                          CEDED_MSTR_PLCY_OID ,
                          CLAIM_MVMT_TYPE_2_OID ,
                          CLM_SECT_OID ,
                          CLM_PAID_FROM_DAY__OID ,
                          CLM_PAID_TO_DAY__OID ,
                          ENTRY_DATE_DAY__OID ,
                          FGU_AMOUNT_OID ,
                          GGN_OUTSTANDING_TYPE_OID ,
                          ORIG_ORIG_CURR_OID ,
                          OUTSTANDING_PAYMENT_OID ,
                          RI_ATTACHMENT_SEQUENCE_OI ,
                          PAYMENT_DAY__OID ,
                          PAYEE_OID ,
                          OS_STATUS_OID ,
                          POSTING_DAY__OID ,
                          REPORTING_DAY__OID ,
                          TRANSACTION_DATE_DAY__OID ,
                          AUTH_STATUS_OID ,
                          CLM_USR_OID ,
                          AMOUNT_RETAINED_FLAG_OID ,
                          CLAIM_PAYMENT_AUTH_OID ,
                          TRANSACTION_REFERENCE ,
                          TRANSACTION_DATE ,
                          PAYMENT_AUTH_DATE ,
                          PAYMENT_AUTH_TIME ,
                          CLM_TXN_ASLOB ,
                          STATSHEADERSEQ ,
                          STATSSECTIONSEQ ,
                          CLM_TXN_HDR ,
                          CLM_TXN_AMT ,
                          CLAIMTRANSACTIONFXRATE ,
                          TRANSACTIONICPFLAG ,
                          TRANSACTIONICP ,
                          CLM_INC_TOT_USD ,
                          CLM_IND_PD_RI_ORIG ,
                          CLM_IND_RES_FGU_ORIG ,
                          CLM_IND_RES_RI_USD ,
                          CLM_PD_RI_ORIG ,
                          CLM_PD_RI_USD ,
                          CLM_PD_USD ,
                          CLM_RES_FGU_ORIG ,
                          CLM_RES_FGU_USD ,
                          CLM_IND_PD_ORIG ,
                          CLM_IND_PD_RI_USD ,
                          CLM_IND_RES_FGU_USD ,
                          CLM_IND_RES_ORIG ,
                          CLM_IND_RES_RI_ORIG ,
                          CLM_RES_RI_ORIG ,
                          CLM_RES_RI_USD ,
                          CLM_IND_RES_USD ,
                          CLM_PD_GR_USD ,
                          CLM_PD_GR_ORIG ,
                          CLM_PD_ORIG ,
                          CLM_SAL_RES_USD ,
                          CLM_SUB_PD_ORIG ,
                          CLM_SUB_PD_RI_ORIG ,
                          CLM_EXP_PD_RI_USD ,
                          CLM_EXP_PD_RI_ORIG ,
                          CLM_EXP_PD_ORIG ,
                          CLM_EXP_PD_USD ,
                          CLM_INC_TOT_ORIG ,
                          CLM_INC_TOT_RI_ORIG ,
                          CLM_INC_TOT_RI_USD ,
                          CLM_IND_PD_USD ,
                          CLM_SUB_PD_RI_USD ,
                          CLM_SAL_PD_ORIG ,
                          CLM_LEG_RES_FGU_ORIG ,
                          CLM_LEG_RES_FGU_USD ,
                          CLM_LEG_RES_ORIG ,
                          CLM_ALAE_PD_RI_USD ,
                          CLM_ALAE_PD_USD ,
                          CLM_ALAE_RES_FGU_ORIG ,
                          CLM_EXP_RES_FGU_ORIG ,
                          CLM_EXP_RES_FGU_USD ,
                          CLM_EXP_RES_ORIG ,
                          CLM_SUB_RES_RI_ORIG ,
                          CLM_LEG_RES_RI_ORIG ,
                          CLM_LEG_RES_RI_USD ,
                          CLM_EXP_RES_RI_ORIG ,
                          CLM_EXP_RES_RI_USD ,
                          CLM_EXP_RES_USD ,
                          CLM_LEG_PD_ORIG ,
                          CLM_LEG_PD_RI_ORIG ,
                          CLM_LEG_RES_USD ,
                          CLM_LEG_PD_RI_USD ,
                          CLM_LIT_PD_ORIG ,
                          CLM_LEG_PD_USD ,
                          CLM_LIT_PD_RI_ORIG ,
                          CLM_LIT_PD_RI_USD ,
                          CLM_LIT_PD_USD ,
                          CLM_LIT_RES_FGU_ORIG ,
                          CLM_LIT_RES_FGU_USD ,
                          CLM_LIT_RES_ORIG ,
                          CLM_LIT_RES_RI_ORIG ,
                          CLM_SAL_PD_RI_ORIG ,
                          CLM_SAL_PD_USD ,
                          CLM_SAL_RES_FGU_ORIG ,
                          CLM_SAL_RES_FGU_USD ,
                          CLM_SAL_RES_RI_ORIG ,
                          CLM_SAL_RES_RI_USD ,
                          MVMT_AMT_USD ,
                          CLM_LIT_RES_RI_USD ,
                          CLM_LIT_RES_USD ,
                          CLM_SUB_PD_USD ,
                          CLM_SUB_RES_FGU_USD ,
                          CLM_DEF_RES_USD ,
                          CLM_ALAE_RES_FGU_USD ,
                          CLM_ALAE_RES_ORIG ,
                          CLM_ALAE_RES_RI_ORIG ,
                          CLM_SUB_RES_ORIG ,
                          CLM_INC_TOT_GRS_ORIG ,
                          CLM_INC_TOT_GRS_USD ,
                          CLM_ALAE_RES_RI_USD ,
                          CLM_SUB_RES_RI_USD ,
                          CLM_ALAE_RES_USD ,
                          CLM_SUB_RES_USD ,
                          CLM_DEF_PD_ORIG ,
                          MVMT_AMT ,
                          CLM_DEF_PD_RI_ORIG ,
                          CLM_DEF_PD_RI_USD ,
                          CLM_DEF_PD_USD ,
                          CLM_DEF_RES_FGU_ORIG ,
                          CLM_DEF_RES_FGU_USD ,
                          CLM_DEF_RES_ORIG ,
                          CLM_SUB_RES_FGU_ORIG ,
                          CLM_DEF_RES_RI_ORIG ,
                          CLM_DEF_RES_RI_USD ,
                          TRN_AMT ,
                          CLM_RES_USD ,
                          TRAN_AMT_USD ,
                          CLM_SAL_PD_RI_USD ,
                          CLM_SAL_RES_ORIG ,
                          CLM_ALAE_PD_ORIG ,
                          CLM_ALAE_PD_RI_ORIG ,
                          DEF_DED_PD ,
                          IND_DED_PD ,
                          DEF_DED_RES ,
                          IND_DED_RES ,
                          DEF_DED_RECOVERED ,
                          IND_DED_RECOVERED ,
                          LAE_RECOVERED ,
                          IND_OTHER_RECOVERED ,
                          TRANSACTION_INS_CD ,
                          FINPRODGROUP ,
                          RESERVEGROUP ,
                          COVERAGE ,
                          INVOICE_NUMBER ,
                          MEDICAL_1099 ,
                          ATTORNEY_1099 ,
                          CLAIMANT_OTHER_INCOME_1099 ,
                          PAYMENTMETHOD ,
                          CLM_DEF_RES_USD_CALC ,
                          CLM_IND_RES_USD_CALC ,
                          CLM_LEG_RES_USD_CALC ,
                          CLM_LIT_RES_USD_CALC ,
                          CLM_PD_RI_SETT ,
                          CLM_PD_SETT ,
                          CLM_RES_ORIG ,
                          CLM_RES_USD_CALC ,
                          CLM_SAL_RES_USD_CALC ,
                          CLM_SUB_RES_USD_CALC ,
                          MVMT_AMT_SETT ,
                          CLM_ALAE_RES_USD_CALC ,
                          CLM_EXP_RES_USD_CALC ,
                          PART_OID ,
                          SettCurrCode ,
                          BANK_ACCT_DESC ,
                          dSettROE ,
                          dSignedLinePC ,
                          lClaimMovementKey ,
                          REINSDESIGNATIONCODE1 ,
                          REINSDESIGNATIONCODE2 ,
                          DEF_DED_PD_ORIG ,
                          IND_DED_PD_ORIG ,
                          DEF_DED_RES_ORIG ,
                          IND_DED_RES_ORIG ,
                          DEF_DED_RECOVERED_ORIG ,
                          IND_DED_RECOVERED_ORIG ,
                          LAE_RECOVERED_ORIG ,
                          IND_OTHER_RECOVERED_ORIG ,
                          solvency_II_regulatory_key ,
                          DRG_TRANSACTIONTYPE ,
                          PAYMENTDELIVERYTYPE ,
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
                          RPTCURR1 ,
                          RPTCURR1_CD ,
                          RPTCURR2 ,
                          RPTCURR2_CD ,
                          accounting_period_date ,
                          source_key ,
                          is_procede ,
                          SETTL_RPTCURR1 ,
                          SETTL_RPTCURR2 ,
                          audit_number ,
                          GD8 ,
                          PAYMENT_COMMENT ,
                          Routing_Number ,
                          Account_Number ,
                          Standard_Entry_Class_Code ,
                          ActuarialLOB ,
                          Medical_Transaction ,
                          GL_monthly_rate ,
                          clm_res_usd_GL_monthly ,
                          clm_res_ri_usd_GL_monthly
                        )
                        SELECT  DIRECT_MSTR_PLCY_OID ,
                                CEDED_MSTR_PLCY_OID ,
                                CLAIM_MVMT_TYPE_2_OID ,
                                CLM_SECT_OID ,
                                CLM_PAID_FROM_DAY__OID ,
                                CLM_PAID_TO_DAY__OID ,
                                ENTRY_DATE_DAY__OID ,
                                FGU_AMOUNT_OID ,
                                GGN_OUTSTANDING_TYPE_OID ,
                                ORIG_ORIG_CURR_OID ,
                                OUTSTANDING_PAYMENT_OID ,
                                RI_ATTACHMENT_SEQUENCE_OI ,
                                PAYMENT_DAY__OID ,
                                PAYEE_OID ,
                                OS_STATUS_OID ,
                                POSTING_DAY__OID ,
                                REPORTING_DAY__OID ,
                                TRANSACTION_DATE_DAY__OID ,
                                AUTH_STATUS_OID ,
                                CLM_USR_OID ,
                                AMOUNT_RETAINED_FLAG_OID ,
                                CLAIM_PAYMENT_AUTH_OID ,
                                TRANSACTION_REFERENCE ,
                                TRANSACTION_DATE ,
                                PAYMENT_AUTH_DATE ,
                                PAYMENT_AUTH_TIME ,
                                CLM_TXN_ASLOB ,
                                STATSHEADERSEQ ,
                                STATSSECTIONSEQ ,
                                CLM_TXN_HDR ,
                                CLM_TXN_AMT ,
                                CLAIMTRANSACTIONFXRATE ,
                                TRANSACTIONICPFLAG ,
                                TRANSACTIONICP ,
                                CLM_INC_TOT_USD ,
                                CLM_IND_PD_RI_ORIG ,
                                CLM_IND_RES_FGU_ORIG ,
                                CLM_IND_RES_RI_USD ,
                                CLM_PD_RI_ORIG ,
                                CLM_PD_RI_USD ,
                                CLM_PD_USD ,
                                CLM_RES_FGU_ORIG ,
                                CLM_RES_FGU_USD ,
                                CLM_IND_PD_ORIG ,
                                CLM_IND_PD_RI_USD ,
                                CLM_IND_RES_FGU_USD ,
                                CLM_IND_RES_ORIG ,
                                CLM_IND_RES_RI_ORIG ,
                                CLM_RES_RI_ORIG ,
                                CLM_RES_RI_USD ,
                                CLM_IND_RES_USD ,
                                CLM_PD_GR_USD ,
                                CLM_PD_GR_ORIG ,
                                CLM_PD_ORIG ,
                                CLM_SAL_RES_USD ,
                                CLM_SUB_PD_ORIG ,
                                CLM_SUB_PD_RI_ORIG ,
                                CLM_EXP_PD_RI_USD ,
                                CLM_EXP_PD_RI_ORIG ,
                                CLM_EXP_PD_ORIG ,
                                CLM_EXP_PD_USD ,
                                CLM_INC_TOT_ORIG ,
                                CLM_INC_TOT_RI_ORIG ,
                                CLM_INC_TOT_RI_USD ,
                                CLM_IND_PD_USD ,
                                CLM_SUB_PD_RI_USD ,
                                CLM_SAL_PD_ORIG ,
                                CLM_LEG_RES_FGU_ORIG ,
                                CLM_LEG_RES_FGU_USD ,
                                CLM_LEG_RES_ORIG ,
                                CLM_ALAE_PD_RI_USD ,
                                CLM_ALAE_PD_USD ,
                                CLM_ALAE_RES_FGU_ORIG ,
                                CLM_EXP_RES_FGU_ORIG ,
                                CLM_EXP_RES_FGU_USD ,
                                CLM_EXP_RES_ORIG ,
                                CLM_SUB_RES_RI_ORIG ,
                                CLM_LEG_RES_RI_ORIG ,
                                CLM_LEG_RES_RI_USD ,
                                CLM_EXP_RES_RI_ORIG ,
                                CLM_EXP_RES_RI_USD ,
                                CLM_EXP_RES_USD ,
                                CLM_LEG_PD_ORIG ,
                                CLM_LEG_PD_RI_ORIG ,
                                CLM_LEG_RES_USD ,
                                CLM_LEG_PD_RI_USD ,
                                CLM_LIT_PD_ORIG ,
                                CLM_LEG_PD_USD ,
                                CLM_LIT_PD_RI_ORIG ,
                                CLM_LIT_PD_RI_USD ,
                                CLM_LIT_PD_USD ,
                                CLM_LIT_RES_FGU_ORIG ,
                                CLM_LIT_RES_FGU_USD ,
                                CLM_LIT_RES_ORIG ,
                                CLM_LIT_RES_RI_ORIG ,
                                CLM_SAL_PD_RI_ORIG ,
                                CLM_SAL_PD_USD ,
                                CLM_SAL_RES_FGU_ORIG ,
                                CLM_SAL_RES_FGU_USD ,
                                CLM_SAL_RES_RI_ORIG ,
                                CLM_SAL_RES_RI_USD ,
                                MVMT_AMT_USD ,
                                CLM_LIT_RES_RI_USD ,
                                CLM_LIT_RES_USD ,
                                CLM_SUB_PD_USD ,
                                CLM_SUB_RES_FGU_USD ,
                                CLM_DEF_RES_USD ,
                                CLM_ALAE_RES_FGU_USD ,
                                CLM_ALAE_RES_ORIG ,
                                CLM_ALAE_RES_RI_ORIG ,
                                CLM_SUB_RES_ORIG ,
                                CLM_INC_TOT_GRS_ORIG ,
                                CLM_INC_TOT_GRS_USD ,
                                CLM_ALAE_RES_RI_USD ,
                                CLM_SUB_RES_RI_USD ,
                                CLM_ALAE_RES_USD ,
                                CLM_SUB_RES_USD ,
                                CLM_DEF_PD_ORIG ,
                                MVMT_AMT ,
                                CLM_DEF_PD_RI_ORIG ,
                                CLM_DEF_PD_RI_USD ,
                                CLM_DEF_PD_USD ,
                                CLM_DEF_RES_FGU_ORIG ,
                                CLM_DEF_RES_FGU_USD ,
                                CLM_DEF_RES_ORIG ,
                                CLM_SUB_RES_FGU_ORIG ,
                                CLM_DEF_RES_RI_ORIG ,
                                CLM_DEF_RES_RI_USD ,
                                TRN_AMT ,
                                CLM_RES_USD ,
                                TRAN_AMT_USD ,
                                CLM_SAL_PD_RI_USD ,
                                CLM_SAL_RES_ORIG ,
                                CLM_ALAE_PD_ORIG ,
                                CLM_ALAE_PD_RI_ORIG ,
                                DEF_DED_PD ,
                                IND_DED_PD ,
                                DEF_DED_RES ,
                                IND_DED_RES ,
                                DEF_DED_RECOVERED ,
                                IND_DED_RECOVERED ,
                                LAE_RECOVERED ,
                                IND_OTHER_RECOVERED ,
                                TRANSACTION_INS_CD ,
                                FINPRODGROUP ,
                                RESERVEGROUP ,
                                COVERAGE ,
                                INVOICE_NUMBER ,
                                MEDICAL_1099 ,
                                ATTORNEY_1099 ,
                                CLAIMANT_OTHER_INCOME_1099 ,
                                PAYMENTMETHOD ,
                                CLM_DEF_RES_USD_CALC ,
                                CLM_IND_RES_USD_CALC ,
                                CLM_LEG_RES_USD_CALC ,
                                CLM_LIT_RES_USD_CALC ,
                                CLM_PD_RI_SETT ,
                                CLM_PD_SETT ,
                                CLM_RES_ORIG ,
                                CLM_RES_USD_CALC ,
                                CLM_SAL_RES_USD_CALC ,
                                CLM_SUB_RES_USD_CALC ,
                                MVMT_AMT_SETT ,
                                CLM_ALAE_RES_USD_CALC ,
                                CLM_EXP_RES_USD_CALC ,
                                PART_OID ,
                                SettCurrCode ,
                                BANK_ACCT_DESC ,
                                dSettROE ,
                                dSignedLinePC ,
                                lClaimMovementKey ,
                                REINSDESIGNATIONCODE1 ,
                                REINSDESIGNATIONCODE2 ,
                                DEF_DED_PD_ORIG ,
                                IND_DED_PD_ORIG ,
                                DEF_DED_RES_ORIG ,
                                IND_DED_RES_ORIG ,
                                DEF_DED_RECOVERED_ORIG ,
                                IND_DED_RECOVERED_ORIG ,
                                LAE_RECOVERED_ORIG ,
                                IND_OTHER_RECOVERED_ORIG ,
                                solvency_II_regulatory_key ,
                                DRG_TRANSACTIONTYPE ,
                                PAYMENTDELIVERYTYPE ,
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
                                RPTCURR1 ,
                                RPTCURR1_CD ,
                                RPTCURR2 ,
                                RPTCURR2_CD ,
                                accounting_period_date ,
                                source_key ,
                                is_procede ,
                                SETTL_RPTCURR1 ,
                                SETTL_RPTCURR2 ,
                                audit_number ,
                                GD8 ,
                                PAYMENT_COMMENT ,
                                Routing_Number ,
                                Account_Number ,
                                Standard_Entry_Class_Code ,
                                ActuarialLOB ,
                                Medical_Transaction ,
                                GL_monthly_rate ,
                                clm_res_usd_GL_monthly ,
                                clm_res_ri_usd_GL_monthly
                        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_reconciliation
                        WHERE   accounting_period_date = @vdt_partition_date

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )   

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading edw_preprod.whsusr.rs_direct_claim between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

