-- Database: EDW_Staging
-- Schema: eBao
-- Procedure: usp_load_Tds_Account

CREATE PROCEDURE [ebao].[usp_load_Tds_Account] 
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		10/2024	        PR           CDP-772.Initial Version
**      08/2025         PR           CSD-365 GENIUS_APAC Launch --CSD-494
**************************************************************************************************/
    SET NOCOUNT ON;

    DECLARE
		@vs_process_name			VARCHAR(100) ,
        @vn_last_processed_event_id	BIGINT ,
        @vn_max_event_id			BIGINT ,
        @vdt_process_start_datetime	DATETIME ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed			BIGINT ,
        @vdt_data_datetime			DATETIME ,
        @vs_user_message			VARCHAR(8000) ,
        @vn_error					INT ,
        @vn_error_severity			INT ,
        @vn_error_state				INT ,
        @vs_object_name				VARCHAR(50),
		@post_acq_date				DATE

    SET @vn_error					= 0;
    SET @vs_process_name			= OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed			= 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
	SET @post_acq_date				= '2015-04-01'

    BEGIN TRY
	/* ************Clean up staging table*********** */
	TRUNCATE TABLE EDW_Staging.ebao.TDS_Account ;

    BEGIN TRANSACTION;
		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'EBAO';

		/* ************Get or Set start end dates of the current period*********** */
		 DECLARE @DaysToStage INT,@stagingdate DATETIME
	     SELECT @DaysToStage=ISNULL(control_value_int,30) FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_eBao_days_to_stage'
	     SELECT @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)
		

		/* ************stage Receipts & Payments*********** */
		--Bank Transactions
		--Each Transactions may match to multiple C,D notes
		--Payment made via OIF/SIF Bank account - as is 		
		INSERT	INTO EDW_Staging.ebao.TDS_Account
				(
				[region_source],
				PolicySectionDetailCode	,
				RIPolicySectionDetailCode ,
				Time_TransactionDate	,
				Time_AccountingDate	,
				Time_ReportingDate	,
				Time_EntryDate	,
				Time_AccountedFromDate	,
				Time_AccountedToDate	,
				Time_AccountingPeriod	,
				Time_GeniusTransactionDate	,
				Participant_MinorParticipantCode	,
				JournalTypeCode	,
				TransactionTypeCode	,
				OrigCurrencyCode	,
				GrossRICode	,
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
				TotAllocAmtOrig	,
				TotAllocAmtUSD	,
				ClosedAmountOrig	,
				ClosedAmountUSD	,
				SettlementDueDate	,
				Trans_Origin	,
				PayeeCode	,
				TransDesc	,
				AllocationStatus	,
				TransactionBranchCode	,
				TransactionBrokerCode	,
				TransactionInsurerCode	,
				TransactionAssuredCode	,
				TransactionLineOfBusinessCode ,
				NarrativeGroupCode	,
				TransactionRef1	,
				TransactionRef2	,
				CashTransactionType	,
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)
		SELECT
		        FORMAT(CLAIM.region_Source,'00')                                AS region_source, 
			    CASE WHEN POLICY.policy_system =   'GENIUS' THEN LTRIM(RTRIM(genp.MAMANU)) + LTRIM(RTRIM(genp.MAMASE))
				     ELSE ISNULL(POLICY.aw_policy_id,'-9999')	
					 END														AS PolicySectionDetailCode,
				'-9999'							                                AS RIPolicySectionDetailCode ,
				CONVERT(DATE,SETTLE_PAYEE.bank_allocated_date)                  AS Time_TransactionDate , /***Allocation date***/
				(LEFT(d.kalido_join_date,7) + 'D01')                            AS Time_AccountingDate ,
				d.kalido_join_date			                                    AS Time_ReportingDate ,
				d.kalido_join_date				                                AS Time_EntryDate ,
				'1900M01D01'					                                AS Time_AccountedFromDate ,
				'1900M01D01'					                                AS Time_AccountedToDate ,
				ap2.kalido_join_date			                                AS Time_AccountingPeriod , ---Accounting_Period_date
				CONVERT(DATETIME2,SETTLE_PAYEE.bank_allocated_date)             AS Time_GeniusTransactionDate ,
				'-9999'							                                AS Participant_MinorParticipantCode ,
				'1'								                                AS JournalTypeCode ,
				'CSH'							                                AS TransactionTypeCode ,
				SETTLE_PAYEE.settle_currency		                            AS OrigCurrencyCode ,
				'1'					                                            AS GrossRICode ,
				ISNULL('EB'+g.sun6_AccountCode,'-9999')                         AS AccountMaster , /***Allocation Bank***/
				NULL							                                AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)				                                AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)				                                AS TotAllocAmtUSD ,
				CAST(SETTLE_PAYEE.settle_amount AS MONEY)	                    AS ClosedAmountOrig ,
			    CAST(CASE WHEN SETTLE_PAYEE.usd_equivalent IS NOT NULL THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*IIF(SETTLE_PAYEE.equivalent_currency ='USD',1,ex_to_usd.ExchangeRate)
				          ELSE SETTLE_PAYEE.settle_amount* IIF(SETTLE_PAYEE.settle_currency ='USD',1,f.ExchangeRate)
						  END
						  AS MONEY)                                             AS ClosedAmountUSD ,/**allocamt usd****/
				CAST(SETTLE_PAYEE.bank_allocated_date	AS DATE)                AS SettlementDueDate ,
				'Q'								                                AS Trans_Origin ,
				'-9999'							                                AS PayeeCode ,
				CASE WHEN SETTLE.claim_type = 'SAL,SUB'     THEN 'Recovery'
				     WHEN SETTLE.claim_type = 'LOS,SAL,SUB' THEN 'Refund'
				     ELSE  'Payment' 	END		                                AS TransDesc ,
				'2'								                                AS AllocationStatus ,
				CASE WHEN POLICY.policy_system = 'GENIUS' THEN RTRIM(LTRIM(bm.SUNBranch))
				     WHEN CLAIM.region_source = 1 AND POLICY.organ_id = '370000004' THEN 'LABUAN'
				     WHEN CLAIM.region_source = 1 THEN 'SINGAST'				     
					 WHEN CLAIM.region_source = 2 THEN 'HNGKAST'
					 WHEN CLAIM.region_source = 3 THEN 'AUS'						 
					 ELSE '-9999'
				     END                                                        AS TransactionBranchCode ,
				'-9999'							                                AS TransactionBrokerCode ,
				CASE WHEN POLICY.policy_system = 'GENIUS' THEN TRIM(genp.MACNCD)
				     WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' THEN  'AWLB'
				     WHEN CLAIM.region_source =1 THEN 'AWSP'
					 WHEN CLAIM.region_source =2 THEN 'AWAS'
					 WHEN CLAIM.region_source =3 THEN 'AWOZ'
					 ELSE '-9999'
				     END  							                            AS TransactionInsuredCode ,
				'-9999'							                                AS TransactionAssuredCode ,
				'-9999'	                                                        AS TransactionLineOfBusinessCode ,
				'-9999'							                                AS NarrativeGroupCode ,
				CAST(POLICY.aw_policy_id AS VARCHAR)                            AS Transref1 ,
				CAST(CLAIM.claim_no AS VARCHAR)	                                AS Transref2 ,
				'CSH'			                                                AS CashTransactionType ,
				@source_key				                                        AS source_key ,
				IIF(SETTLE_PAYEE.settle_currency = 'USD', 1, f.ExchangeRate)    AS ExchangeRate ,
				CONCAT_WS('-','SET',CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR))AS transaction_reference ,
				1							                                    AS loaded_by_subquery ,
				SETTLE_PAYEE.settle_payee_id                                    AS voucher_reference ,
				CASE WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' THEN g.CurrencyCode
				     WHEN CLAIM.region_source =1 THEN 'SGD'
					 WHEN CLAIM.region_source =2 THEN 'HKD'
					 WHEN CLAIM.region_source =3 THEN 'AUD'
					 ELSE '-9999'
				     END                                                        AS reporting_currency_code_1,
				CAST(ABS(CASE WHEN  CLAIM.region_source =1  AND POLICY.organ_id = '370000004' AND SETTLE_PAYEE.equivalent_currency IN ('USD','MYR') THEN (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY) / SETTLE_PAYEE.settle_amount)
						  WHEN  CLAIM.region_source =1  AND POLICY.organ_id = '370000002'AND SETTLE_PAYEE.equivalent_currency = 'SGD'  THEN    (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY) / SETTLE_PAYEE.settle_amount)
					      WHEN  CLAIM.region_source =2  AND SETTLE_PAYEE.equivalent_currency = 'HKD' THEN   (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY) / SETTLE_PAYEE.settle_amount)	
						  WHEN  CLAIM.region_source =3  AND SETTLE_PAYEE.equivalent_currency = 'AUD' THEN   (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY) / SETTLE_PAYEE.settle_amount)	
						  ELSE (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount  /**Foreign curr - Foreign bank*/
						  END)  AS DECIMAL(15,8))                               AS reporting_currency_rate_1, /**allocamt SGD****/
					
				NULL				                                            AS reporting_currency_code_2,
				NULL				                                            AS reporting_currency_rate_2
		FROM AW_SRC.eBao.claim_t_clm_case AS CLAIM
						INNER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
							ON SETTLE.case_id = CLAIM.case_id
							AND SETTLE.region_source = CLAIM.region_source
						INNER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
							ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
							AND SETTLE_PAYEE.region_source = SETTLE.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
							ON POLICY.case_id = CLAIM.case_id
							AND policy.region_source = CLAIM.region_source							
						LEFT JOIN DM_DataStandard.eBao.map_sun6_glcodes AS g
						    ON g.ebao_AccountCode = CAST(SETTLE_PAYEE.bank_allocated_code AS VARCHAR(20))
						LEFT JOIN ETL.dbo.day AS d
							ON d.sql_date = CAST(SETTLE_PAYEE.bank_allocated_date AS DATE)  /***Allocation date***/
						CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01')	AS ap
						LEFT JOIN EDW_PREPROD.dbo.accounting_periods AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
						 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex_to_ccy ON ap2.accounting_period_code = ex_to_ccy.JoinMonth
														   AND ex_to_ccy.ISOCode = CASE WHEN CLAIM.region_source = 01  AND POLICY.organ_id = '370000004' THEN g.CurrencyCode COLLATE DATABASE_DEFAULT /*MYR***/
														                              WHEN CLAIM.region_source = 01 THEN 'SGD'
														                              WHEN CLAIM.region_source = 02 THEN 'HKD'
																					  WHEN CLAIM.region_source = 03 THEN 'AUD'
																					  END
						 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex_to_usd ON ap2.accounting_period_code = ex_to_usd.JoinMonth AND ex_to_usd.ISOCode = SETTLE_PAYEE.equivalent_currency COLLATE Latin1_General_CI_AI /**allocation amt curr example:PLN***/
						 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES f ON   ap2.accounting_period_code = f.JoinMonth AND f.ISOCode = SETTLE_PAYEE.settle_currency COLLATE Latin1_General_CI_AI /**allocation amt curr example:PLN***/
						 LEFT JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master AS genp ON POLICY.aw_policy_id = genp.MAPORF
						 LEFT JOIN EDW_Staging.dbo._USBranchMappings bm ON bm.Branch = genp.MAMABN
					WHERE CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')					
						  AND CLAIM.region_source IN (01,02,03) --AU assumed products sit in Genius which is yet to be onboarded for eBao			
						  AND POLICY.direct_or_assumed_indicator = 'A'
						  AND SETTLE.settlement_no IS NOT NULL
						  AND SETTLE_PAYEE.pay_mode IN  (117,118)
						  AND SETTLE_PAYEE.payment_status IN ('PAID','CANCEL')
						  AND NOT (
									  SETTLE_PAYEE.settle_amount = '0.00000000'
									  AND SETTLE_PAYEE.local_settle_amount = '0.00000000'
								  )
						  AND SETTLE_PAYEE.bank_allocated_code IS NOT NULL /* AND allocation amt non zero***/
						  AND CAST(SETTLE_PAYEE.bank_allocated_date AS DATE) >= @stagingdate
						   

       /* ************stage Adjustments*********** */
		--FX differences 70301
		--SIF Claim pay from OIF SGD Bank - KRW Original currency 
		--SIF Claim pay from OIF USD Bank - KRW Original currency  from USD Bank account
		UNION ALL

		SELECT
		        FORMAT(CLAIM.region_Source,'00')                                AS region_source, 
				CASE WHEN POLICY.policy_system =   'GENIUS' THEN LTRIM(RTRIM(genp.MAMANU)) + LTRIM(RTRIM(genp.MAMASE))
				     ELSE ISNULL(POLICY.aw_policy_id,'-9999')	
					 END	                                                    AS PolicySectionDetailCode,
				'-9999'							                                AS RIPolicySectionDetailCode ,
				CONVERT(DATE,SETTLE_PAYEE.bank_allocated_date)                  AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')                            AS Time_AccountingDate ,
				d.kalido_join_date			                                    AS Time_ReportingDate ,
				d.kalido_join_date				                                AS Time_EntryDate ,
				'1900M01D01'					                                AS Time_AccountedFromDate ,
				'1900M01D01'					                                AS Time_AccountedToDate ,
				ap2.kalido_join_date			                                AS Time_AccountingPeriod , ---Accounting_Period_date
				CONVERT(DATETIME2,SETTLE_PAYEE.bank_allocated_date)             AS Time_GeniusTransactionDate ,
				'-9999'							                                AS Participant_MinorParticipantCode ,
				'1'								                                AS JournalTypeCode ,
				'CSH'							                                AS TransactionTypeCode ,
				SETTLE_PAYEE.settle_currency		                                AS OrigCurrencyCode ,
				'1'					                                            AS GrossRICode ,
				ISNULL('EB'+g.Sun6_AccountCode,'-9999')                         AS AccountMaster ,
				NULL							                                AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)				                                AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)				                                AS TotAllocAmtUSD ,
				CAST(0.01* IIF(				
								CASE WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' AND  g.CurrencyCode ='USD' THEN SETTLE_PAYEE.local_settle_amount -(CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)* IIF(SETTLE_PAYEE.equivalent_currency = 'USD',1,ex_to_usd.ExchangeRate) )
								     WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' AND  g.CurrencyCode ='MYR' THEN 
									  (
									CAST(IIF(SETTLE_PAYEE.reserve_currency = 'MYR',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
										- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'MYR' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
													ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
													END AS DECIMAL(20,3))
									 )
									 WHEN CLAIM.region_source =1 THEN 
									 (
									CAST(IIF(SETTLE_PAYEE.reserve_currency = 'SGD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
										- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'SGD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
													ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
													END AS DECIMAL(20,3))
									 )
								 WHEN CLAIM.region_source =2 THEN  /**settleHKD-allocHKD***/
									 (
									CAST(IIF(SETTLE_PAYEE.reserve_currency = 'HKD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate ) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
										- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'HKD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
													 ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
													 END
								 AS DECIMAL(20,3))
									 )
								WHEN CLAIM.region_source =3 THEN  /**settleAUD-allocAUD***/
									 (
									CAST(IIF(SETTLE_PAYEE.reserve_currency = 'AUD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate ) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
										- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'AUD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
													 ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
													 END
								 AS DECIMAL(20,3))
									 )
				                  END
                              < 0,-1,1)  AS MONEY)                              AS ClosedAmountOrig ,
				
				CAST(CASE WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' THEN SETTLE_PAYEE.local_settle_amount -(CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)* IIF(SETTLE_PAYEE.equivalent_currency = 'USD',1,ex_to_usd.ExchangeRate) )
				          WHEN CLAIM.region_source =1 THEN 
						               IIF(		 CAST(IIF(SETTLE_PAYEE.reserve_currency = 'SGD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
					- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'SGD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
					            ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
								END AS DECIMAL(20,3))
					
									      < 0,-0.01,0.01)
						  WHEN CLAIM.region_source =2 THEN  /**settleHKD-allocHKD***/
									  IIF(CAST(IIF(SETTLE_PAYEE.reserve_currency = 'HKD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate ) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
					- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'HKD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
					             ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
								 END
								 AS DECIMAL(20,3))
					
									   < 0,-0.01,0.01)
						  WHEN CLAIM.region_source =3 THEN  /**settleAUD-allocAUD***/
									  IIF(CAST(IIF(SETTLE_PAYEE.reserve_currency = 'AUD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate ) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
					- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'AUD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
					             ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
								 END
								 AS DECIMAL(20,3))
					
									   < 0,-0.01,0.01)
				            END
                           AS MONEY)                                            AS ClosedAmountUSD ,/**settleUSD-allocUSD***/
				CAST(SETTLE_PAYEE.bank_allocated_date	AS DATE)                AS SettlementDueDate ,
				'Q'								                                AS Trans_Origin ,
				'-9999'							                                AS PayeeCode ,
				'Adjustment_'+IIF(SETTLE_PAYEE.pay_mode = '117' ,'CRN','DRN')   AS TransDesc ,
				'2'								                                AS AllocationStatus ,
				CASE WHEN POLICY.policy_system = 'GENIUS' THEN RTRIM(LTRIM(bm.SUNBranch))
				     WHEN CLAIM.region_source = 1 AND POLICY.organ_id = '370000004' THEN 'LABUAN'
				     WHEN CLAIM.region_source = 1 THEN 'SINGAST'				     
					 WHEN CLAIM.region_source = 2 THEN 'HNGKAST'
					 WHEN CLAIM.region_source = 3 THEN 'AUS'
					 ELSE '-9999'
				     END                                                        AS TransactionBranchCode ,
				'-9999'							                                AS TransactionBrokerCode ,
				CASE WHEN POLICY.policy_system = 'GENIUS' THEN TRIM(genp.MACNCD) 
				     WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004'  THEN  'AWLB'
				     WHEN CLAIM.region_source =1 OR TRIM(genp.MAMABN) = 'SINGAST' THEN 'AWSP'
					 WHEN CLAIM.region_source =2 THEN 'AWAS'
					 WHEN CLAIM.region_source =3 THEN 'AWOZ'
					 ELSE '-9999'
				     END  							                            AS TransactionInsuredCode ,
				'-9999'							                                AS TransactionAssuredCode ,
				'-9999'	                                                        AS TransactionLineOfBusinessCode ,
				'-9999'							                                AS NarrativeGroupCode ,
				CAST(POLICY.aw_policy_id AS VARCHAR)                            AS Transref1 ,
				CAST(CLAIM.claim_no AS VARCHAR)	                                AS Transref2 ,
				'CSH'							                                AS CashTransactionType ,
				@source_key						                                AS source_key ,
				IIF(SETTLE_PAYEE.settle_currency = 'USD', 1, f.ExchangeRate)	AS ExchangeRate ,
				CONCAT_WS('-','SET',CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),'FX_ADJ')AS transaction_reference ,
				2							                                    AS loaded_by_subquery ,
				SETTLE_PAYEE.settle_payee_id                                     AS voucher_reference ,
				CASE WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' THEN g.CurrencyCode
				     WHEN CLAIM.region_source =1 THEN 'SGD'
					 WHEN CLAIM.region_source =2 THEN 'HKD'
					 WHEN CLAIM.region_source =3 THEN 'AUD'
					 ELSE '-9999'
				     END                                                        AS reporting_currency_code_1,
				CAST(CASE WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' AND  g.CurrencyCode ='USD' THEN (ABS(SETTLE_PAYEE.local_settle_amount -(CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)* IIF(SETTLE_PAYEE.equivalent_currency = 'USD',1,ex_to_usd.ExchangeRate) ))/0.01)
				          WHEN CLAIM.region_source =1 AND POLICY.organ_id = '370000004' AND  g.CurrencyCode ='MYR' THEN 
									  (
									CAST(IIF(SETTLE_PAYEE.reserve_currency = 'MYR',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
										- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'MYR' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
													ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
													END AS DECIMAL(20,3))
									 )
				     WHEN CLAIM.region_source =1 THEN  /**Foreign curr - Local bank* OR **Foreign curr - Foreign bank*/
					 (ABS(
					 CAST(IIF(SETTLE_PAYEE.reserve_currency = 'SGD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
					- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'SGD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
					            ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
								END AS DECIMAL(20,3))
					
				)/0.01)
				 WHEN CLAIM.region_source =2 THEN  /**settleHKD-allocHKD***/
					 (ABS(
					CAST(IIF(SETTLE_PAYEE.reserve_currency = 'HKD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate ) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
					- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'HKD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
					             ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
								 END
								 AS DECIMAL(20,3))
					
				)/0.01)
				WHEN CLAIM.region_source =3 THEN  /**settleAUD-allocAUD***/
					 (ABS(
					CAST(IIF(SETTLE_PAYEE.reserve_currency = 'AUD',SETTLE_PAYEE.reserve_settle_amount,(SETTLE_PAYEE.settle_amount*CAST((IIF(SETTLE_PAYEE.settle_currency = 'USD', 1,clex_to_usd.ExchangeRate) / clex_to_ccy.ExchangeRate ) AS DECIMAL(15,8)) )) AS DECIMAL(20,3))
					- CAST(CASE WHEN SETTLE_PAYEE.equivalent_currency = 'AUD' THEN CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)
					             ELSE SETTLE_PAYEE.settle_amount*CAST( (CAST(SETTLE_PAYEE.usd_equivalent AS MONEY)*CAST(IIF(SETTLE_PAYEE.equivalent_currency = 'USD', 1, ex_to_usd.ExchangeRate) / ex_to_ccy.ExchangeRate AS DECIMAL(15,8)))/ SETTLE_PAYEE.settle_amount   AS DECIMAL(15,8)) 
								 END
								 AS DECIMAL(20,3))
					
				)/0.01)
				END AS [DECIMAL](15, 8)) 				                        AS reporting_currency_rate_1, /**settleSGD-allocSGD***/
				NULL				                                            AS reporting_currency_code_2,
				NULL				                                            AS reporting_currency_rate_2
			FROM AW_SRC.eBao.claim_t_clm_case AS CLAIM
						INNER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
							ON SETTLE.case_id = CLAIM.case_id
							AND SETTLE.region_source = CLAIM.region_source
						INNER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
							ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
							AND SETTLE_PAYEE.region_source = SETTLE.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
							ON POLICY.case_id = CLAIM.case_id
							AND policy.region_source = CLAIM.region_source
						LEFT JOIN DM_DataStandard.eBao.map_sun6_glcodes AS g
						    ON g.ebao_AccountCode = CAST(SETTLE_PAYEE.bank_allocated_code AS VARCHAR(20))
						LEFT JOIN ETL.dbo.day AS d
							ON d.sql_date = CAST(SETTLE_PAYEE.bank_allocated_date AS DATE)/***Allocation date***/
						CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01')	AS ap
						LEFT JOIN EDW_PREPROD.dbo.accounting_periods AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex_to_ccy ON ap2.accounting_period_code = ex_to_ccy.JoinMonth
														   AND ex_to_ccy.ISOCode = CASE WHEN CLAIM.region_source = 01  AND POLICY.organ_id = '370000004' THEN g.CurrencyCode COLLATE DATABASE_DEFAULT
														                              WHEN CLAIM.region_source = 01 THEN 'SGD'
														                              WHEN CLAIM.region_source = 02 THEN 'HKD'
																					  WHEN CLAIM.region_source = 03 THEN 'AUD'
																					  END
						 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex_to_usd ON ap2.accounting_period_code = ex_to_usd.JoinMonth AND ex_to_usd.ISOCode= SETTLE_PAYEE.equivalent_currency COLLATE Latin1_General_CI_AI /**allocation curr SGD/HKD/MYR oR USD only***/
                       --Get Fx as of Claim Processing Date
					   LEFT JOIN ETL.dbo.day d2 ON d2.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) /***ClaimPayment date***/
					    CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d2.sql_date,'1900-01-01') gap
					   LEFT JOIN EDW_PREPROD.dbo.accounting_periods appr ON appr.accounting_period_key = gap.accounting_period_key
					   LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES clex_to_ccy ON appr.accounting_period_code = clex_to_ccy.JoinMonth
																			   AND clex_to_ccy.ISOCode =CASE WHEN CLAIM.region_source = 01  AND POLICY.organ_id = '370000004' THEN g.CurrencyCode COLLATE DATABASE_DEFAULT
																											  WHEN CLAIM.region_source = 01 THEN 'SGD'
																											  WHEN CLAIM.region_source = 02 THEN 'HKD'
																											  END
					  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES clex_to_usd ON appr.accounting_period_code = clex_to_usd.JoinMonth AND clex_to_usd.ISOCode= SETTLE_PAYEE.settle_currency COLLATE Latin1_General_CI_AI	/***ClaimPayment curr***/
					  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES f ON   ap2.accounting_period_code = f.JoinMonth AND f.ISOCode = SETTLE_PAYEE.settle_currency COLLATE Latin1_General_CI_AI 
					  LEFT JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master AS genp ON POLICY.aw_policy_id = genp.MAPORF
					  LEFT JOIN EDW_Staging.dbo._USBranchMappings bm ON bm.Branch = genp.MAMABN
					WHERE CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
						  AND CLAIM.region_source IN ( 1,2,3)
						  AND POLICY.direct_or_assumed_indicator = 'A'
						  AND SETTLE.settlement_no IS NOT NULL						  
						  AND SETTLE_PAYEE.pay_mode IN  (117,118)
						  AND SETTLE_PAYEE.payment_status IN ('PAID','CANCEL')
					      AND (
							   --LB
									(CLAIM.region_source = 1 AND POLICY.organ_id = '370000004' AND SETTLE_PAYEE.settle_currency <> 'USD' AND g.CurrencyCode = 'USD') --Foreign Currency claim paid from USD Bank
									 OR 
									 (CLAIM.region_source = 1 AND POLICY.organ_id = '370000004' AND SETTLE_PAYEE.settle_currency <> 'MYR' AND g.CurrencyCode = 'MYR')--Foreign Currency claim paid from MYR Bank
									 OR 
									 --SG
									(CLAIM.region_source = 1 AND POLICY.organ_id = '370000002'AND SETTLE_PAYEE.settle_currency <> 'SGD' /*AND SETTLE_PAYEE.equivalent_currency IN('SGD','USD')*/)
									 OR
									 --HK
									(CLAIM.region_source = 2 AND SETTLE_PAYEE.settle_currency <> 'HKD' /*AND SETTLE_PAYEE.equivalent_currency IN('USD')*/)
									OR
									 --AU
									(CLAIM.region_source = 3 AND SETTLE_PAYEE.settle_currency <> 'AUD') 
						       )/**Foreign curr - Local bank* OR **Foreign curr - Foreign bank*/
						  AND NOT (
									  SETTLE_PAYEE.settle_amount = '0.00000000'
									  AND SETTLE_PAYEE.local_settle_amount = '0.00000000'
								  )
						  AND SETTLE_PAYEE.bank_allocated_code IS NOT NULL
						  AND SETTLE_PAYEE.usd_equivalent <> '0.00000000'	 /* AND allocation amt non zero***/
						  AND NOT (
						           SETTLE_PAYEE.settle_currency = SETTLE_PAYEE.EQUIVALENT_CURRENCY
						            AND SETTLE_PAYEE.settle_amount = CAST(SETTLE_PAYEE.USD_EQUIVALENT AS MONEY)
									AND ap2.accounting_period_code = appr.accounting_period_code

									)
						  AND CAST(SETTLE_PAYEE.bank_allocated_date AS DATE) >= @stagingdate;
						
				
--Interfundlogic for SG
 UPDATE a
 SET a.TransactionRef1= CONCAT(a.TransactionRef1,'_INTFND')
 FROM
 EDW_Staging.eBao.TDS_Account AS a
 INNER JOIN DM_DataStandard.eBao.map_sun6_glcodes da
 ON a.AccountMaster = 'EB'+da.Sun6_AccountCode
 --INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd  ON mpd.MSTR_PLCY_CD = a.DIRECT_PLCY_CD COLLATE DATABASE_DEFAULT
 INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ape ON APE.MSTR_PLCY_CD=a.PolicySectionDetailCode COLLATE DATABASE_DEFAULT 
  WHERE a.region_source = 01
  AND a.TransactionBranchCode IN ('SINGAST','SNGLYD','SINGPO')
  AND a.loaded_by_subquery IN (1,2)
 AND ape.policy_source IN( 'PREMIUM','GENIUS')
 AND ape.END_DATE = '9999-12-31'
 --AND mpd.POLICY_SOURCE = 'PREMIUM'
 --AND mpd.source_key =5
  AND ape.SIF_OIF <> da.FundType COLLATE DATABASE_DEFAULT;
  
  --Fx Adjustments
 UPDATE a
 SET a.AccountMaster = 'EB70301'
 FROM
 EDW_Staging.eBao.TDS_Account AS a
  WHERE a.region_source IN ( 01,02,03)
  AND a.loaded_by_subquery = 2;

  ---0 Fx diffs
DELETE a
 FROM
 EDW_Staging.eBao.TDS_Account AS a
  WHERE a.region_source IN ( 01,02,03)
  AND a.loaded_by_subquery = 2
  AND a.AccountMaster = 'EB70301'
  --AND a.TransactionBranchCode IN ('SINGAST', 'HNGKAST')
  AND ABS(a.ClosedAmountOrig) = 0.01 AND ABS(a.ClosedAmountUSD) = 0.01 AND ABS(CAST(a.ClosedAmountOrig*a.reporting_currency_rate_1 AS DECIMAL(20,4))) = 0.0000;

        /****Interfund Account code 26418***/
		/*--SIF claim & OIF bank (Payment made via OIF Bank account	)	
		--OIF claim & OIF bank (Payment made via OIF Bank account	)
	
				--AND bank oif <> policy oif
		
			--FX fund as is amount reversed
		
				--AND g.Sun6_AccountCode = '70301'
				*/


		/* ************Update Codes*********** */
		UPDATE	EDW_Staging.ebao.TDS_Account
		SET		BankCode			= CASE WHEN CashTransactionType != 'CSH' THEN '-9999'	ELSE Bankcode END  ,
				BankName			= CASE WHEN CashTransactionType != 'CSH' THEN 'Uncoded'	ELSE Bankcode END ,
				Payment_type		= '-9999',
				TransactionASLOB	= '-9999',
				TransactionLineOfBusinessCode = ISNULL(TransactionLineOfBusinessCode,'-9999'),
				PreAllocationGroup	= '-9999',
				EntryUserCode		= '-9999',
				PolicySectionDetailCode = ISNULL(PolicySectionDetailCode, '-9999');


		UPDATE  EDW_Staging.ebao.TDS_Account
        SET     AuditNumber = CAST(HASHBYTES('MD5',CONCAT(PolicySectionDetailCode,
											AccountMaster,
											TransactionRef1,
											TransactionRef2,
											JournalTypeCode,
											Time_AccountingPeriod,
											CAST(ClosedAmountOrig AS VARCHAR(15)),
											CAST(source_key AS VARCHAR(1)),
											transaction_reference
											)) AS VARCHAR(20)),
				Concatenated_Unique_Identifier = CAST(CONCAT(PolicySectionDetailCode,'_',
											AccountMaster,'_',
											TransactionRef1,'_',
											TransactionRef2,'_',
											JournalTypeCode,'_',
											Time_AccountingPeriod,'_',
											CAST(ClosedAmountOrig AS VARCHAR(15)),'_',
											CAST(source_key AS VARCHAR(1)),'_',
											CAST(transaction_reference AS VARCHAR(20))
											)	AS VARCHAR(200))
        WHERE   source_key = @source_key;

	

		/*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

        SELECT  @vn_max_event_id		= ISNULL(@vn_last_processed_event_id, @vn_max_event_id);
        SELECT  @vdt_data_datetime		= ( SELECT   sql_date
											FROM     ETL.dbo.day
											WHERE    today = 1
										  );
		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name	= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error,
			@ps_comment					= NULL,
            @pn_max_processed_event_id	= @vn_max_event_id;

        COMMIT TRANSACTION;
    END TRY


    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

        SET @vs_user_message			= 'Error: Loading table_name between '
											+ CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
											+ CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime	= @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error,
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;

		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name	= @vs_object_name,
			@user_message	= @vs_user_message,
            @status			= 0,
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH
