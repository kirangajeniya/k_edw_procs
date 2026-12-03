-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_Genius_Earnings_Data_debug



CREATE Procedure [Procede].[usp_Get_Genius_Earnings_Data_debug]
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: [usp_Get_Genius_Earning_Data]
* Description: Gets the UnEarned Premium 
* Input Parameters:	None
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.[usp_Get_Genius_Earning_Data] @AsAtDate = 201001
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/06/16	MAS					1.00			Initial Script
* 07/13/16  Masha Shtaveman     1.01			Add SWSBDA to the list of included profit centers for NA QS
* 07/21/16  Masha Shtaveman		1.02            Add [Inward_Risk_Limit_Amount]
* 08/03/17 MAS					1.03			All P1 and IM UPR will stop after 5/1/2017 - Inward Risk Effective date filter added
* 11/15/2017 MAS				2.01			2017 Global Market's Property XOL Renewal
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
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
	--Declare Variables
	Declare @AsAtDateDt DateTime
	Declare @PrevDate Int
	Declare @AsAtDatestr Varchar(8)
	Declare @Acc_Date_Str Varchar(8)
	Declare @Acc_Date_Dt DateTime
	Declare @Acc_Date DateTime
	Declare @Acc_Date_Filter Varchar(6)
	Declare @AsAtDate Int

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	--use Earning Control Table to get current booking period
	--same logic used to pick up allocations
	;
	With CTE as
		( SELECT [BookingPeriod],
			[AccountingPeriodStartDate],
			[AccountingPeriodEndDate],
			ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
		FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
		 )
	SELECT @AsAtDate = Convert([numeric](8, 0),	Convert(Varchar(4),YEAR(DateAdd( dd , 1, [AccountingPeriodEndDate]))) +  Right('0' + Convert(Varchar(2),MONTH(DateAdd( dd , 1, [AccountingPeriodEndDate]))),2)	)	
	FROM CTE WHERE RowNumb=1

BEGIN TRY
	BEGIN TRANSACTION
			SELECT --top 10
				Convert( Varchar(30),[TransactionInsurerCode]) Inward_Risk_Corp_ID
				,Convert(Varchar(24),[Policy Number]) As Inward_Risk_ID
				,Convert(Numeric(4,0),Year([Inception Date])) Inward_Risk_UW_Year
				,Convert(Numeric(8,0),Convert(Varchar(15),[Inception Date],112)) Inward_Risk_EffectiveDate				
				,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
					When Year([Expiry Date]) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),[Expiry Date],112),5,4))
					Else Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112))
				End) Inward_Risk_ExpDate
				,Convert(Varchar(50),EP.[Product Department Code]) Product_Line_Code 
				,Convert(Varchar(50),isNull(RTrim(EP.[LOB_CD]),'NOMAP')) Coverage_Line_Code
				,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
				,Convert(varchar(10),[OriginalCurrencyCode]) Currency_Code
				,Convert(varchar(50),MPD.RISK_LOC_ST_NAME) Risk_Location_State_Nane
				,Convert(varchar(50),'-999') Risk_Location_State
				,Convert(varchar(30),CASE WHEN [RiskLocationStateCode] ='Not classified at this level' THEN '-9999' Else [RiskLocationStateCode] END ) Risk_Location_State_Code
				,Convert(varchar(50),UPPER([Assured State])) ASSRD_ST	
				,Convert(Varchar(10), 'GENIUS') Transaction_Source
				,sum([Earned Premium (USD)]) Amount
				,Convert([numeric](8, 0),Replace([AccountingPeriod],'/','')) AccountingPeriod
				,Convert(Varchar(100),RTRIM(EP.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
				,Convert(Varchar(100),RTRIM(CASE WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(EP.REINSDESIGNATIONCODE2,' ','') ELSE EP.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
				,Convert(Varchar(30),[TransactionBranchCode]) EDW_Profit_Center_Code
				,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) as UDF_15_Master_Indicator		
				,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y'  Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then [TransactionBranchCode] Collate Latin1_General_CI_AI 
										When ATP.MasterAffiliateFlag = 'A'  Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S'  Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								[TransactionBranchCode]
							END) as EDW_Affiliate_Branch
						,
					Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
					Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator,
					--for Genius Load ORIGN_BRKR_CD into Transaction ID field to pass into Procede
					Convert(Varchar(10), 'U-'+ RIGHT([PolicySectionDetailCode],4)) PolicySectionDetail	
					, [Max Occurrence Limit (USD)]		Inward_Risk_Limit_Amount							
					FROM  [EARNINGS].[dbo].[tbl_ep_gp] EP
						LEFT OUTER JOIN   EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
						ON PSD.PLCY_SECT_DET_CD = EP.PolicySectionDetailCode Collate Latin1_General_CI_AI
						LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						ON  PSD.BE_ID = MPD.PLCY_SECT_DET AND  MPD.mstr_plcy_cd_3 = 'Not classified at this level'
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
						ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD 
				
				--		--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
											
				---Where Replace(AccountingPeriod,'/','') <= @AsAtDate
				Where Replace(AccountingPeriod,'/','') = @AsAtDate
				----	Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) < @AsAtDate
					
					And isNull([Earned Premium (USD)],0) != 0
					AND [PolicySource]='GENIUS'
				--Inward_Risk_Expiration_Date
				     AND Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112)) >'20160131'
					---and Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
					---When Year([Expiry Date]) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),[Expiry Date],112),5,4))
					---Else Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112))	End  >'20160131'
				--	--[Product_Line]
					AND EP.[Product Department Code]= 'P1' 
				--	--[Coverage_Line]
					and    isNull(RTrim(EP.[LOB_CD]),'NOMAP')IN ('GEN', 'INT')
				--	--Profit_Center_Code 
					and [TransactionBranchCode] IN 
					 ('BDA',
					'ATLANTA',
					'BERMUDA',
					'BOSTON',
					'CHICAGO',
					'DALLAS',
					'FARMGTN',
					'NEWYORK',
					'SANFRAN',
					'SOCAL',
					'PHILA',
					'MIAMI',
					'TORONTO',
					'SWSBDA')
					--REINSDESIGNATIONCODE1
					AND 	isNull(RTrim(EP.REINSDESIGNATIONCODE1),'NULL') NOT IN ( 'RD104', 'RD105')
					AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112))  <'20170501' --Inward_Risk_Effective_Date

				Group by
				Convert( Varchar(30),[TransactionInsurerCode]) 
				,Convert(Varchar(24),[Policy Number]) 
				,Convert(Numeric(4,0),Year([Inception Date])) 
				,Convert(Numeric(8,0),Convert(Varchar(15),[Inception Date],112)) 				
				,Convert(Varchar(8),Case 
					When Year([Expiry Date]) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),[Expiry Date],112),5,4))
					Else Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112))
				End) 
				,Convert(Varchar(50),EP.[Product Department Code])  
				,Convert(Varchar(50),isNull(RTrim(EP.[LOB_CD]),'NOMAP')) 
				,Convert(varchar(10),[OriginalCurrencyCode]) 
				,Convert(varchar(50),MPD.RISK_LOC_ST_NAME) 
				,Convert(varchar(30),CASE WHEN [RiskLocationStateCode] ='Not classified at this level' THEN '-9999' Else [RiskLocationStateCode] END ) 
				,Convert(varchar(50),UPPER([Assured State])) 	
				,Convert([numeric](8, 0),Replace([AccountingPeriod],'/','')) 
				,Convert(Varchar(100),RTRIM(EP.REINSDESIGNATIONCODE1)) 
				,Convert(Varchar(100),RTRIM(CASE WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(EP.REINSDESIGNATIONCODE2,' ','') ELSE EP.REINSDESIGNATIONCODE2 END)) 
				,Convert(Varchar(30),[TransactionBranchCode]) 
				,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) 	
						,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y'  Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then [TransactionBranchCode] Collate Latin1_General_CI_AI 
										When ATP.MasterAffiliateFlag = 'A'  Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S'  Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								[TransactionBranchCode]
							END) 
						,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) ,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)),
							Convert(Varchar(10), 'U-'+ RIGHT([PolicySectionDetailCode],4))
							, [Max Occurrence Limit (USD)]	
		
		--2017 Global Market's Property XOL Renewal					
		UNION

		SELECT 
				Convert( Varchar(30),[TransactionInsurerCode]) Inward_Risk_Corp_ID
				,Convert(Varchar(24),[Policy Number]) As Inward_Risk_ID
				,Convert(Numeric(4,0),Year([Inception Date])) Inward_Risk_UW_Year
				,Convert(Numeric(8,0),Convert(Varchar(15),[Inception Date],112)) Inward_Risk_EffectiveDate				
				,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
					When Year([Expiry Date]) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),[Expiry Date],112),5,4))
					Else Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112))
				End) Inward_Risk_ExpDate
				,Convert(Varchar(50),EP.[Product Department Code]) Product_Line_Code 
				,Convert(Varchar(50),isNull(RTrim(EP.[LOB_CD]),'NOMAP')) Coverage_Line_Code
				,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
				,Convert(varchar(10),[OriginalCurrencyCode]) Currency_Code
				,Convert(varchar(50),MPD.RISK_LOC_ST_NAME) Risk_Location_State_Nane
				,Convert(varchar(50),'-999') Risk_Location_State
				,Convert(varchar(30),CASE WHEN [RiskLocationStateCode] ='Not classified at this level' THEN '-9999' Else [RiskLocationStateCode] END ) Risk_Location_State_Code
				,Convert(varchar(50),UPPER([Assured State])) ASSRD_ST	
				,Convert(Varchar(10), UPPER([PolicySource])) Transaction_Source
				,sum([Earned Premium (Original)]) Amount
				,Convert([numeric](8, 0),Replace([AccountingPeriod],'/','')) AccountingPeriod
				,Convert(Varchar(100),RTRIM(EP.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
				,Convert(Varchar(100),RTRIM(CASE WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(EP.REINSDESIGNATIONCODE2,' ','') ELSE EP.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
				,Convert(Varchar(30),[TransactionBranchCode]) EDW_Profit_Center_Code
				,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) as UDF_15_Master_Indicator		
				,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y'  Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then [TransactionBranchCode] Collate Latin1_General_CI_AI 
										When ATP.MasterAffiliateFlag = 'A'  Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S'  Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								[TransactionBranchCode]
							END) as EDW_Affiliate_Branch
						,
					Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
					Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator,
					--for Genius Load ORIGN_BRKR_CD into Transaction ID field to pass into Procede
					Convert(Varchar(10), 'U-'+ RIGHT([PolicySectionDetailCode],4)) PolicySectionDetail	
					, [Max Occurrence Limit (USD)]		Inward_Risk_Limit_Amount							
					FROM  [EARNINGS].[dbo].[tbl_ep_gp] EP
						LEFT OUTER JOIN   EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
						ON PSD.PLCY_SECT_DET_CD = EP.PolicySectionDetailCode Collate Latin1_General_CI_AI
						LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						ON  PSD.BE_ID = MPD.PLCY_SECT_DET AND  MPD.mstr_plcy_cd_3 = 'Not classified at this level'
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
						ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD 
				
				--		--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join [DM_DataStandard].[Procede].[BranchMap] BM
							ON   BM.BranchCode collate database_default = [TransactionBranchCode]								
				
				---Where Replace(AccountingPeriod,'/','') <= @AsAtDate
				Where Replace(AccountingPeriod,'/','') = @AsAtDate
				----	Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) < @AsAtDate
					
					AND isNull([Earned Premium (USD)],0) != 0
					AND [PolicySource] IN ('GENIUS','OPENBOX')
					--Inward_Risk_Effective_Date
					--AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112))  >= '20171101'
					--Replace Inward Risk Effective Date with Expiration Date
					AND Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112)) >= '20171101'
				--	--[Product_Line]/[Coverage_Line]
					AND (
					(EP.[Product Department Code]= 'P1' 
				--	
					and    isNull(RTrim(EP.[LOB_CD]),'NOMAP')IN ('GEN', 'INT','RET'))
					OR
					EP.[Product Department Code]= 'CEAR' 
					)
				--	--Profit_Center_Code 
					and BM.ProcedeBranchCode IN 
					(	'AUS',
						'LLYSIN',
						'HNKAST',
						'LLY',
						'SINAST',
						'LABUAN',
						'SNGLYD',
						'SWITZE',
						'DUBLIN',
						'DUBLRI',
						'HNGKNG',
						'LONDON',
						'LONDRI',
						'LLYMIA',
						'SNGPOR',
						'ZURICH'
						)

					--REINSDESIGNATIONCODE1
					AND 	isNull(RTrim(EP.REINSDESIGNATIONCODE1),'NULL') NOT IN ( 'RD104', 'RD105')
					--REINSDESIGNATIONCODE2
					AND 	isNull(RTrim(EP.REINSDESIGNATIONCODE2),'NULL') NOT IN ( 
					'14CP',
					'16ENE',
					'16MM',
					'17ENE',
					'17MM',
					'OBNT',
					'DFPRX',
					'15ENE',
					'15MM', 
					'18EMM') 
				Group by
				Convert( Varchar(30),[TransactionInsurerCode]) 
				,Convert(Varchar(24),[Policy Number]) 
				,Convert(Numeric(4,0),Year([Inception Date])) 
				,Convert(Numeric(8,0),Convert(Varchar(15),[Inception Date],112)) 				
				,Convert(Varchar(8),Case 
					When Year([Expiry Date]) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),[Expiry Date],112),5,4))
					Else Convert(Numeric(8,0),Convert(Varchar(15),[Expiry Date],112))
				End) 
				,Convert(Varchar(50),EP.[Product Department Code])  
				,Convert(Varchar(50),isNull(RTrim(EP.[LOB_CD]),'NOMAP')) 
				,Convert(varchar(10),[OriginalCurrencyCode]) 
				,Convert(varchar(50),MPD.RISK_LOC_ST_NAME) 
				,Convert(varchar(30),CASE WHEN [RiskLocationStateCode] ='Not classified at this level' THEN '-9999' Else [RiskLocationStateCode] END ) 
				,Convert(varchar(50),UPPER([Assured State])) 	
				,Convert([numeric](8, 0),Replace([AccountingPeriod],'/','')) 
				,Convert(Varchar(100),RTRIM(EP.REINSDESIGNATIONCODE1)) 
				,Convert(Varchar(100),RTRIM(CASE WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(EP.REINSDESIGNATIONCODE2,' ','') ELSE EP.REINSDESIGNATIONCODE2 END)) 
				,Convert(Varchar(30),[TransactionBranchCode]) 
				,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) 	
						,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y'  Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then [TransactionBranchCode] Collate Latin1_General_CI_AI 
										When ATP.MasterAffiliateFlag = 'A'  Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S'  Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								[TransactionBranchCode]
							END) 
						,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) ,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)),
							Convert(Varchar(10), 'U-'+ RIGHT([PolicySectionDetailCode],4))
							, [Max Occurrence Limit (USD)]
							,Convert(Varchar(10), UPPER([PolicySource]))									
	
	COMMIT TRANSACTION 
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

