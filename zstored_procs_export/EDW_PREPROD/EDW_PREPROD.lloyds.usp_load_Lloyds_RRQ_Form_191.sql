-- Database: EDW_PREPROD
-- Schema: lloyds
-- Procedure: usp_load_Lloyds_RRQ_Form_191


		

CREATE   PROC [lloyds].[usp_load_Lloyds_RRQ_Form_191]
	(
		@AsAtPeriodDate DATETIME = NULL
	)
AS

/**********************************************************************************
**     Name:    SSIS.usp_load_Lloyds_RRQ_Form_191.sql
**     Desc:    Build Lloyds_RRQ_Form_191.
**     Tables:  
**	 	   
**		   EDW_PREPROD.lloyds.Lloyds_RRQ_Form_191
**
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		2025-01-16	Maxwell Hill	Initial Version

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
    SET @v_process_name = OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 	

		DECLARE @dteQuarterEnd DATETIME = '2010-03-31',  --This is the inception of the Lloyds Syndicate
				@dteReportPeriodDate DATETIME = ISNULL(@AsAtPeriodDate, GETDATE()), --Default to run up to current quarter if not specified
				@periodEnd CHAR(8)
		DECLARE @tblPeriodEnds TABLE (AsAtDateID INT, PeriodEnd INT, DatePeriodEnd DATETIME)

		--We need to produce an ITD position for every quarter since syndicate inception. Tried Windowed approach but we need to force results even when there aqr eno transactions in the quarter
		WHILE @dteQuarterEnd < @dteReportPeriodDate
		BEGIN
			SET @periodEnd = CONVERT(CHAR(8), @dteQuarterEnd, 112)

			INSERT INTO @tblPeriodEnds (AsAtDateID, PeriodEnd, DatePeriodEnd) VALUES (CONVERT(INT, @periodEnd), CONVERT(INT, SUBSTRING(@periodEnd, 1, 6)), @dteQuarterEnd)

			SET @dteQuarterEnd = EOMONTH(DATEADD(quarter, 1, @dteQuarterEnd))
		END

		TRUNCATE TABLE [lloyds].[Lloyds_RRQ_Form_191]
		
		INSERT INTO [lloyds].[Lloyds_RRQ_Form_191]
           (
				[InsertDatetime]
			   ,[AsAtDateID]
			   ,[PureYearOfAccount]
			   ,[ReportingYearOfAccount]
			   ,[LOBCode]
			   ,[SyndicateReservingClassOfBusiness]
			   ,[RiskCode]
			   ,[SectionReference]
			   ,[OriginalCCY]
			   ,[Broker]
			   ,[FILCode4]
			   ,[TrustFund]
			   ,[CarveOutRITCFlag]
			   ,[GrossPremiumsSigned]
			   ,[GrossSignedAcquisitionCosts]
			   ,[GrossClaimsPaidIncludingALAE]
			   ,[GrossAmountClaimsOutstandingReportedClaims]
			   ,[ExceptionReason]
			   )
    
		SELECT 	@v_process_start_datetime [InsertDatetime],
				[AsAtDateID],
				[PureYearOfAccount],
				[ReportingYearOfAccount],
				[LOBCode],
				[SyndicateReservingClassOfBusiness],
				[RiskCode],
		
				[SectionReference],
				[OriginalCCY],
				[Broker],
				[FILCode4],
				[TrustFund],
		
				'N' [CarveOutRITCFlag],
				SUM(ROUND([GrossPremiumsSigned] * CASE WHEN cur.[Code] = 'GBP' THEN 1.0 WHEN cur.[Code] = cur.[Material Currency_Code] THEN (1.0 / lmbroe.[Period End]) ELSE Spot.[ExchangeRate] END, 2)) [GrossPremiumsSigned],
				SUM(ROUND([GrossSignedAcquisitionCosts] * CASE WHEN cur.[Code] = 'GBP' THEN 1.0 WHEN cur.[Code] = cur.[Material Currency_Code] THEN (1.0 / lmbroe.[Period End]) ELSE Spot.[ExchangeRate] END, 2)) [GrossSignedAcquisitionCosts],
				SUM(ROUND([GrossClaimsPaidIncludingALAE] * CASE WHEN cur.[Code] = 'GBP' THEN 1.0 WHEN cur.[Code] = cur.[Material Currency_Code] THEN (1.0 / lmbroe.[Period End]) ELSE Spot.[ExchangeRate] END, 2)) [GrossClaimsPaidIncludingALAE],
				SUM(ROUND([GrossAmountClaimsOutstandingReportedClaims] * CASE WHEN cur.[Code] = 'GBP' THEN 1.0 WHEN cur.[Code] = cur.[Material Currency_Code] THEN (1.0 / lmbroe.[Period End]) ELSE Spot.[ExchangeRate] END, 2)) [GrossAmountClaimsOutstandingReportedClaims],
				COALESCE(combined.[ExceptionReason],
						CASE WHEN [PureYearOfAccount] > ([AsAtDateID] / 10000) THEN 'Pure Year of Account > As At Date' END,
						CASE WHEN [PureYearOfAccount] = '' THEN 'Blank Year of Account' END,
						CASE WHEN [SyndicateReservingClassOfBusiness] = '' THEN 'Blank Syndicate Reserving Class Of Business' END,
						CASE WHEN [LOBCode] = '' THEN 'Blank Lloyds LOB Code' END,
						CASE WHEN [PureYearOfAccount] NOT BETWEEN lrc.[First Year of Account] AND lrc.[Last Year of Account] THEN 'Risk Code Not Valid For YOA' END,
						CASE WHEN [RiskCode] = '' THEN 'Blank Risk Code' END,
						CASE WHEN CASE WHEN cur.[Code] = 'GBP' THEN 1.0 WHEN cur.[Code] = cur.[Material Currency_Code] THEN (1.0 / lmbroe.[Period End]) ELSE Spot.[ExchangeRate] END IS NULL THEN 'Exchange Rate Not Found' END,
						'') [ExceptionReason]
		FROM
		(
			SELECT	pe.[AsAtDateID],
					lls.[YearOfAccount] [PureYearOfAccount],
					CASE WHEN [YearOfAccount] < CONVERT(INT, LEFT(@periodend, 4))-2 THEN CONVERT(INT, LEFT(@periodend, 4))-2 ELSE [YearOfAccount] END [ReportingYearOfAccount],
					ISNULL(lls.[Lloyds_LOB_Code], '') [LOBCode],
					ISNULL(lls.[Actuarial_LOB], '') [SyndicateReservingClassOfBusiness], 
					ISNULL(RTRIM(lls.[RCC]), '') [RiskCode],			
					ISNULL(lls.[SectionReference], '') [SectionReference], 
					ISNULL(lls.[OriginalCCY], '') [OriginalCCY],
					ISNULL(lls.[Broker], '') [Broker],
					ISNULL(lls.[FILCode4], '') [FILCode4],
					ISNULL(lls.[TrustFund], '') [TrustFund],
					NULL [ExceptionReason],--can add any Signings specific rules for exceptions here
					SUM(CASE WHEN [CategoryCode] in ('ADDITNL PREMIUM','PREMIUM','RETURN PREMIUM') THEN ((lls.[AmountSyndNet] / (1 - (ISNULL(NULLIF([Discount], 99.9999999), 0) / 100))) * [ROE] ) ELSE 0 END) [GrossPremiumsSigned],
					-SUM(CASE WHEN [CategoryCode] in ('ADDITNL PREMIUM','PREMIUM','RETURN PREMIUM') THEN ((lls.[AmountSyndNet] * ((1 / (1 - (ISNULL(NULLIF([Discount], 99.9999999), 0) / 100))) - 1)) * [ROE] ) ELSE 0 END) [GrossSignedAcquisitionCosts],
					SUM(CASE WHEN [CategoryCode] in ('CLAIM','REFUND OF CLAIM')  THEN ((lls.[AmountSyndNet] / (1 - (ISNULL(NULLIF([Discount], 99.9999999), 0) / 100))) * [ROE] ) ELSE 0 END) [GrossClaimsPaidIncludingALAE],
					0 [GrossAmountClaimsOutstandingReportedClaims]
			FROM	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_SIGNINGS] lls
			CROSS APPLY @tblPeriodEnds pe

			WHERE	[delinked] <> 'Y'
			AND		[CategoryCode] IN ('ADDITNL PREMIUM','PREMIUM','RETURN PREMIUM','CLAIM','REFUND OF CLAIM')--,'SYND RI PREMIUM')

			AND ( [ProcessMonth] <= pe.[PeriodEnd] AND isnull([SettlementDueDate], '1800-01-01') <= pe.[datePeriodEnd])  
	
			/*quarterly movement for V3 report comparison
			(
				( processmonth BETWEEN @periodstart AND @periodend AND isnull(SettlementDueDate, '1800-01-01') <= @datePeriodEnd)  
			OR	(processmonth < @periodstart AND SettlementDueDate BETWEEN @datePeriodStart AND @datePeriodEnd)
			)*/
			GROUP BY 
					pe.[AsAtDateID],
					lls.[YearOfAccount],
					ISNULL(lls.[Lloyds_LOB_Code], ''),
					ISNULL(lls.[Actuarial_LOB], ''), 
					ISNULL(RTRIM(lls.[RCC]), ''),			
					ISNULL(lls.[SectionReference], ''), 
					ISNULL(lls.[OriginalCCY], ''),
					ISNULL(lls.[Broker], ''),
					ISNULL(lls.[FILCode4], ''),
					ISNULL(lls.[TrustFund], '')
			UNION ALL

			SELECT	pe.AsAtDateID,
					llc.[YearOfAccount] [PureYearOfAccount],
					CASE WHEN [YearOfAccount] < CONVERT(INT, LEFT(@periodend, 4))-2 THEN CONVERT(INT, LEFT(@periodend, 4))-2 ELSE [YearOfAccount] END [ReportingYearOfAccount],
					ISNULL(llc.[Lloyds_LOB_Code], '') [LOBCode],
					ISNULL(llc.[Actuarial_LOB], '') [SyndicateReservingClassOfBusiness], 
					ISNULL(RTRIM(llc.[RCC]), '') [RiskCode],
					ISNULL(llc.[SectionReference], '') COLLATE DATABASE_DEFAULT [SectionReference], 
					ISNULL(llc.[OriginalCCY], '') COLLATE DATABASE_DEFAULT [OriginalCCY], 
					ISNULL(llc.[Broker], '') COLLATE DATABASE_DEFAULT [Broker],
					ISNULL(llc.[FIL4], '') COLLATE DATABASE_DEFAULT [FILCode4],
					ISNULL(llc.[TrustFund], '') COLLATE DATABASE_DEFAULT [TrustFund],
					NULL [ExceptionReason], --can add any OSLR specific rules for exceptions here
					0 [GrossPremiumsSigned],
					0 [GrossSignedAcquisitionCosts],
					0 [GrossClaimsPaidIncludingALAE],
					-SUM([OCSyndicateOutstanding])  [GrossAmountClaimsOutstandingReportedClaims]

			FROM	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_CLAIM] llc
			CROSS APPLY @tblPeriodEnds pe
			WHERE	llc.[acc_period] <= pe.[datePeriodEnd]
			
			GROUP BY 
					pe.AsAtDateID,
					llc.[YearOfAccount],
					ISNULL(llc.[Lloyds_LOB_Code], ''),
					ISNULL(llc.[Actuarial_LOB], ''), 
					ISNULL(RTRIM(llc.[RCC]), '') ,
					ISNULL(llc.[SectionReference], '') COLLATE DATABASE_DEFAULT, 
					ISNULL(llc.[OriginalCCY], '') COLLATE DATABASE_DEFAULT, 
					ISNULL(llc.[Broker], '') COLLATE DATABASE_DEFAULT,
					ISNULL(llc.[FIL4], '') COLLATE DATABASE_DEFAULT,
					ISNULL(llc.[TrustFund], '')
		) combined
		LEFT JOIN
			(
				SELECT 
						Roe.[ISOCode],
						Roe.[ExchangeRateDate],
						CONVERT(DECIMAL(18,9), (Roe.[ExchangeRate] / Gbp.[ExchangeRate])) [ExchangeRate]
				FROM [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe
				JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Gbp ON Gbp.[ISOCode] = 'GBP' AND Gbp.[ExchangeRateDate] = Roe.[ExchangeRateDate]
				WHERE Roe.[ExchangeRateDate] = SUBSTRING(@periodend, 1, 4) + '/' + SUBSTRING(@periodend, 5, 2)
			) Spot ON spot.[ISOCode] = combined.[OriginalCCY] 
		LEFT JOIN [MDS].[mdm].[Currency] cur ON cur.[Code] COLLATE DATABASE_DEFAULT = [combined].[OriginalCcy]
		LEFT JOIN [MDS].[mdm].[Lloyds_Market_Bulletin_Rates_Of_Exchange] lmbroe ON cur.[ID] = lmbroe.[Currency_ID] AND lmbroe.[Quarter] = CONVERT(INT, SUBSTRING(@periodEnd, 1, 6))
		LEFT JOIN [MDS].[mdm].[Lloyds_Risk_Code] lrc ON lrc.[Code] COLLATE DATABASE_DEFAULT = combined.[RiskCode]

		
		GROUP BY 
				[AsAtDateID],
				[PureYearOfAccount],
				[ReportingYearOfAccount],
				[LOBCode],
				[SyndicateReservingClassOfBusiness],
				[RiskCode]
				,
				[SectionReference], 
				[OriginalCCY],
				[Broker],
				[FILCode4],
				[TrustFund],

				cur.[Code],
				cur.[Material Currency_Code],
				lrc.[First Year of Account],
				lrc.[Last Year of Account],
				[ExceptionReason],
				Spot.[ExchangeRate],
				lmbroe.[Period End]
		
		HAVING  
				SUM([GrossPremiumsSigned]) <> 0
			OR	SUM([GrossSignedAcquisitionCosts]) <> 0
			OR	SUM([GrossClaimsPaidIncludingALAE]) <> 0
			OR	SUM([GrossAmountClaimsOutstandingReportedClaims]) <> 0


	
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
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


