-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Create_Procede_Claim_Reserve_Adjustments


CREATE PROCEDURE dbo.[usp_Create_Procede_Claim_Reserve_Adjustments]

AS 

	/*****************************************************************************
	**		Name:		dbo.[usp_Create_Procede_Claim_Reserve_Adjustments]
	**		Desc:		Creates claim reserve adjustment entries for Procede Claims with reserves down to zero in Procede. 
	**					Calculated reserves in other currency might not be zero because of the FX and need to be brought to zero.
	**		Tables:		Populates entries in the EDW_Staging.[Procede].TDS_CLAIM_PROCEDE_RI_Rsrv_Adjustments  
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		07/16/2018	Masha Shtaveman		initial verstion
	**		02/27/2025	Vl.Savchuk			TDS_CLAIM_PROCEDE_RI CTE row_number query changed to generate same records order
	******************************************************************************/
	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

	SET @vn_error = 0
	SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	SET @vn_rows_processed = 0
	SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
    DECLARE @StartDate datetime,
		@EndDate datetime,
		@BookingDateStart datetime,
		@BookingDateEnd datetime,
		@CurrentPartitionDate datetime,
		@Source char(7)
	
	SET @Source = 'PROCEDE'
	
    BEGIN TRY 

        BEGIN TRANSACTION 

SELECT  @CurrentPartitionDate = current_partition_date 
        FROM    EDW_PREPROD..partition_manager
        WHERE   table_name = 'ALL'
        
		--Remove Adjustments created this month from Adjustment table. They already have been removed from TDS
		DELETE tds
		FROM EDW_Staging.[Procede].TDS_CLAIM_PROCEDE_RI_Rsrv_Adjustments tds
		JOIN EDW_PREPROD.dbo.MAP_TIME mtap 
		ON TDS.REPORTING_DAY = MTAP.BE_ID collate database_default 	AND MTAP.END_DATE = '12/31/9999'  
		WHERE    MTAP.K1PERIOD_OF_TIME >= @CurrentPartitionDate
		AND  [TRANSACTION_ID] not LIKE  '%HIST%' -- dont remove one time history corrections
       
	   
	   -- Get Procede claims with ceded reserves down to zero in USD (Original)
		-- but with calculated amount in other currency not zero because of the FX differences.
		--Include previously created reserve adjustments -  ADD UNION
		IF  EXISTS (Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#temp_claims') AND Type = 'U') 
			BEGIN
				DROP TABLE #temp_claims
			END
		
		IF  EXISTS (Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Adj_Work') AND Type = 'U') 
				BEGIN
					DROP TABLE #Adj_Work
				END
			SELECT ClaimID,
			ORIG_ORIGINAL_CURRENCY,
			CLAIM_MVMT_TYPE_2,
			SUM([TRAN_AMT]) as TRAN_AMT, 
			--SUM([TRAN_AMT_USD]) as TRAN_AMT_USD
			--10/18/2021 - don't include previuos USD adjustments
			SUM(CASE  WHEN [TRANSACTION_ID] LIKE '%RSRV_ADJ%' THEN 0.00 ELSE  CAST(TRAN_AMT_USD as decimal(20, 2)) END) as  TRAN_AMT_USD
			INTO #temp_claims
			FROM [EDW_Staging].[Procede].[TDS_CLAIM_PROCEDE_RI]
			WHERE TRANSACTION_ID like 'RIR%'
			and ( [TRANSACTION_ID] not  LIKE '%RSRV_ADJ%'  OR ([TRANSACTION_ID]   LIKE '%RSRV_ADJ%' and TRANSACTION_DATE <>'2018-07-31 23:59:59.000' AND [TRANSACTION_ID]  NOT LIKE '%RSRV_ADJ5%'))
			group by ClaimID, ORIG_ORIGINAL_CURRENCY, CLAIM_MVMT_TYPE_2
			Having ( sum(CAST(TRAN_AMT as decimal(20, 2)))= 0.00 AND  SUM(CASE  WHEN [TRANSACTION_ID] LIKE '%RSRV_ADJ%' THEN 0.00 ELSE  CAST(TRAN_AMT_USD as decimal(20, 2)) END)<>0.00) 
				   OR (sum(CAST(TRAN_AMT as decimal(20, 2)))<> 0.00 AND SUM(CASE  WHEN [TRANSACTION_ID] LIKE '%RSRV_ADJ%' THEN 0.00 ELSE  CAST(TRAN_AMT_USD as decimal(20, 2)) END)= 0.00 )
			order by ClaimID
			
						;
			WITH CTE AS
			(
			SELECT ClaimID ,MT.K2PERIOD_OF_TIME EntryDate, CLAIM_MVMT_TYPE_2, ORIG_ORIGINAL_CURRENCY,[TRANSACTION_ID], ROW_NUMBER() OVER ( PARTITION BY ClaimID, CLAIM_MVMT_TYPE_2, ORIG_ORIGINAL_CURRENCY ORDER BY ClaimID, CLAIM_MVMT_TYPE_2, ORIG_ORIGINAL_CURRENCY, MT.K2PERIOD_OF_TIME desc, TRANSACTION_ID)AS RowNum  	
			FROM [EDW_Staging].[Procede].[TDS_CLAIM_PROCEDE_RI]
			Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT 
				  on MT.BE_ID collate SQL_Latin1_General_CP1_CI_AS = ENTRY_DATE_DAY
			where TRANSACTION_ID like 'RIR%'  AND [TRANSACTION_ID] not LIKE  '%RSRV_ADJ'
			and MT.K2PERIOD_OF_TIME >= @CurrentPartitionDate
 			)


				SELECT  
					[AD_ID]
				  ,[BATCH_ID]
				  ,TDS.[TRANSACTION_ID]+ '-RSRV_ADJ'  [TRANSACTION_ID]
				  ,[TRANSACTION_DATE]
				  ,[TRANSACTION_REF]
				  ,[TRANSACTION_NOTE]
				  ,[SUB_BATCH_ID]
				  ,[Direct_Master_Policy]
				  ,[CLAIM_MVMT_TYPE_2]
				  ,[AUTHORISATION_STATUS]
				  ,[FGU_AMOUNT]
				  ,[GGN_OUTSTANDING_TYPE]
				  ,[OS_STATUS]
				  ,[OUTSTANDING_PAYMENT]
				  ,[ORIG_ORIGINAL_CURRENCY]
				  ,[PAYEE]
				  ,[RI_ATTACHMENT_SEQUENCE]
				  ,[ENTRY_DATE_DAY]
				  ,[CLAIM_USER]
				  ,[MVMT_AMT]
				  ,[MVMT_AMT_UOM]
				  ,[MVMT_AMT_USD]
				  ,[MVMT_AMT_USD_UOM]
				 -- ,TDS.[TRAN_AMT]
				 -- ,TDS.[TRAN_AMT_USD]
				 , [TRAN_AMT] =tr.TRAN_AMT *(-1) --OR 0.00)
				  ,[TRAN_AMT_UOM]
				,   [TRAN_AMT_USD] = tr.[TRAN_AMT_USD] *(-1)--OR 0.00)
				  ,[TRAN_AMT_USD_UOM]
				  ,[CEDED_MASTER_POLICY]
				  ,[CLAIM_SECTION]
				  ,[PAYMENT_DAY]
				  ,[CLM_PAID_FROM_DAY]
				  ,[CLM_PAID_TO_DAY]
				  ,[REPORTING_DAY]
				  ,[POSTING_DAY]
				  ,[TRANSACTION_DATE_DAY]
				  ,[STATSHEADERSEQ]
				  ,[STATSSECTIONSEQ]
				  ,[CLM_TXN_HDR]
				  ,[CLM_TXN_AMT]
				  ,[AMOUNT_RETAINED_FLAG]
				  ,[CLAIM_PAYMENT_AUTHORISER]
				  ,[PAYMENT_AUTH_DATE]
				  ,[PAYMENT_AUTH_TIME]
				  ,[CLM_TXN_ASLOB]
				  ,[CLAIMTRANSACTIONFXRATE]
				  ,[TRANSACTIONICPFLAG]
				  ,[TRANSACTIONICP]
				  ,[TRANSACTIONTYPE]
				  ,[PARTICIPANT]
				  ,[PART_BROKER]
				  ,[TRANSACTION_INS_CD]
				  ,[EDW_TRAN_CHECK]
				  ,[REC_PAY_FLAG]
				  ,[FINPRODGRP]
				  ,[RESERVEGROUP]
				  ,[COVERAGE]
				  ,[INVOICE_NUMBER]
				  ,[MEDICAL_1099]
				  ,[ATTORNEY_1099]
				  ,[CLAIMANT_OTHER_INCOME_1099]
				  ,[PAYMENTMETHOD]
				  ,[CLAIMID]
				  ,[UnallocatedTranAmount]
				  ,[UnallocatedTranAmountUSD]
				  ,[SettlementDueDate]
				  ,[ContractLayerCode]
				  ,[REINSDESIGNATIONCODE1]
				  ,[REINSDESIGNATIONCODE2]
				  ,[IRSourceCode]
				  ,[SettCurrCode]
				  ,[SettFXRate]
				  ,[TXN_PROD_DEPT_CD]
				  ,[LOB_CoverageLineCode]
				  ,[source_key]
				  ,[Medical_Transaction]
				  ,[policy_source]
			INTO #Adj_Work 
			FROM [EDW_Staging].[Procede].[TDS_CLAIM_PROCEDE_RI] TDS 
			  JOIN ( 
			  select [TRANSACTION_ID], TRAN_AMT, TRAN_AMT_USD
			from CTE 
			JOIN #temp_Claims ON CTE.ClaimID = #temp_Claims.ClaimID collate SQL_Latin1_General_CP1_CI_AS 
			and CTE.CLAIM_MVMT_TYPE_2 = #temp_Claims.CLAIM_MVMT_TYPE_2 collate SQL_Latin1_General_CP1_CI_AS
			and CTE.ORIG_ORIGINAL_CURRENCY = #temp_Claims.ORIG_ORIGINAL_CURRENCY collate SQL_Latin1_General_CP1_CI_AS
			where RowNum = 1) tr
			ON tr.[TRANSACTION_ID] = TDS.[TRANSACTION_ID] --AND TDS.[TRANSACTION_ID] not LIKE  '%RSRV_ADJ'
			 Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT -- Transaction Date
							  on MT.BE_ID collate SQL_Latin1_General_CP1_CI_AS = ENTRY_DATE_DAY
			-- do not insert twice
			--WHERE TDS.[TRANSACTION_ID]+ '-RSRV_ADJ' NOT IN (select TRANSACTION_ID from EDW_Staging.[Procede].TDS_CLAIM_PROCEDE_RI_Rsrv_Adjustments)


			
			--Update Work table with current booking period
			;
			WITH CTE AS(
			select --distinct 
			ROW_NUMBER() OVER(ORDER BY MTAP.K1PERIOD_OF_TIME desc , MTAP2.K2PERIOD_OF_TIME DESC) AS RowNum, 
				ENTRY_DATE_DAY 
				,MTAP.K2PERIOD_OF_TIME reportdate,
				PAYMENT_DAY	,
				CLM_PAID_FROM_DAY	,
				CLM_PAID_TO_DAY,
				REPORTING_DAY	,
				POSTING_DAY	,
				TRANSACTION_DATE_DAY,
				PAYMENT_AUTH_DATE, SettlementDueDate, TRANSACTION_DATE
				FROM EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI tds
				JOIN EDW_PREPROD.dbo.MAP_TIME mtap 
				ON TDS.REPORTING_DAY = MTAP.BE_ID collate database_default 	AND MTAP.END_DATE = '12/31/9999'  
				JOIN EDW_PREPROD.dbo.MAP_TIME mtap2 
				ON TDS.ENTRY_DATE_DAY = MTAP2.BE_ID collate database_default 	AND MTAP2.END_DATE = '12/31/9999' 
				WHERE    MTAP.K1PERIOD_OF_TIME >= @CurrentPartitionDate
				
			)
			-- select * from cte where RowNum =1 
			-- Keep reporting date of the intitial transaction

			UPDATE #Adj_Work
			SET
			ENTRY_DATE_DAY =CTE.ENTRY_DATE_DAY	, --2018-05-21 00:00:00.000
			MVMT_AMT = TRAN_AMT	,
			MVMT_AMT_USD	= TRAN_AMT_USD,
			PAYMENT_DAY	=CTE.PAYMENT_DAY,
			CLM_PAID_FROM_DAY	=CTE.CLM_PAID_FROM_DAY,
			CLM_PAID_TO_DAY	=CTE.CLM_PAID_TO_DAY,
			--REPORTING_DAY	=CTE.REPORTING_DAY,
			POSTING_DAY	=CTE.POSTING_DAY,
			--TRANSACTION_DATE_DAY	=CTE.TRANSACTION_DATE_DAY,
			PAYMENT_AUTH_DATE	=CTE.PAYMENT_AUTH_DATE,
			UnallocatedTranAmount =	0,
			UnallocatedTranAmountUSD=	0,
			CLM_TXN_HDR = CLM_TXN_HDR +'_RSRV_ADJ'
			--TRANSACTION_DATE = CTE.TRANSACTION_DATE
			FROM CTE where RowNum =1

		--select * from #Adj_Work

		-- according to Funmi we are only corecting OC reserves
		DELETE FROM #Adj_Work WHERE  [TRAN_AMT_USD] <> 0.00

		IF @CurrentPartitionDate =  '2019-01-01 00:00:00.000' 
		BEGIN
			DELETE FROM #Adj_Work
			WHERE ClaimID  IN ( select ClaimID from EDW_Staging.[Procede].TDS_CLAIM_PROCEDE_RI_Rsrv_Adjustments
								where   [TRANSACTION_ID]   LIKE  '%HIST%')
		END
		
		--re-evalute USD amounts based on the current month rate
		UPDATE TRX
		SET CLAIMTRANSACTIONFXRATE=  Convert(Numeric(18,9),Round(1/ExchangeRate,5)),
		tran_AMT_USD = CAST( TRAN_AMT/Convert(Numeric(18,9),Round(1/ExchangeRate,5)) AS DECIMAL(20, 2)) 
		FROM #Adj_Work TRX
		INNER JOIN EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY = MTAP.BE_ID collate database_default AND MTAP.END_DATE = '12/31/9999' 
		Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
		on ORGCUR.BE_ID collate SQL_Latin1_General_CP1_CI_AS = ORIG_ORIGINAL_CURRENCY
                 Left outer join EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES fxrate 
                     ON fxrate.ISOCode = ORGCUR.ORIG_CURR_CD 
                                 AND convert(varchar(4),year(MTAP.K1PERIOD_OF_TIME)) + '/' +  Right('0' + convert(varchar(2),month(MTAP.K1PERIOD_OF_TIME)),2) = fxrate.JoinMonth COLLATE Latin1_General_CI_AI 
    					WHERE     MTAP.K1PERIOD_OF_TIME >= @CurrentPartitionDate

		UPDATE #Adj_Work
			SET	MVMT_AMT_USD	= TRAN_AMT_USD
		
		
		---Final Product 
		INSERT INTO 
		EDW_Staging.[Procede].TDS_CLAIM_PROCEDE_RI_Rsrv_Adjustments
		SELECT * FROM #Adj_Work
		

		--Insert dummy USD (only) rows into V_Procede_RI_Claim_TRX for Audit purposes
		--ssis was modified to not delete ADJ from V_Procede_RI_Claim_TRX
		
		--08-07-2019 delete adjustments before insert in case package restarts
		DELETE FROM  SRC_PROCEDE_DB.dbo.V_Procede_RI_Claim_TRX
		WHERE AffiliateBookingPeriodEndDate > @CurrentPartitionDate
		AND CededTransactionCode   LIKE '%ADJ'
		       

		INSERT INTO SRC_Procede_DB.[dbo].[V_Procede_RI_Claim_TRX] 
		( [ContractLayerParticipantUID] ,
			[CededTransactionCode] ,
			[TransactionAmount] ,
			[OpenBalanceAmount] ,
			[CededTransactionSubHdrUID] ,
			[ForeignExchangeRate] ,
			[AccountingPeriodStartDate] ,
			[AccountingPeriodEndDate] ,
			[ProcessingDate] ,
			[AffiliateBookingPeriodStartDate] ,
			[AffiliateBookingPeriodEndDate] ,
			[CurrencyCode],
			[ClaimUID] ,
			[ClaimID] ,
			[ClaimantID] ,
			[ContractUID] ,
			[ContractLayerUID] ,
			[ContractLayerNumber] ,
			[ContractCode] ,
			[ContractName] ,
			[UnderwritingYear] ,
			[ContractTypeCode] ,
			[InwardRiskID] ,
			[EffectiveDate] ,
			[ExpirationDate] ,
			[SourceCode] ,
			[InsuredCompanyCode],
			[OrganizationCode_Part] ,
			[OrganizationCode_Brk] ,
			[CompanyCode],
			[GeoLocationOfRisk] ,
			[ProductLineCode] ,
			[CoverageLineCode] ,
			[CoverageSubLineCode] ,
			[PaidReserveFlag] ,
			[ClaimPremiumTypeCode] ,
			[TransactionSubTypeCode] ,
			[ContractLayerCode] ,
			[InRiskOriginCode] ,
		  UserAttachment10
 			)

		SELECT
			0, --ContractLayerParticipantUID
			ACT2.CLM_MVMT_TYP2_CD +'ADJ', --	[CededTransactionCode] 
			round([TRAN_AMT_USD],2) ,
			0.00 ,--[OpenBalanceAmount] 
			0, --[CededTransactionSubHdrUID] 
			[CLAIMTRANSACTIONFXRATE],--[ForeignExchangeRate] 
			MTAP2.K2PERIOD_OF_TIME, --[AccountingPeriodStartDate] 
			MTAP2.K2PERIOD_OF_TIME, --[AccountingPeriodEndDate] 
			MTAP.K2PERIOD_OF_TIME,--[ProcessingDate] 
			MTAP.K2PERIOD_OF_TIME, --[AffiliateBookingPeriodStartDate] -from Reporting date
			MTAP.K2PERIOD_OF_TIME, --[AffiliateBookingPeriodEndDate] - from Reporting date
			'USD', --CurrencyCode
			0,--[ClaimUID] 
			[CLAIMID],--[ClaimID] 
			'NOID', --[ClaimantID]
			0, --[ContractUID]
			0, --[ContractLayerUID] 
			0, --[ContractLayerNumber]
			[ContractLayerCode], --[ContractCode]
			[ContractLayerCode], --[ContractName] 
			1999, --[UnderwritingYear]
			'N' , --[ContractTypeCode] 
			[TRANSACTION_REF], --[InwardRiskID] 
			'1/1/1900', --[EffectiveDate] 
			'1/1/1900', --[ExpirationDate] 
			--[IRSourceCode], --[SourceCode] 
			CASE [IRSourceCode] WHEN 'PRMIUM' THEN
				CASE [TRANSACTION_INS_CD] 
				WHEN 'AWAS' THEN 'HNKAST'
				WHEN 'AWSP' THEN 'SINAST'
				WHEN 'AWLB' THEN 'LABUAN'
				ELSE [IRSourceCode] END
				ELSE [IRSourceCode] END, --[SourceCode] 
			[TRANSACTION_INS_CD], --[InsuredCompanyCode] 
			[PARTICIPANT],
			[PART_BROKER],
			[TRANSACTION_INS_CD],	--[CompanyCode]
			'NA', --[GeoLocationOfRisk] 
			[TXN_PROD_DEPT_CD], --[ProductLineCode] 
			isNull([LOB_CoverageLineCode],''), --[CoverageLineCode] 
			'NA',--[CoverageSubLineCode] 
			'R', --[PaidReserveFlag]
			'C', --[ClaimPremiumTypeCode] 
			CASE ACT2.CLM_MVMT_TYP2_CD WHEN 'IND' THEN 'IND' ELSE 'LAE' END, --[TransactionSubTypeCode]
			[ContractLayerCode],--[ContractLayerCode] 
			[IRSourceCode] , --[InRiskOriginCode] 
			ORGCUR.ORIG_CURR_CD -- UserAttachment10
		   FROM  #Adj_Work TDS
  			JOIN EDW_PREPROD.dbo.MAP_TIME mtap 
				ON TDS.REPORTING_DAY = MTAP.BE_ID collate database_default 	AND MTAP.END_DATE = '12/31/9999'  
			JOIN EDW_PREPROD.dbo.MAP_TIME mtap2 
				ON TDS.ENTRY_DATE_DAY = MTAP2.BE_ID collate database_default 	AND MTAP2.END_DATE = '12/31/9999' 
			Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
				ON ACT2.BE_ID = CLAIM_MVMT_TYPE_2 collate SQL_Latin1_General_CP1_CI_AS
			left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
				on ORGCUR.BE_ID = ORIG_ORIGINAL_CURRENCY collate SQL_Latin1_General_CP1_CI_AS
			--where [TRAN_AMT_USD] <> 0.00



			/*Gather info for etl_controller*/
				
			SET @vn_rows_processed = ROWCOUNT_BIG()
			SET @vn_last_processed_event_id = SCOPE_IDENTITY()
			SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
			SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
											 @vn_max_event_id)
											 
			SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

			/*Update etl_controller:*/
						   
			EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			   @pn_rows_processed = @vn_rows_processed,
			   @pdt_data_datetime = @vdt_data_datetime,
			   @pdt_process_start_datetime = @vdt_process_start_datetime,
			   @pdt_process_end_datetime = @vdt_process_end_datetime,
			   @pn_error_number = @vn_error, @ps_comment = NULL,
			   @pn_max_processed_event_id = @vn_max_event_id						
							
			COMMIT TRANSACTION 

		END TRY

		BEGIN CATCH
			
			IF @@TRANCOUNT > 0 
				BEGIN
					ROLLBACK TRANSACTION ;
				END

			SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

			SET @vs_user_message = 'Error: Updating Procede.STG_TDS_Financials_Procede_RI between '
				+ CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
				+ CAST(@vn_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

			 EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
				@pn_rows_processed = @vn_rows_processed,
				@pdt_process_start_datetime = @vdt_process_start_datetime,
				@pdt_data_datetime = @vdt_data_datetime,
				@pdt_process_end_datetime = @vdt_process_end_datetime,
				@pn_error_number = @vn_error, @ps_comment = @vs_user_message,
				@pn_max_processed_event_id = @vn_max_event_id
				
			/*Log error in error_log table */

			EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
				@object_name = @vs_object_name, @user_message = @vs_user_message,
				@status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

			SET @vs_user_message = ERROR_MESSAGE() ;
			SET @vn_error_severity = ERROR_SEVERITY() ;
			SET @vn_error_state = ERROR_STATE() ;

			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH	



