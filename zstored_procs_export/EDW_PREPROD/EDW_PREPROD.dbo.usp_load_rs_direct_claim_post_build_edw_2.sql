-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_post_build_edw_2


CREATE PROCEDURE [dbo].[usp_load_rs_direct_claim_post_build_edw_2]
    (
      @p_source_key TINYINT
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_update_rs_direct_claim_EDW_2
	**		Desc:	updates to RS_DIRECT_CLAIM - includes from EDW_PREPROD.dbo.usp_update_rs_direct_claim_darwin 
	**				and SRC_DRW_DB.SSIS.usp_DRW_Post_Build_RS_DIRECT_CLAIM
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2/21/2020	CDA				Initial version
	**		3/1/2020	SN				Ceded Paid Signage and AT specific handling (PREMIUM data, only the Ceded data thats not processed by Procede)
	**		02/04/2021  JJ				Add REINSDESIGNATIONCODE1/2 for Genius and, CLAIMSTPAID/CLAIMSTPADESC for genius and openbox
	**		07-22-2022  MAS				PAYMENTMETHOD for Genius/Websure
	**      12-29-2022  PR              PAYMENTMETHOD for PREMIUM
	**      12-29-2022  PR              PAYMENTMETHOD for eBao CDP-317
	**      02-23-2024  SP              SD-174086 Retain DEF_DED_RECOVERED and IND_DED_RECOVERED values for Websure.
	**      02-23-2024  CD              SF-124 removing subrogation amounts from indemnity measures update
	**      07-01-2025  RMG             SD-350945 Correcting RES calc to avoid overflow.
	**      07-02-2025  SP              CDPNA-97 Populating CLM_TXN_HDR for "ebao NA" source system
	**      07-02-2025  SP              CSD-180 updates for eBao NA
	******************************************************************************/

    SET NOCOUNT ON;
    -- SET ANSI_WARNINGS OFF 

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY
		
		BEGIN TRANSACTION

        DECLARE @accounting_period_date DATETIME;
        SELECT @accounting_period_date = current_partition_date
        FROM EDW_PREPROD.dbo.partition_manager
        WHERE table_name = 'ALL';

		IF (@p_source_key = 1)
			BEGIN

				UPDATE C  --applicable to all records
				SET lClaimMovementKey = CM.lClaimMovementKey
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
				AND C.lClaimMovementKey IS NULL

				UPDATE C  --applicable to all records
				SET 
					DEF_DED_PD = 0.00,
					IND_DED_PD = 0.00,
					DEF_DED_RES = 0.00,
					IND_DED_RES = 0.00,
					IND_DED_RECOVERED = 0.00,
					DEF_DED_RECOVERED = 0.00,
					IND_OTHER_RECOVERED = 0.00,
					CLAIMTRANSACTIONFXRATE = CM.ClaimTransactionFXRate,
					MEDICAL_1099 = '',
					ATTORNEY_1099 = '',
					CLAIMANT_OTHER_INCOME_1099 = '',
					CLM_PD_RI_SETT = 0.00
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date

				UPDATE C  -- payments
				SET 
					TRAN_AMT_USD = CAST(CM.TRANS_AMT_USD AS DECIMAL(38,2)),
					CLM_PD_USD = CAST(CM.TRANS_AMT_USD AS DECIMAL(38,2)),
					CLM_RES_USD = CAST(CM.MVMT_AMT_USD AS DECIMAL(38,4)),
					CLM_TXN_HDR = 'LCP' + CONVERT(VARCHAR,CM.lClaimMovementKey),
					CLM_TXN_AMT = 'LCP' + CONVERT(VARCHAR,CM.lClaimMovementKey),
					PAYMENT_AUTH_DATE = CAST(CM.TRANS_DT AS DATETIME ),
					STATSHEADERSEQ = 'LCC' + CONVERT(VARCHAR, CM.lClaimMovementKey),
					STATSSECTIONSEQ = 'LCP' + CONVERT(VARCHAR, CM.lClaimMovementKey)
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date AND CAST(CM.TRANS_AMT AS MONEY) <> 0

				UPDATE C  -- reserve
				SET 
					CLM_PD_USD = CAST(CM.TRANS_AMT_USD AS DECIMAL(38,2)),
					CLM_RES_USD = CAST(CM.MVMT_AMT_USD AS DECIMAL(38,4)),
					CLM_TXN_HDR = 'LCR' + CONVERT(VARCHAR,CM.lClaimMovementKey),
					CLM_TXN_AMT = 'LCR' + CONVERT(VARCHAR,CM.lClaimMovementKey),
					PAYMENT_AUTH_DATE = CAST('01/01/1900' AS DATETIME),
					STATSHEADERSEQ = NULL,
					STATSSECTIONSEQ = NULL
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND CAST(CM.TRANS_AMT AS MONEY) = 0 
					AND CAST(CM.MVMT_AMT AS MONEY) <> 0

				UPDATE C
				SET 
					LAE_RECOVERED = CAST(CM.TRANS_AMT/CM.ClaimTransactionFXRate AS DECIMAL(38,2)),
					LAE_RECOVERED_ORIG = CAST(CM.TRANS_AMT AS DECIMAL(38,4))
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
					JOIN SRC_LLOYDS_DB.dbo.ClaimMovement SCM ON SCM.lClaimMovementKey = CM.lClaimMovementKey
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND SCM.lPaymentTypeKey IN ('15', '16', '17') -- RECOVERY, SALVAGE RECOVERY, SUBROGATION RECOVERY	                

				UPDATE C
				SET 
					LAE_RECOVERED = CAST(CM.TRANS_AMT/CM.ClaimTransactionFXRate AS DECIMAL(38,2))
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND CLAIM_MVMT_TYPE_2_OID IN ('614234') -- Subrogation

				UPDATE C
				SET 
					CLM_IND_RES_ORIG = CAST(CM.MVMT_AMT AS DECIMAL(38,4)),
					CLM_IND_RES_USD = CAST(CM.MVMT_AMT_USD AS DECIMAL(38,4)),
					CLM_IND_PD_ORIG = CAST(CM.TRANS_AMT AS DECIMAL(38,4)),
					CLM_IND_PD_USD = CAST(CM.TRANS_AMT_USD AS DECIMAL(38,2)),
          CLM_IND_RES_USD_CALC = ((CAST(CM.MVMT_AMT AS DECIMAL(38,2))) * CM.ClaimTransactionFXRate)  -- new SD-350945
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND CLAIM_MVMT_TYPE_2_OID = '614226' -- Indemnity

				UPDATE C
				SET 
					CLM_RES_ORIG = CAST(CM.MVMT_AMT AS DECIMAL(38,4)),
          CLM_RES_USD_CALC = ((CAST(CM.MVMT_AMT AS DECIMAL(38,2))) * CM.ClaimTransactionFXRate)  -- new SD-350945
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
				AND CLAIM_MVMT_TYPE_2_OID IN ('614226', '614234') -- Indemnity, Subrogation

					/*
				UPDATE C
				SET 
					CLM_IND_PD_ORIG = CAST(CM.TRANS_AMT AS DECIMAL(38,4)),
					CLM_IND_PD_USD = CAST(CM.TRANS_AMT_USD AS DECIMAL(38,2))
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND CLAIM_MVMT_TYPE_2_OID IN ('614234') -- Subrogation
					*/

				UPDATE C
				SET 
					CLM_SUB_RES_ORIG = CAST(CM.MVMT_AMT AS DECIMAL(38,4)),
					CLM_SUB_RES_USD = CAST(CM.MVMT_AMT_USD AS DECIMAL(38,2)),
					CLM_SUB_PD_ORIG = CAST(CM.TRANS_AMT AS DECIMAL(38,4)),
					CLM_SUB_PD_USD = CAST(CM.TRANS_AMT/CM.ClaimTransactionFXRate AS DECIMAL(38,2)),
					CLM_SUB_RES_USD_CALC = CAST(CM.MVMT_AMT*CM.ClaimTransactionFXRate AS DECIMAL(38,2))
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND CLAIM_MVMT_TYPE_2_OID IN ('614234') -- Subrogation 

				UPDATE C
				SET 
					CLM_ALAE_RES_ORIG = CAST(CM.MVMT_AMT AS DECIMAL(38,4)),
					CLM_ALAE_RES_USD = CAST(CM.MVMT_AMT_USD AS DECIMAL(38,4)),
					CLM_ALAE_PD_ORIG = CAST(CM.TRANS_AMT AS DECIMAL(38,4)),
					CLM_ALAE_PD_USD = CAST(CM.TRANS_AMT_USD AS DECIMAL(38,2)),
					CLM_RES_ORIG = CAST(CM.MVMT_AMT AS DECIMAL(38,4)),
					CLM_RES_USD_CALC = CAST(CM.MVMT_AMT*CM.ClaimTransactionFXRate AS DECIMAL(38,2)),
					CLM_ALAE_RES_USD_CALC = CAST(CM.MVMT_AMT*CM.ClaimTransactionFXRate AS DECIMAL(38,2))
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date
					AND CLAIM_MVMT_TYPE_2_OID IN ('614218') -- Allocated Loss Adj. Expenses

				UPDATE 
				  DC
				SET
					CLM_PD_SETT = IIF(DC.CLAIM_MVMT_TYPE_2_OID = '417301093' /* LLF */, 0.00, CM.dPaidThisTimeSettShare),
					MVMT_AMT_SETT = CM.dTotalReserveMovementSettShare,
					dSettROE = CM.dSettROE,
					SettCurrCode = CUR.SCCY,
					dSignedLinePC = 0.00
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM DC
					JOIN EDW_Staging.openbox.TDS_Claims TC ON DC.audit_number COLLATE DATABASE_DEFAULT = TC.audit_number
					JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM ON TC.lClaimMovementKey = CM.lClaimMovementKey
					JOIN SRC_LLOYDS_DB.dbo.Currency CUR ON CM.lSettCcyKey = CUR.LCURRENCYKEY
				WHERE DC.source_key = 1 AND DC.accounting_period_date >= @accounting_period_date

				----
				UPDATE C
				SET 
					CLM_INC_TOT_USD = 0,	CLM_IND_PD_RI_ORIG = 0,		CLM_IND_RES_FGU_ORIG = 0,	CLM_IND_RES_RI_USD = 0,
					CLM_PD_RI_ORIG = 0,		CLM_PD_RI_USD = 0,			CLM_PD_USD = 0,				CLM_RES_FGU_ORIG = 0,
					CLM_RES_FGU_USD = 0,	CLM_IND_PD_ORIG = 0,		CLM_IND_PD_RI_USD = 0,		CLM_IND_RES_FGU_USD = 0,
					CLM_IND_RES_ORIG = 0,	CLM_IND_RES_RI_ORIG = 0,	CLM_RES_RI_ORIG = 0,		CLM_RES_RI_USD  = 0,
					CLM_IND_RES_USD = 0, 	CLM_PD_GR_USD = 0,			CLM_PD_GR_ORIG = 0,			CLM_PD_ORIG = 0,
					CLM_SAL_RES_USD = 0,	CLM_SUB_PD_ORIG = 0,		CLM_SUB_PD_RI_ORIG = 0,		CLM_EXP_PD_RI_USD = 0,
					CLM_EXP_PD_RI_ORIG = 0,	CLM_EXP_PD_ORIG = 0,		CLM_EXP_PD_USD = 0,			CLM_INC_TOT_ORIG = 0,
					CLM_INC_TOT_RI_ORIG = 0, CLM_INC_TOT_RI_USD = 0,	CLM_IND_PD_USD = 0,			CLM_SUB_PD_RI_USD = 0,
					CLM_SAL_PD_ORIG = 0,	CLM_LEG_RES_FGU_ORIG = 0,	CLM_LEG_RES_FGU_USD = 0,	CLM_LEG_RES_ORIG = 0,
					CLM_ALAE_PD_RI_USD = 0,	CLM_ALAE_PD_USD = 0,		CLM_ALAE_RES_FGU_ORIG = 0,	CLM_EXP_RES_FGU_ORIG = 0,
					CLM_EXP_RES_FGU_USD = 0, CLM_EXP_RES_ORIG = 0,		CLM_SUB_RES_RI_ORIG = 0,	CLM_LEG_RES_RI_ORIG = 0,
					CLM_LEG_RES_RI_USD = 0,	CLM_EXP_RES_RI_ORIG = 0,	CLM_EXP_RES_RI_USD = 0,		CLM_EXP_RES_USD = 0,
					CLM_LEG_PD_ORIG = 0,	CLM_LEG_PD_RI_ORIG = 0,		CLM_LEG_RES_USD = 0,		CLM_LEG_PD_RI_USD = 0,
					CLM_LIT_PD_ORIG = 0,	CLM_LEG_PD_USD = 0,			CLM_LIT_PD_RI_ORIG = 0,		CLM_LIT_PD_RI_USD = 0,
					CLM_LIT_PD_USD = 0,		CLM_LIT_RES_FGU_ORIG = 0,	CLM_LIT_RES_FGU_USD = 0,	CLM_LIT_RES_ORIG = 0,
					CLM_LIT_RES_RI_ORIG = 0, CLM_SAL_PD_RI_ORIG = 0,	CLM_SAL_PD_USD = 0,			CLM_SAL_RES_FGU_ORIG = 0,
					CLM_SAL_RES_FGU_USD = 0, CLM_SAL_RES_RI_ORIG = 0,	CLM_SAL_RES_RI_USD = 0,		MVMT_AMT_USD = 0,
					CLM_LIT_RES_RI_USD = 0,	CLM_LIT_RES_USD = 0,		CLM_SUB_PD_USD = 0,			CLM_SUB_RES_FGU_USD = 0,
					CLM_DEF_RES_USD = 0,	CLM_ALAE_RES_FGU_USD = 0,	CLM_ALAE_RES_ORIG = 0,		CLM_ALAE_RES_RI_ORIG = 0,
					CLM_SUB_RES_ORIG = 0,	CLM_INC_TOT_GRS_ORIG = 0,	CLM_INC_TOT_GRS_USD = 0,	CLM_ALAE_RES_RI_USD = 0,
					CLM_SUB_RES_RI_USD = 0,	CLM_ALAE_RES_USD = 0,		CLM_SUB_RES_USD = 0,		CLM_DEF_PD_ORIG = 0,
					MVMT_AMT = 0,			CLM_DEF_PD_RI_ORIG = 0,		CLM_DEF_PD_RI_USD = 0,		CLM_DEF_PD_USD = 0,
					CLM_DEF_RES_FGU_ORIG = 0, CLM_DEF_RES_FGU_USD = 0,	CLM_DEF_RES_ORIG = 0,		CLM_SUB_RES_FGU_ORIG = 0,
					CLM_DEF_RES_RI_ORIG = 0, CLM_DEF_RES_RI_USD = 0,	CLM_RES_USD = 0,			CLM_SAL_PD_RI_USD = 0,
					CLM_SAL_RES_ORIG = 0,	CLM_ALAE_PD_ORIG = 0,		CLM_ALAE_PD_RI_ORIG = 0,	DEF_DED_PD = 0,
					IND_DED_PD = 0,			DEF_DED_RES = 0,			IND_DED_RES = 0,			DEF_DED_RECOVERED = 0,
					IND_DED_RECOVERED = 0,	LAE_RECOVERED = 0,			IND_OTHER_RECOVERED = 0,	CLM_DEF_RES_USD_CALC = 0,
					CLM_IND_RES_USD_CALC = 0, CLM_LEG_RES_USD_CALC = 0,	CLM_LIT_RES_USD_CALC = 0,	CLM_PD_RI_SETT = 0,
					CLM_PD_SETT = 0,		CLM_RES_ORIG = 0,			CLM_RES_USD_CALC = 0,		CLM_SAL_RES_USD_CALC = 0,
					CLM_SUB_RES_USD_CALC = 0, MVMT_AMT_SETT = 0,		CLM_ALAE_RES_USD_CALC = 0,	CLM_EXP_RES_USD_CALC = 0,
					DEF_DED_PD_ORIG = 0,	IND_DED_PD_ORIG = 0,		DEF_DED_RES_ORIG = 0,		IND_DED_RES_ORIG = 0,
					DEF_DED_RECOVERED_ORIG = 0,	IND_DED_RECOVERED_ORIG = 0,	LAE_RECOVERED_ORIG = 0,	IND_OTHER_RECOVERED_ORIG = 0,
					clm_res_usd_GL_monthly = 0,
					clm_res_ri_usd_GL_monthly = 0
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date AND CLAIM_MVMT_TYPE_2_OID = '417301093' --LLF

				----
				UPDATE 
				  C
				SET
				  CLM_INC_TOT_USD = CLM_PD_USD + CLM_RES_USD ,
				  CLM_PD_GR_USD = CLM_PD_USD + CLM_PD_RI_USD,
				  CLM_PD_GR_ORIG = CLM_PD_ORIG + CLM_PD_RI_ORIG,
				  CLM_INC_TOT_ORIG = CLM_PD_USD + CLM_RES_USD,
				  CLM_INC_TOT_RI_ORIG = CLM_PD_RI_USD + CLM_RES_RI_USD,
				  CLM_INC_TOT_RI_USD = CLM_PD_RI_USD + CLM_RES_RI_USD,
				  CLM_INC_TOT_GRS_ORIG = CLM_PD_ORIG + CLM_RES_ORIG + CLM_RES_RI_ORIG + CLM_PD_RI_ORIG,
				  CLM_INC_TOT_GRS_USD = CLM_PD_USD + CLM_RES_USD + CLM_RES_RI_USD + CLM_PD_RI_USD
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CM ON C.audit_number COLLATE DATABASE_DEFAULT = CM.audit_number
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date

				;WITH CTE_Trust AS
				(
					SELECT            
						CM.lClaimMovementKey AS lClaimMovementKey,
						PSI.lTypeOfTrustFundKey AS lTypeOfTrustFundKey,
						ROW_NUMBER() over (PARTITION BY lClaimMovementKey ORDER BY lTypeOfTrustFundKey DESC) AS RowNum  
					FROM SRC_LLOYDS_DB.dbo.ClaimMovement CM
						INNER JOIN  SRC_LLOYDS_DB.dbo.PolicySigning PSI ON CONVERT(VARCHAR(8), PSI.dtSigningDate, 112) + CAST(PSI.nSigningNo AS VARCHAR(6)) = CM.sPaymentReference          
				)

				UPDATE C
					SET BANK_ACCT_DESC = lba.BankAccountDesc
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
					JOIN EDW_Staging.openbox.TDS_Claims CL ON CL.audit_number COLLATE DATABASE_DEFAULT = C.audit_number
					JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM ON CL.lClaimMovementKey = CM.lClaimMovementKey
					LEFT JOIN CTE_Trust Trust ON Trust.lClaimMovementKey = CM.lClaimMovementKey AND Trust.RowNum = 1
					LEFT JOIN SRC_LLOYDS_DB.lkp.LOOKUP_BANK_ACCOUNT LBA ON (Trust.lTypeOfTrustFundKey = LBA.lTypeOfTrustFundKey AND CM.lSettCcyKey = LBA.lSettlementCurrencyKey) 
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date

				UPDATE C
					SET BANK_ACCT_DESC = 'Uncoded'
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM C
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date AND BANK_ACCT_DESC IS NULL


                UPDATE C
						SET REPORTING_DAY__OID = rtime.BE_ID,
						ENTRY_DATE_DAY__OID = etime.BE_ID
				FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM c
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
																	
						JOIN EDW_PREPROD..MAP_TIME rtime ON rtime.K2PERIOD_OF_TIME = (CASE WHEN cm.dtMovementDate > '2014-03-15'
												  THEN CAST(x.new_transaction_date AS date) --x.new_transaction_date
												  ELSE cm.dtMovementDate
											 END)
						JOIN EDW_PREPROD..MAP_TIME etime ON etime.K2PERIOD_OF_TIME = (CASE WHEN cm.dtMovementDate > '2014-03-15'
												   THEN CAST(x.new_transaction_date AS date) --x.new_transaction_date
												   ELSE cm.dtMovementDate
											  END)
				WHERE C.source_key = 1 AND C.accounting_period_date >= @accounting_period_date AND c.lClaimMovementKey IS NOT NULL 

			END

		if isnull(@p_source_key,1) = 1
        BEGIN
            GOTO ENDPROC
        END

		IF (@p_source_key IN (1,2))
		BEGIN

			IF (@p_source_key =2)
				BEGIN
					UPDATE  RC
						SET     REINSDESIGNATIONCODE1 = MPR.REINSDESIGNATION1
								, REINSDESIGNATIONCODE2 = MPR.REINSDESIGNATION2
						FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM RC
								INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON RC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
								INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
								INNER JOIN EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation MPR ON MPD.MSTR_PLCY_CD_2 = MPR.MSTR_PLCY_CD
																   
						WHERE   AT.POLICY_SOURCE = 'GENIUS' 
						AND RC.REINSDESIGNATIONCODE1 IS NULL 
						AND RC.CLM_TXN_HDR NOT LIKE 'PROCEDE%' 
				END

			UPDATE  mce
                SET     CLAIMSTPADESC = LEFT(attp.PGM_PROGRAM_MANAGER, 40) ,
                        CLAIMSTPAID = UPPER(LEFT(attp.PGM_PROGRAM_MANAGER, 25))
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.MSTR_PLCY_CD = attp.MSTR_PLCY_CD
                        INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW mce ON mce.MSTR_PLCY_PARENT = mpd.BE_ID
                WHERE   PGM_PROGRAM_MANAGER IS NOT NULL
                        AND CLAIMSTPADESC IS NULL
                        AND MPD.POLICY_SOURCE IN ( 'Genius', 'Openbox' )		
		END

		IF (@p_source_key IN (5,6,7))
		BEGIN

			UPDATE	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET		TRANSACTION_INS_CD = CASE WHEN source_key = 6 THEN  'AWLB'
											  WHEN source_key = 5 THEN 'AWSP'
											  WHEN source_key = 7 THEN 'AWAS' END
			WHERE	source_key = @p_source_key
					AND accounting_period_date = @accounting_period_date;

			UPDATE	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET		TRN_AMT = -1 *CLM_PD_RI_ORIG,
					TRAN_AMT_USD = -1*CLM_PD_RI_USD
			WHERE	source_key = @p_source_key
					AND accounting_period_date = @accounting_period_date
					AND CEDED_MSTR_PLCY_OID != '9033237'
					AND RI_ATTACHMENT_SEQUENCE_OI = '508692'
					AND OUTSTANDING_PAYMENT_OID = '508678'
					AND CLAIM_MVMT_TYPE_2_OID NOT IN ('614230','614234') --Exclude Salvage & Subrogation
					AND CLM_PD_RI_ORIG != 0.00
					AND ISNULL(is_procede,0)=0

		END

		--Take the Payment Method update out for Genius, Websure
		if @p_source_key NOT IN (3,19)
		BEGIN
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET DEF_DED_PD = 0,
				IND_DED_PD = 0,
				DEF_DED_RES = 0,
				IND_DED_RES = 0,
				IND_DED_RECOVERED = CASE WHEN @p_source_key = 11 THEN IND_DED_RECOVERED ELSE 0 END,
				DEF_DED_RECOVERED = CASE WHEN @p_source_key = 11 THEN DEF_DED_RECOVERED ELSE 0 END,
				LAE_RECOVERED = 0,
				IND_OTHER_RECOVERED = 0,
				DEF_DED_PD_ORIG = 0,
				IND_DED_PD_ORIG = 0,
				DEF_DED_RES_ORIG = 0,
				IND_DED_RES_ORIG = 0,
				IND_DED_RECOVERED_ORIG = CASE WHEN @p_source_key = 11 THEN IND_DED_RECOVERED_ORIG ELSE 0 END,
				DEF_DED_RECOVERED_ORIG = CASE WHEN @p_source_key = 11 THEN DEF_DED_RECOVERED_ORIG ELSE 0 END,
				LAE_RECOVERED_ORIG = 0,
				IND_OTHER_RECOVERED_ORIG = 0,
				INVOICE_NUMBER = '',
				MEDICAL_1099 = '0',
				ATTORNEY_1099 = '0',
				CLAIMANT_OTHER_INCOME_1099 = '0'
			--	PAYMENTMETHOD =  ''
			WHERE source_key = @p_source_key
			AND accounting_period_date >= @accounting_period_date
		END

		if (@p_source_key NOT IN ( 3,2,11,5,6,7,17,19))
		BEGIN
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET PAYMENTMETHOD = ''
			WHERE source_key = @p_source_key
			AND source_key <> 2 AND source_key <> 11
			AND source_key NOT IN(5,6,7,17)
			AND accounting_period_date >= @accounting_period_date
		END			   

		if @p_source_key =2
		BEGIN
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET PAYMENTMETHOD = ISNULL(PAYMENTDELIVERYTYPE,'')
			WHERE source_key = 2
			AND accounting_period_date >= @accounting_period_date
		END			   

		
		if @p_source_key =19
		BEGIN
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM 
			SET CLM_TXN_HDR = case charindex('-', reverse(TRANSACTION_REFERENCE), charindex('-', reverse(TRANSACTION_REFERENCE)) + 1) 
				when 0 then NULL 
				else CASE WHEN TRANSACTION_REFERENCE LIKE 'SET%' THEN 'DCP' ELSE 'DCR' END + 
					reverse(left(reverse(TRANSACTION_REFERENCE), charindex('-', reverse(TRANSACTION_REFERENCE), charindex('-', reverse(TRANSACTION_REFERENCE)) + 1) - 1)) END
			WHERE source_key = 19
			AND CLM_TXN_HDR IS NULL

			UPDATE x
				SET solvency_II_regulatory_key = x.ShouldBe_solvency_II_regulatory_key
				FROM (
					SELECT
							rdc.solvency_II_regulatory_key
						,ShouldBe_solvency_II_regulatory_key = solII.solvency_II_regulatory_key
						FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	pol			ON RDC.DIRECT_MSTR_PLCY_OID = pol.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW			ATT_PLCY	ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII ON solII.source = pol.POLICY_SOURCE 
																				AND ISNULL(solII.insurer_name,'Uncoded') = ISNULL(pol.INSRD_NAME,'Uncoded') 
																				AND ISNULL(solII.branch_name,'Uncoded')  = ISNULL(pol.BRANCH_NAME,'Uncoded') 
																				AND ISNULL(solII.product_group_name,'Uncoded') = ISNULL(pol.PLCY_PROD_GRP_NAME,'Uncoded') 
																				AND solII.product_department_code = pol.PLCY_PROD_DEPT_CD 
																				AND ISNULL(solII.sub_product,'Uncoded')	 = ISNULL(ATT_PLCY.POLICY_SUBPRODUCT,'Uncoded') 
																				AND ISNULL(solII.lob_code,'Uncoded')     = ISNULL(pol.PLCY_LOB_CD,'Uncoded') 
																				AND ISNULL(solII.actuarial_lob,'Uncoded')= ISNULL(CASE  WHEN ATT_PLCY.POLICY_SOURCE = 'DRAGON' 
																																		THEN ISNULl(RDC.FINPRODGROUP,'Uncoded') 
																																		ELSE CASE WHEN ISNULL(RDC.ActuarialLOB,'Uncoded') = 'Uncoded' 
																																					THEN ISNULL(ATT_PLCY.ACTUARIAL_LOB,'Uncoded') 
																																					ELSE RDC.ActuarialLOB END 
																																		END,'Uncoded') 
																				AND ISNULL(solII.US_business_type,'Uncoded')       = ISNULL(ATT_PLCY.US_BUSINESS_TYPE,'Uncoded') 
																				AND ISNULL(solII.transaction_ASLOB_code,'Uncoded') = ISNULL(RDC.CLM_TXN_ASLOB,'Uncoded') 
																				AND ISNULL(solII.assumed_or_direct,'Uncoded')      = ISNULL(pol.ASSMD_DIRECT_NAME,'Uncoded')
																				/*AND COALESCE(solII.InceptionFrom, pol.INCEPT__1, '1 Jan 1900') <= COALESCE(pol.INCEPT__1, '1 Jan 1900')
																				AND COALESCE(solII.InceptionTo, pol.INCEPT__1, '1 Jan 1900') >= COALESCE(pol.INCEPT__1, '1 Jan 1900')*/
																				AND COALESCE(pol.INCEPT__1, '1900-01-01') 
																					BETWEEN COALESCE(solII.InceptionFrom, '1900-01-01') AND COALESCE(solII.InceptionTo, '9999-12-31') 
					WHERE rdc.source_key = 19
					and rdc.solvency_II_regulatory_key is null
					AND rdc.accounting_period_date >= @accounting_period_date
					) x
				WHERE x.ShouldBe_solvency_II_regulatory_key != COALESCE(x.solvency_II_regulatory_key, -1)

				UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
				SET DEF_DED_PD = 0,
					IND_DED_PD = 0,
					DEF_DED_RES = 0,
					IND_DED_RES = 0,
					IND_DED_RECOVERED = 0,
					DEF_DED_RECOVERED = 0,
					LAE_RECOVERED = 0,
					IND_OTHER_RECOVERED = 0,
					DEF_DED_PD_ORIG = 0,
					IND_DED_PD_ORIG = 0,
					DEF_DED_RES_ORIG = 0,
					IND_DED_RES_ORIG = 0,
					IND_DED_RECOVERED_ORIG = 0,
					DEF_DED_RECOVERED_ORIG = 0,
					LAE_RECOVERED_ORIG = 0,
					IND_OTHER_RECOVERED_ORIG = 0
				WHERE source_key = 19
					AND accounting_period_date >= @accounting_period_date

				update EDW_PREPROD.whsusr.RS_DIRECT_CLAIM set DRG_TRANSACTIONTYPE = '' where source_key = 19 and DRG_TRANSACTIONTYPE is null AND accounting_period_date >= @accounting_period_date

				update EDW_PREPROD.dbo.MAP_CLM_EDW set CLAIMANT_NAME = '' where claim_source = 'ebao na' and CLAIMANT_NAME is null

		END		

		if @p_source_key NOT IN ( 3, 19)
		BEGIN
			GOTO ENDPROC
		END

		/*
			iVos and eBao NA updates
		*/
        UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
        SET CLM_INC_TOT_USD = CLM_PD_USD + CLM_RES_USD,
            CLM_PD_GR_USD = CLM_PD_USD + CLM_PD_RI_USD,
            CLM_PD_GR_ORIG = CLM_PD_ORIG + CLM_PD_RI_ORIG,
            CLM_INC_TOT_ORIG = CLM_PD_ORIG + CLM_RES_ORIG,
            CLM_INC_TOT_RI_ORIG = CLM_PD_RI_ORIG + CLM_RES_RI_ORIG,
            CLM_INC_TOT_RI_USD = CLM_PD_RI_USD + CLM_RES_RI_USD,
            CLM_INC_TOT_GRS_ORIG = CLM_PD_ORIG + CLM_RES_ORIG + CLM_RES_RI_ORIG + CLM_PD_RI_ORIG,
            CLM_INC_TOT_GRS_USD = CLM_PD_USD + CLM_RES_USD + CLM_RES_RI_USD + CLM_PD_RI_USD
        WHERE source_key IN (3,19)
			AND accounting_period_date >= @accounting_period_date

        UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
        SET DIRECT_MSTR_PLCY_OID = cts.MapTo
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm
            INNER JOIN SRC_DRW_DB.dbo.MAP_CLM_TXN_STATE cts
                ON cts.direct_mstr_plcy_oid = clm.DIRECT_MSTR_PLCY_OID COLLATE DATABASE_DEFAULT
        Where accounting_period_date >= @accounting_period_date

        TRUNCATE TABLE SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS;

        INSERT INTO SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS
        SELECT DISTINCT
            DIRECT_MSTR_PLCY_OID AS cov_cd,
            null as cov_nm,
            REPLACE(DIRECT_MSTR_PLCY_OID, 'D', 'DSD') AS sd_cd
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
        WHERE source_key IN (3,19)
		and accounting_period_date >= @accounting_period_date
		and not (DIRECT_MSTR_PLCY_OID like 'DS%' or DIRECT_MSTR_PLCY_OID like 'DC%')

		DROP TABLE IF EXISTS #TmpPremList;

        SELECT DIRECT_MSTR_PLCY_OID,
            LEFT(DIRECT_MSTR_PLCY_OID, CASE
                                           WHEN ISNUMERIC(SUBSTRING(DIRECT_MSTR_PLCY_OID, 10, 1)) = 1 THEN
                                               10
                                           ELSE
                                               9
                                       END) AS JoinCode,
            SUM(PREMIUMUSD) AS PREMIUMUSD
        INTO #TmpPremList
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
		where source_key IN (3,19)
        GROUP BY DIRECT_MSTR_PLCY_OID

        TRUNCATE TABLE SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS_PREMS;

        INSERT INTO SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS_PREMS
        SELECT DISTINCT
            DIRECT_MSTR_PLCY_OID,
            PREMIUMUSD
        FROM SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS mc
            INNER JOIN #TmpPremList rs
                ON mc.sd_cd = rs.JoinCode;

		DROP TABLE IF EXISTS #temp;

        SELECT t.DIRECT_MSTR_PLCY_OID AS max_pol_oid,
            t.PREMIUMUSD,
            ROW_NUMBER() OVER (PARTITION BY LEFT(t.DIRECT_MSTR_PLCY_OID, CASE
                                                                             WHEN ISNUMERIC(SUBSTRING(
                                                                                                         t.DIRECT_MSTR_PLCY_OID,
                                                                                                         10,
                                                                                                         1
                                                                                                     )
                                                                                           ) = 1 THEN
                                                                                 10
                                                                             ELSE
                                                                                 9
                                                                         END)
                               ORDER BY t.PREMIUMUSD DESC
                              ) AS rank,
            LEFT(t.DIRECT_MSTR_PLCY_OID, CASE
                                             WHEN ISNUMERIC(SUBSTRING(t.DIRECT_MSTR_PLCY_OID,
                                                                         10,
                                                                         1
                                                                     )
                                                           ) = 1 THEN
                                                 10
                                             ELSE
                                                 9
                                         END) AS join_field
        INTO #temp
        FROM SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS_PREMS t

        UPDATE rs
        SET DIRECT_MSTR_PLCY_OID = s.max_pol_oid,
            TRANSACTIONICP = rsu.TRANSACTIONICP
        FROM #temp s
            INNER JOIN SRC_DRW_DB.dbo.MAP_MISSING_POL_CLAIMS mmpc
                ON mmpc.sd_cd = s.join_field
            INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
                ON rs.DIRECT_MSTR_PLCY_OID = mmpc.cov_cd
            INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rsu
                ON rsu.DIRECT_MSTR_PLCY_OID = s.max_pol_oid
        WHERE s.rank = 1

	ENDPROC:

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading RS_DIRECT_CLAIM_IN between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;
