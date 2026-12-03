-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Generate_Procede_Minimum_Ceded_Premium


CREATE PROCEDURE dbo.usp_Generate_Procede_Minimum_Ceded_Premium

AS 

	/*****************************************************************************
	**		Name:		dbo.usp_Generate_Procede_Minimum_Ceded_Premium
	**		Desc:		Creates Minimum_Ceded_Premium adjustment entries for Procede.
	**		Tables:		
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		04/29/2019	Masha Shtaveman		initial verstion --MinimumCededPremium 04/18/2019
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
    
    DECLARE 
		@CurrentPartition_Date datetime,
		@AccountingPeriod_Date DATETIME,
		@AccountingPeriod_str varchar(7),
		@AccountingPeriod_EndDate datetime 
	
		
    BEGIN TRY 

        BEGIN TRANSACTION 
        -- Get Accounting period to use - check if we have value in the control table

		IF   NOT EXISTS ( SELECT accounting_period_date FROM  src_procede_db.dbo.MinCededPrem_accounting_period WHERE accounting_period_date IS NOT NULL) 
		BEGIN 
			SELECT TOP 1 @AccountingPeriod_Date = current_partition_date 
			FROM EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'
		END
 
		ELSE
		BEGIN 
			SELECT TOP 1 @AccountingPeriod_Date = accounting_period_date 
			FROM  src_procede_db.dbo.MinCededPrem_accounting_period 
			WHERE accounting_period_date IS NOT NULL
		END
	
	
		--clean temp tables
		IF  EXISTS (Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#temp_layer') AND Type = 'U') 
		BEGIN
			DROP TABLE #temp_layer
		END
			
		IF  EXISTS (Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#temp_participation') AND Type = 'U') 
		BEGIN
			DROP TABLE #temp_participation
		END

		IF  EXISTS (Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Adj_Work') AND Type = 'U') 
		BEGIN
			DROP TABLE #Adj_Work
		END


		 --DECLARE 
			--@AccountingPeriod_Date DATETIME
			--select @AccountingPeriod_Date = '2021-06-01'
		--Remove Adjustments created this month from Adjustment table. 
		DELETE FROM [src_procede_db].[dbo].V_Procede_RI_Premium_TRX_MinCededPrem
		WHERE AffiliateBookingPeriodStartDate = @AccountingPeriod_Date

		--Remove Layer level Adjustments created this month. 
		DELETE FROM [src_procede_db].[dbo].V_Procede_RI_Layer_MinCededPrem
		WHERE accounting_period_date = @AccountingPeriod_Date
		
		
		/* PART 1 - BY LAYER */
		-- Get all the contracts that have Min Premium set up in Procede 

		SELECT * 
			INTO #temp_layer
			FROM [src_procede_db].[dbo].V_Procede_RI_Layer_MinCededPrem
			WHERE 1=2
		;
		With CTE_Layer as
			(	Select
				ROW_NUMBER() OVER (PARTITION BY ContractID,ContractLayerNumber ORDER BY EndorsementChangeDate Desc) as RowNumb
				,*
				From [src_procede_db].dbo.V_Procede_RI_Treaty_FULL
				where TermTypeCode ='PREMM'
			)
			--Layer Percentage
		,CTE_Percentage as
			(	Select
				ROW_NUMBER() OVER (PARTITION BY ContractLayerUID ORDER BY ContractLayerUID, [EffectiveDate] Desc) as RowNumb
				,*
				From [src_procede_db].[dbo].[V_Procede_RI_Layer_Percentage] 
			)
		, CTE_Commission as
			(Select
				ROW_NUMBER() OVER (PARTITION BY ContractID,ContractLayerNumber ORDER BY EndorsementChangeDate Desc) as RowNumb
				,*
				From [src_procede_db].dbo.V_Procede_RI_Treaty_FULL
				where TermTypeCode ='COMMF')
	  
			INSERT INTO #temp_layer
			(
			 [ContractLayerUID], MinPremLayerPercent,
			[ContractLayerCode], 
			ContractCode, 
			ContractExpDate, 
			ContractBaseCurrency,
			PremiumRatePercent
			, LayerPercentage
			,MinimumPremium
			,PartialParticipationFlag
			,Commission_Rate
			,minpremceded_premium
			,accounting_period_date
			,Premium_Actual 
			,Commissions_Actual 
			,minpremceded_commissions
			,Min_Prem_Adj
			,Min_Comm_Adj)

			SELECT L.[ContractLayerUID], L.MinPremLayerPercent,
			L.[ContractLayerCode], 
			L.ContractCode, 
			L.ContractExpDate, 
			ISNULL(L.ContractBaseCurrency,''),
			L.PremiumRatePercent
			, ISNULL( cast (L.MinPremLayerPercent as decimal(18,5) ), P.[LayerPercentage]) as LayerPercentage
			,L.MinimumPremium
			,CASE ISNULL( L.MinPremLayerPercent, 0.00) WHEN 0.00 THEN 'N' ELSE 'Y' END AS PartialParticipationFlag
			,C.FlatCommissionPercent/100 as Commission_Rate
			,CAST ( L.MinimumPremium * ISNULL( cast (L.MinPremLayerPercent as decimal(18,5) ), P.[LayerPercentage]) /100 AS  decimal(18,2)) AS minpremceded_premium
			,accounting_period_date =@AccountingPeriod_Date 
			,0.00, 0.00, 0.00, 0.00, 0.00
			--INTO #temp_layer
			FROM CTE_Layer  L
			JOIN CTE_Percentage P 	  ON L.[ContractLayerUID] = P.[ContractLayerUID] and P.RowNumb=1 
			LEFT OUTER JOIN CTE_Commission C 	  ON L.[ContractLayerUID] = C.[ContractLayerUID] and C.RowNumb=1 
			where  L.RowNumb = 1 AND L.MinimumPremium is not NULL 
			and L.ContractExpDate >= '2021-01-01' -- cut off date 
				
						
			/*collect actual ceded premium*/
			;
			WITH CTE AS
			(SELECT V.[ContractLayerUID], cededprem = sum([TransactionAmount])
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX] V
			JOIN #temp_layer ON #temp_layer.[ContractLayerUID] = V.[ContractLayerUID]
			WHERE  CededTransactionCode in ('WP','EPR')
			and  [InRiskOriginCode]  <> 'CEDE-C'
			AND AffiliateBookingPeriodStartDate <= @AccountingPeriod_Date
			group BY V.[ContractLayerUID]
			)

			UPDATE #temp_layer
			SET Premium_Actual = CTE.cededprem
			FROM CTE
			WHERE  #temp_layer.[ContractLayerUID] = CTE.[ContractLayerUID]


			/* Minimum Commissions processing*/
			--Remove Comissions set up in Procede for '20 GBL GC-HC','20 GBL GC-HC CRC' - they are WTX
			UPDATE #temp_layer
			SET Commission_Rate = NULL
			where ContractCode IN ('20 GBL GC-HC','20 GBL GC-HC CRC')
			
			;
			WITH CTE AS
			(SELECT V.[ContractLayerUID], Commission = sum([TransactionAmount])
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX] V
			JOIN #temp_layer ON #temp_layer.[ContractLayerUID] = V.[ContractLayerUID]
			WHERE  CededTransactionCode ='COM'
			and  [InRiskOriginCode]  <> 'CEDE-C'
			AND AffiliateBookingPeriodStartDate <= @AccountingPeriod_Date
			group BY V.[ContractLayerUID]
			)

			UPDATE #temp_layer
			SET Commissions_Actual = CTE.Commission
			FROM CTE
			WHERE  #temp_layer.[ContractLayerUID] = CTE.[ContractLayerUID]
			and Commission_Rate is not null

			--select * from #temp_layer
			UPDATE #temp_layer
			SET minpremceded_commissions = minpremceded_premium*Commission_Rate 
			where Commission_Rate is not null
				
			/*Removed layers that hit the minimum premium*/
			DELETE 
			FROM #temp_layer 
			WHERE Premium_Actual >= minpremceded_premium

							
			/*Ceded Net Adjustments - NET Premium and Commissions*/
			UPDATE #temp_layer
			Set Min_Comm_Adj = minpremceded_commissions - Commissions_Actual
			where Commission_Rate is not null
			--Net premium 
			UPDATE #temp_layer
			Set Min_Prem_Adj = minpremceded_premium - Premium_Actual --- Min_Comm_Adj

			--By Layer 
			INSERT INTO [src_procede_db].[dbo].V_Procede_RI_Layer_MinCededPrem
			SELECT * FROM #temp_layer
			
			
			
			/* PART 2  - BY  PARTICIPATION*/
			--get most recent Participation and their share of the Minimum Ceded Premium
			;
			With CTE as
			( SELECT
				ROW_NUMBER() OVER (PARTITION BY ContractLayerUID, DN_OrganizationUID
				ORDER BY ContractLayerUID, DN_OrganizationUID, [EffectiveDate] Desc) as RowNumb
				,*
			  FROM [src_procede_db].[dbo].[V_Procede_RI_Participation]
			)
	
			SELECT Part.* ,  V.Min_Prem_Adj	, V.Min_Comm_Adj, V.PartialParticipationFlag, V.ContractExpDate, [PremiumRatePercent]
			, cast(Min_Prem_Adj * Part.ParticipationSharePercent/Part.LayerPercentage as decimal(18,2)) as Premium_Amount 
			, cast(Min_Comm_Adj * Part.ParticipationSharePercent/Part.LayerPercentage as decimal(18,2)) as Commission_Amount
			INTO  #temp_participation
			FROM [src_procede_db].[dbo].[V_Procede_RI_Participation] Part
			JOIN  CTE P 	  ON Part.[ContractLayerUID] = P.[ContractLayerUID]  
			and Part.[EffectiveDate]  = P.[EffectiveDate] 
			and Part.DN_OrganizationUID  = P.DN_OrganizationUID
			and P.RowNumb=1
			JOIN #temp_layer V
			ON V.[ContractLayerUID] = P.[ContractLayerUID] 
			WHERE Part.ContractLayerOrgTypeCode<> 'BRKR'
						

			--Remove Not participating Reinsurers from contracts with partial participation in the program
			;
			WITH CTE AS
			(SELECT #temp_layer.[ContractLayerUID]
			FROM #temp_layer 
			WHERE PartialParticipationFlag= 'Y'
			)

			DELETE  FROM #temp_participation 
			where [ContractLayerUID] IN (SELECT [ContractLayerUID] FROM CTE) 
			AND MinCedPremParticipant ='N'
					
	
			SELECT * 
			INTO #Adj_Work
			FROM [src_procede_db].[dbo].V_Procede_RI_Premium_TRX_MinCededPrem
			WHERE 1=2

		
			Select @AccountingPeriod_EndDate =  DateAdd(ss, -1, Dateadd(dd,1 ,Convert( datetime, EOMONTH(@AccountingPeriod_Date))))
			

			INSERT INTO #Adj_Work		
			 SELECT  #temp_participation.[ContractLayerParticipantUID]
				 ,[CededTransactionCode] = CASE   WHEN #temp_participation.ContractExpDate < DATEADD(m,-6,@AccountingPeriod_Date) THEN 'PCMINNETPRMEXP' ELSE 'PCMINNETPRM' END
				  --,[CededTransactionCode] = CASE   WHEN #temp_participation.ContractExpDate < DATEADD(m,-6,'2019-09-01 00:00:00.000') THEN 'PCMINNETPRMEXP' ELSE 'PCMINNETPRM' END
				  ,ISNULL(#temp_participation.Premium_Amount, 0.00) as [TransactionAmount]
				  ,0.00 [OpenBalanceAmount]
				  ,Convert([numeric](8, 0),	Convert( Varchar(4),YEAR(GetDate()) )+  Right('0' + Convert(Varchar(2),MONTH(GetDate()) ),2) + +  Right('0' + Convert(Varchar(2),Day(GetDate()) ),2) 	)	 [CededTransactionSubHdrUID] --
				  ,GetDate() [DueDate]
				  ,0.00000 [ForeignExchangeRate]
				  ,@AccountingPeriod_Date [AccountingPeriodStartDate]
				  ,@AccountingPeriod_EndDate [AccountingPeriodEndDate]
				  ,GetDate() [ProcessingDate]
				  ,@AccountingPeriod_Date [AffiliateBookingPeriodStartDate]
				  ,@AccountingPeriod_EndDate [AffiliateBookingPeriodEndDate]
				  ,'USD' [CurrencyCode]
				  ,[ContractLayerUID]
				  , 0 [InwardRiskUID]
				  ,[ContractUID]
				  ,[ContractLayerNumber]
				  ,[ContractCode]
				  ,[ContractName]
				  ,1900 [UnderwritingYear]
				  ,[ContractTypeCode]
				  ,'-9999' [InwardRiskID]
				  ,[EffectiveDate]
				  ,[ExpirationDate]
				  ,1900 [InwardRiskUWYear]
				  ,'PROCED' [SourceCode]
				  ,'PROCED'[InRiskOriginCode]
				  ,'-9999' [InsuredCompanyCode]
				  ,#temp_participation.OrganizationCode
				 -- ,[OrganizationCode_Part]
				  ,[OrganizationCode_Brk] = CASE ParentOrganizationCode WHEN OrganizationCode THEN '-9999' ELSE ParentOrganizationCode END
				  ,ISNULL(#temp_participation.[ParticipationSharePercent], 0.00)
				  ,'-9999'[CompanyCode]
				  ,'-9999'[GeoLocationOfRisk]
				  ,'-9999'[ProductLineCode]
				  ,'-9999'[CoverageLineCode]
				  ,'-9999'[CoverageSubLineCode]
				  ,NULL [LastBillDate]
				  ,NULL [FirstBilledDate]
				  ,ISNULL(#temp_participation.[LayerPercentage], 0.00)
				  --,#temp_participation.[LayerPercentage]
				  ,ISNULL([PremiumRatePercent], 0.00)
				  --,[PremiumRatePercent]
				  ,0 [DARWIN_TRX_ID]
				  ,[ContractLayerCode]
				  ,'' [UserAttachment8]
				  ,''[UserAttachment9]
				  ,0 [TransactionID]
				  ,'USD'[UserAttachment10]
				  ,'PROCEDE' [AUDIT_NBR]
				  ,'' [SpecialProcessingCode]
				--  INTO #Adj_Work
				FROM  #temp_participation 
				UNION 
			--Commissions
				SELECT  #temp_participation.[ContractLayerParticipantUID]
				  ,[CededTransactionCode] = CASE   WHEN #temp_participation.ContractExpDate < DATEADD(m,-6,@AccountingPeriod_Date) THEN 'PCMINNETCOMEXP' ELSE 'PCMINNETCOM' END
				 -- ,[CededTransactionCode] = CASE   WHEN #temp_participation.ContractExpDate < DATEADD(m,-6,'2019-09-01 00:00:00.000') THEN 'PCMINNETCOMEXP' ELSE 'PCMINNETCOM' END
				  ,ISNULL(#temp_participation.Commission_Amount, 0.00) as [TransactionAmount]
				  --,#temp_participation.Commission_Amount as [TransactionAmount]
				  ,0.00 [OpenBalanceAmount]
				  ,Convert([numeric](8, 0),	Convert( Varchar(4),YEAR(GetDate()) )+  Right('0' + Convert(Varchar(2),MONTH(GetDate()) ),2) + +  Right('0' + Convert(Varchar(2),Day(GetDate()) ),2) 	)	 [CededTransactionSubHdrUID] --
				  ,GetDate() [DueDate]
				  ,0.00000 [ForeignExchangeRate]
				  ,@AccountingPeriod_Date [AccountingPeriodStartDate]
				  ,@AccountingPeriod_EndDate [AccountingPeriodEndDate]
				  ,GetDate() [ProcessingDate]
				  ,@AccountingPeriod_Date [AffiliateBookingPeriodStartDate]
				  ,@AccountingPeriod_EndDate [AffiliateBookingPeriodEndDate]
				  ,'USD' [CurrencyCode]
				  ,[ContractLayerUID]
				  , 0 [InwardRiskUID]
				  ,[ContractUID]
				  ,[ContractLayerNumber]
				  ,[ContractCode]
				  ,[ContractName]
				  ,1900 [UnderwritingYear]
				  ,[ContractTypeCode]
				  ,'-9999' [InwardRiskID]
				  ,[EffectiveDate]
				  ,[ExpirationDate]
				  ,1900 [InwardRiskUWYear]
				  ,'PROCED' [SourceCode]
				  ,'PROCED'[InRiskOriginCode]
				  ,'-9999' [InsuredCompanyCode]
				  ,OrganizationCode_Part = #temp_participation.OrganizationCode
				  ,[OrganizationCode_Brk] = CASE ParentOrganizationCode WHEN OrganizationCode THEN '-9999' ELSE ParentOrganizationCode END
				  ,ISNULL(#temp_participation.[ParticipationSharePercent], 0.00)
				  --,#temp_participation.[ParticipationSharePercent]
				  ,'-9999'[CompanyCode]
				  ,'-9999'[GeoLocationOfRisk]
				  ,'-9999'[ProductLineCode]
				  ,'-9999'[CoverageLineCode]
				  ,'-9999'[CoverageSubLineCode]
				  ,NULL [LastBillDate]
				  ,NULL [FirstBilledDate]
				  ,ISNULL(#temp_participation.[LayerPercentage], 0.00)
				  --,#temp_participation.[LayerPercentage]
				  ,ISNULL([PremiumRatePercent], 0.00)
				 -- ,[PremiumRatePercent]
				  ,0 [DARWIN_TRX_ID]
				  ,[ContractLayerCode]
				  ,'' [UserAttachment8]
				  ,''[UserAttachment9]
				  ,0 [TransactionID]
				  ,'USD'[UserAttachment10]
				  ,'PROCEDE' [AUDIT_NBR]
				  ,'' [SpecialProcessingCode]
				FROM  #temp_participation 
				WHERE Min_Comm_Adj <> 0.00
				
				  
				  --Contract Currency
				  UPDATE #Adj_Work
				  SET [CurrencyCode] = ContractBaseCurrency,
					[UserAttachment10] =  ContractBaseCurrency
				  FROM #temp_layer 
				  JOIN #Adj_Work ON #Adj_Work.[ContractLayerUID] = #temp_layer.[ContractLayerUID]

				
				--FX Rate for the current  month
				SELECT @AccountingPeriod_str = Convert( Varchar(4),YEAR(@AccountingPeriod_Date) )+ '/'+ Right('0' + Convert(Varchar(2),MONTH(@AccountingPeriod_Date) ),2)
				UPDATE TRX
				SET  [ForeignExchangeRate] =  Convert(Numeric(18,5),Round(1/ExchangeRate,5))
				FROM #Adj_Work TRX
                Left outer join EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES fxrate 
                     ON fxrate.ISOCode = TRX.[CurrencyCode] COLLATE Latin1_General_CI_AI
     					WHERE    fxrate.JoinMonth = @AccountingPeriod_str
					--	WHERE    fxrate.JoinMonth = '2019/09' and TRX.[CurrencyCode] <>'USD'
				
				 UPDATE #Adj_Work
				 SET  [ForeignExchangeRate] =  1 
				 WHERE [ForeignExchangeRate] = 0
								
				 UPDATE  #Adj_Work 
				 SET  [AUDIT_NBR]=
				 'PR-MINPRM-' + 	Convert(Varchar(9),CededTransactionSubHdrUID) + '-' +
					Convert(Varchar(9),ContractLayerParticipantUID ) + '-' +
					Convert(Varchar(20),CededTransactionCode)  

				
				---Final Product 
					INSERT INTO [src_procede_db].[dbo].V_Procede_RI_Premium_TRX_MinCededPrem
					SELECT * FROM #Adj_Work
		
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

			SET @vs_user_message = 'Error: usp_Generate_Procede_Minimum_Ceded_Premium between '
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


