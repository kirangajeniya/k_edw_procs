-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Populate_UPR_UnEarnedPremium



CREATE Procedure [dbo].[usp_Populate_UPR_UnEarnedPremium]
	(
		@strSource Varchar(10)
		,@AsAtDate Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: usp_Populate_UPR_UnEarnedPremium
* Description: Gets the UnEarned Premium 
* Input Parameters:	@strSource
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Populate_UPR_UnEarnedPremium @strSource = 'GENIUS',@AsAtDate = 201001
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 09/13/10	Vikram Bade			1.00			Initial Script picked up from Procede.usp_Get_UnEarnedPremium_Extract_AsAt_Data.sql
* 11/15/10	Vikram Bade			1.01			Added Transaction Source as UDF 20 for use in Attachment Criteria
* 01/05/11	Vikram Bade			1.02			Updated the Code to have new logic for UPR Transaction
* 01/23/12	Vikram Bade			1.03			Applied Filter to DRagon WP Query to only get C1PY Data. Product_Line ='C1PY'
												Earnings is already filtered in the Source, so we do not need to apply additional Filter
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards												
* 02/28/12	Vikram Bade			3.00			Need to pass DARWIN TRX ID to Procede as part of UDF 21. So Should group by Darwin TRX ID.
* 07/31/13	Vikram Bade			4.00			AWW Updates
* 09/19/13	Vikram Bade			4.01			Added C5MGGL to the where condition
* 06/20/14  Vikram Bade			4.02            Add Program Indicator and Middle Market Property
* 04/21/15  Masha Shtaveman     5.01            Add Surety Product
* 04/21/15  Masha Shtaveman     5.02            Add Reinsurance Designation
* 04/20/16  Masha Shtaveman     6.00			Add GENIUS Logic, Additional conditions for DRAGON
* 05/26/16	Masha Shtaveman     7.00			Split into two SP - usp_Populate_UPR_UnEarnedPremium and usp_Get_UnEarnedPremium_Extract_Data
*                                               This SP -usp_Populate_UPR_UnEarnedPremium -  populates UPR_UnEarnedPremium table before extract
* 07/13/16  Masha Shtaveman     7.01			Add SWSBDA to the list of included profit centers for NA QS
* 07/21/16  Masha Shtaveman		7.02            Add [Inward_Risk_Limit_Amount]
* 08/19/16  Masha Shtaveman		7.03            UNION for additional condition for 16 Programs CAT
* 05/05/2017 MAS				7.04			NA treaty UPR will stop after 5/1/2017 - Inward Risk Effective date criteria added for Dragon and Genius
* 10/18/2018 MAS                7.05            Added more LOB for the CAT
* 11/22/2019 MAS				7.06			Added Vault thin policy lines to the exclusion list
* 10/27/2021 MAS								Added LOB 'C6H','C6V' for the Cyber XOL for Genius
* 03/15/22	Brent Dej                                               Earned Premium Project UPR Disable: 22 Programs CAT (by effective date)
* 03/23/2022    Brent Dej                                               Filter Dragon earned allocation movements to C2E only
* 04/20/22      Brent Dej                                               Earned Premium Project UPR Disable: C1PY
* 04/26/22      Brent Dej                                               Earned Premium Project UPR Disable: 22 Programs CAT (as of May 2022 billing period)
* 05/06/22      Brent Dej                                               Earned Premium Project UPR Disable: All C5 (22 Programs CAT & 16 NA Property Net QS) as of June 2022 billing period
* 06/10/2022    Brent Dej                                               Earned Premium Project UPR Disable: All P1 and CD as of June 2022 billing period, deploy as Hotfix
* 01/04/2023	MAS				SD-215581		Added Effective Date condition for C2E
* 02/07/2023	MAS				SD-224564		only the following lines left for PREMIUM
												ECA, ECL, ECLR, ECLS, EEA, EMD, EMDHK, EPL, EPLHK
* 02/16/2023	MAS				Disable C2E:
*								Cyber Treaty UNION commented out for Genius 
*								1=2 added for Dragon. Procedure is not being called for Dragon.
* 02/16/2023	MAS				Disable C2E - Cyber Treaty UNION commented out for Genius 
								1=2 added for Dragon. Procedure is not being called for Dargon.
* 10/01/2024 MAS				SD-301237   - Add CD (LOB CDCA, CDCP)  for Open Box (Onshore Construction XOL) 
* 10/01/2024 MAS				SD-301237   - Enable Dragon CEAR (LOB BRDIC, BRPROP, BRTERR) (Onshore Construction XOL) 
* 10/01/2024 MAS				Remove Vault 
* 12/09/2024 MAS				SD-301237   - Enable Dragon CEAR - change LOB  - GMIBR (Onshore Construction XOL) 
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
		Declare @AccStartDate Int
		Declare @BookingPeriod_Year Int
		Declare @BookingPeriod_Period Int
		
		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

		--Get the AS AT Date to calculate the Earnings AS AT
				Set @Acc_Date_Str = Convert(Varchar(8),@AsAtDate)
				Set @Acc_Date_Dt  = Convert(DateTime,SUBSTRING(@Acc_Date_Str,5,2) + '/' + SUBSTRING(@Acc_Date_Str,7,2) + '/' +SUBSTRING(@Acc_Date_Str,1,4))

				Set @Acc_Date = DateAdd(d,-1,@Acc_Date_Dt)
				Set @Acc_Date_Filter =  Convert(Varchar(4),Year(@Acc_Date)) + Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2)

		-- Get current booking period
		;
		With CTE as
		( SELECT [BookingPeriod],
			[AccountingPeriodStartDate],
			[AccountingPeriodEndDate],
			ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
		FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
		 )
		SELECT 	
		@BookingPeriod_Year = Convert(Numeric(4,0), YEAR(DateAdd( dd , 1, [AccountingPeriodEndDate])))
		,@BookingPeriod_Period = Convert(Numeric(2,0),MONTH(DateAdd( dd , 1, [AccountingPeriodEndDate])))
	FROM CTE WHERE RowNumb=1
			
		If @strSource = 'DRAGON'
		Begin	
				
			--Delete any Earnings DAta for Dragon from [Procede].[UPR_UnEarnedPremium]
			Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'DRAGON'				    
			
			--CALCULATE the UnEarned Premium as AT that Quarter. The Temp Tables already have Specific AS At Data. No Filters need to be applied.
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Inward_Risk_Expiry_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,[MAX_Acc_Period]
				   ,[MIN_Acc_Period]
				   ,UEP_Type
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator	
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2	
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]	   
				    )
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Inward_Risk_Expiry_Date Inward_Risk_Expiry_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,EP.Transaction_Code Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Gross_Premium) Gross_Premium
						,Sum(EP.Earned_Premium) Earned_Premium
						,Sum(EP.UnEarned_Premium) UnEarned_Premium
						,Max(Acc_Period) MAX_Acc_Period
						,Min(Acc_Period) MIN_Acc_Period
						,'EarnedPrem' UEP_Type
						,EP.UDF_21_TransactionID
						,EP.Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]
						,@BookingPeriod_Year
						,@BookingPeriod_Period
				FROM Procede.STG_EarnedPremiumData  EP
				Where 
					EP.Transaction_Source = 'DRAGON'	
					And Acc_Period=@Acc_Date_Filter
					--and Acc_Period> 201601
					And [UnEarned_Premium] <> 0
				Group by 
						Inward_Risk_Corp_Paper
						,Inward_Risk_ID
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Expiry_Date
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code
						,Currency_Code
						,Transaction_Source
					    ,Risk_Location_State_Code
					    ,UDF_21_TransactionID
					    ,Profit_Center_Code
					    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]				    
						   
			--Insert the WP Transactions as UPR Movements from STG Premium Data
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,UEP_Type
				   ,Accounting_Period_StartDate
				   ,Accounting_Period_EndDate
				   ,Direct_Entry_Date
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator	
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]		   
				   )
		           
-- Disable UPR for C1PY for April 2022 billing period onwards	
--			SELECT
--						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
--						,EP.Inward_Risk_ID Inward_Risk_ID
--						,EP.Inward_Risk_Year Inward_Risk_Year
--						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
--						,EP.Product_Line Product_Line
--						,EP.Coverage_Line Coverage_Line
--						,EP.Coverage_Sub_Line Coverage_Sub_Line
--						,Convert([varchar](6),'UPR') Transaction_Code
--						,EP.Currency_Code Currency_Code
--						,EP.Transaction_Source Transaction_Source
--						,EP.Risk_Location_State_Code Risk_Location_State_Code
--						,Sum(EP.Amount) Gross_Premium
--						,0 Earned_Premium
--						,0 UnEarned_Premium
--						,'GrossPrem' UEP_Type
--						,Accounting_Period_StartDate
--						,Accounting_Period_EndDate
--						,Direct_Entry_Date
--						,UDF_21_TransactionID
--						,Profit_Center_Code
--						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
--						,UDF_24_Program_Indicator
--						,UDF_13_Other_Indicator
--						,UDF_8_ReInsuranceDesig 
--						,UDF_9_ReInsuranceDesig2
--						,[Inward_Risk_Limit_Amount]
--						,[Booking_Period_Year] 
--						,[Booking_Period_Period]
--				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
--				Where 
--						EP.Transaction_Source = 'DRAGON'	
--						And ( 
--						( EP.Coverage_Line in ('C1PYDB','C1PYFV','C1PYP3')) 
--						 -- commented 02/19/2020
--						-- OR 
--						--( EP.Product_Line = 'CSY')
--						)-- Only Pick certain Products for Earnings
--						And UDF_2_Layer_No=0
--				Group by 
--							Inward_Risk_Corp_Paper
--							,Inward_Risk_ID
--							,Inward_Risk_Year
--							,Inward_Risk_Effective_Date
--							,Product_Line
--							,Coverage_Line
--							,Coverage_Sub_Line
--							,Transaction_Code
--							,Currency_Code
--							,Transaction_Source
--						    ,Risk_Location_State_Code   
--						    ,Accounting_Period_StartDate
--						    ,Accounting_Period_EndDate
--						    ,Direct_Entry_Date
--						    ,UDF_21_TransactionID
--						    ,Profit_Center_Code
--						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
--							,UDF_24_Program_Indicator
--							,UDF_13_Other_Indicator	
--							,UDF_8_ReInsuranceDesig 
--							,UDF_9_ReInsuranceDesig2
--							,[Inward_Risk_Limit_Amount]
--							,[Booking_Period_Year] 
--							,[Booking_Period_Period]	
--					UNION 

-- Disable UPR for all C5 for June 2022 billing period onwards	
			
--					--16 NA Property Net QS
--					SELECT
--						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
--						,EP.Inward_Risk_ID Inward_Risk_ID
--						,EP.Inward_Risk_Year Inward_Risk_Year
--						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
--						,EP.Product_Line Product_Line
--						,EP.Coverage_Line Coverage_Line
--						,EP.Coverage_Sub_Line Coverage_Sub_Line
--						,Convert([varchar](6),'UPR') Transaction_Code
--						,EP.Currency_Code Currency_Code
--						,EP.Transaction_Source Transaction_Source
--						,EP.Risk_Location_State_Code Risk_Location_State_Code
--						,Sum(EP.Amount) Gross_Premium
--						,0 Earned_Premium
--						,0 UnEarned_Premium
--						,'GrossPrem' UEP_Type
--						,Accounting_Period_StartDate
--						,Accounting_Period_EndDate
--						,Direct_Entry_Date
--						,UDF_21_TransactionID
--						,Profit_Center_Code
--						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
--						,UDF_24_Program_Indicator
--						,UDF_13_Other_Indicator
--						,UDF_8_ReInsuranceDesig 
--						,UDF_9_ReInsuranceDesig2
--						,[Inward_Risk_Limit_Amount]
--						,[Booking_Period_Year] 
--						,[Booking_Period_Period]
--				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
--				Where 
--						EP.Transaction_Source = 'DRAGON'	
--						And UDF_2_Layer_No=0
--						And -- Only Pick certain Products for Earnings
--						(
--						--only line we will completely discontinue after 5/1 for C5APPR, C5CCPR and C5WTPR is MACHNE 
--						--other lines will continue to be loaded for CAT
--							([Product_Line] = 'C5' and  [Coverage_Line] IN ( 'C5APPR','C5CC','C5CCPR','C5WT','C5WTPR','C5AP') AND  Coverage_Sub_Line IN ('MACHNE'))
--							OR
--							-- moved from first part of the union and will dicontinue on 05/01
--							([Product_Line] = 'C5' and  [Coverage_Line] ='C5MGGL' AND  Coverage_Sub_Line ='GC') 
--							--OR -- this will continue for CAT
--							--([Product_Line] = 'C5' and  [Coverage_Line] ='C5APIM') 
--							-- commented 02/19/2020
--							--OR 
--							--	All P1 and IM UPR will stop after 5/1
--							--([Product_Line] = 'P1' and  [Coverage_Line] IN ('P1DIC', 'P1RISK','GEN','INT'))
--							--OR
--							--([Product_Line] = 'IM' )
--							 )
--						 and EDW_Profit_Center_Code IN 
--						 ('BDA',
--						'ATLANTA',
--						'BERMUDA',
--						'BOSTON',
--						'CHICAGO',
--						'DALLAS',
--						'FARMGTN',
--						'NEWYORK',
--						'SANFRAN',
--						'SOCAL',
--						'PHILA',
--						'MIAMI',
--						'TORONTO',
--						'SWSBDA')
--						AND 	isNull(RTrim(UDF_8_ReInsuranceDesig),'NULL') NOT IN ( 'RD104', 'RD105')
--						And ISNull(UDF_13_Other_Indicator, '?') not in ('FN', 'TR')
--						AND EP.Inward_Risk_Effective_Date <'20170501'
--				Group by 
--							Inward_Risk_Corp_Paper
--							,Inward_Risk_ID
--							,Inward_Risk_Year
--							,Inward_Risk_Effective_Date
--							,Product_Line
--							,Coverage_Line
--							,Coverage_Sub_Line
--							,Transaction_Code
--							,Currency_Code
--							,Transaction_Source
--						    ,Risk_Location_State_Code   
--						    ,Accounting_Period_StartDate
--						    ,Accounting_Period_EndDate
--						    ,Direct_Entry_Date
--						    ,UDF_21_TransactionID
--						    ,Profit_Center_Code
--						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
--							,UDF_24_Program_Indicator
--							,UDF_13_Other_Indicator	
--							,UDF_8_ReInsuranceDesig 
--							,UDF_9_ReInsuranceDesig2
--							,[Inward_Risk_Limit_Amount]	
--							,[Booking_Period_Year] 
--							,[Booking_Period_Period]
--
---

-- Disable UPR for all C5 for June 2022 billing period onwards
			--16 Programs CAT
			--10/19/2018 - Added more LOB
--					UNION
--					SELECT
--						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
--						,EP.Inward_Risk_ID Inward_Risk_ID
--						,EP.Inward_Risk_Year Inward_Risk_Year
--						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
--						,EP.Product_Line Product_Line
--						,EP.Coverage_Line Coverage_Line
--						,EP.Coverage_Sub_Line Coverage_Sub_Line
--						,Convert([varchar](6),'UPR') Transaction_Code
--						,EP.Currency_Code Currency_Code
--						,EP.Transaction_Source Transaction_Source
--						,EP.Risk_Location_State_Code Risk_Location_State_Code
--						,Sum(EP.Amount) Gross_Premium
--						,0 Earned_Premium
--						,0 UnEarned_Premium
--						,'GrossPrem' UEP_Type
--						,Accounting_Period_StartDate
--						,Accounting_Period_EndDate
--						,Direct_Entry_Date
--						,UDF_21_TransactionID
--						,Profit_Center_Code
--						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
--						,UDF_24_Program_Indicator
--						,UDF_13_Other_Indicator
--						,UDF_8_ReInsuranceDesig 
--						,UDF_9_ReInsuranceDesig2
--						,[Inward_Risk_Limit_Amount]
--						,[Booking_Period_Year] 
--						,[Booking_Period_Period]
--				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
--				Where 
--						EP.Transaction_Source = 'DRAGON'	
--						And UDF_2_Layer_No=0
--						-- Only Pick certain Products for Earnings
--						AND [Product_Line] = 'C5' 
--						AND   [Coverage_Line] IN ( 
--						'C5BPR','C5FPPR','C5WRIM','C5SMPR', 'C5ADPR','C5WNPR', 'C5ADIM',
--						'C5A1IM','C5A1PR','C5A2IM','C5A2PR','C5A3IM','C5A3PR','C5A4IM',
--						'C5A4PR', 'C5APIM','C5APPR', 'C5JPPR','C5MPIM','C5MPPR',
--						'C5CCPR', 'C5WTPR', 'C5WMP','C5WHP', 'C5AAPR',
--						'C5GWPR','C5RWPR','C5NSPR','C5NS2P','C5NS',
--						'C5NS2','C5GW','C5RW','C5NS','C5NS2',
--						'C5DIC', 'C5DIC1', 'C5DIC2' --02/26/2020 VIKCO Portfolio Transfer
--						) 
--						AND  Coverage_Sub_Line IN ('ALLIED','FIRE','EARTHQ','INLAND','FLOOD','IM')	
--						AND EP.Inward_Risk_Effective_Date >='20160501'
--						AND EP.Inward_Risk_Effective_Date  < '20220501' -- Earned Premium Project UPR Disable
--				Group by 
--							Inward_Risk_Corp_Paper
--							,Inward_Risk_ID
--							,Inward_Risk_Year
--							,Inward_Risk_Effective_Date
--							,Product_Line
--							,Coverage_Line
--							,Coverage_Sub_Line
--							,Transaction_Code
--							,Currency_Code
--							,Transaction_Source
--						    ,Risk_Location_State_Code   
--						    ,Accounting_Period_StartDate
--						    ,Accounting_Period_EndDate
--						    ,Direct_Entry_Date
--						    ,UDF_21_TransactionID
--						    ,Profit_Center_Code
--						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
--							,UDF_24_Program_Indicator
--							,UDF_13_Other_Indicator	
--							,UDF_8_ReInsuranceDesig 
--							,UDF_9_ReInsuranceDesig2
--							,[Inward_Risk_Limit_Amount]	
--							,[Booking_Period_Year] 
--							,[Booking_Period_Period]
		--  Cyber Treaty - commented 10/01/2024
		----	UNION
		--	SELECT
		--				EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
		--				,EP.Inward_Risk_ID Inward_Risk_ID
		--				,EP.Inward_Risk_Year Inward_Risk_Year
		--				,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
		--				,EP.Product_Line Product_Line
		--				,EP.Coverage_Line Coverage_Line
		--				,EP.Coverage_Sub_Line Coverage_Sub_Line
		--				,Convert([varchar](6),'UPR') Transaction_Code
		--				,EP.Currency_Code Currency_Code
		--				,EP.Transaction_Source Transaction_Source
		--				,EP.Risk_Location_State_Code Risk_Location_State_Code
		--				,Sum(EP.Amount) Gross_Premium
		--				,0 Earned_Premium
		--				,0 UnEarned_Premium
		--				,'GrossPrem' UEP_Type
		--				,Accounting_Period_StartDate
		--				,Accounting_Period_EndDate
		--				,Direct_Entry_Date
		--				,UDF_21_TransactionID
		--				,Profit_Center_Code
		--				,UDF_15_Master_Indicator,EDW_Affiliate_Branch
		--				,UDF_24_Program_Indicator
		--				,UDF_13_Other_Indicator
		--				,UDF_8_ReInsuranceDesig 
		--				,UDF_9_ReInsuranceDesig2
		--				,[Inward_Risk_Limit_Amount]
		--				,[Booking_Period_Year] 
		--				,[Booking_Period_Period]
		--		FROM Procede.STG_InwardPremiumData  EP 
		--		Where	1=2 AND
		--				EP.Transaction_Source = 'DRAGON'	
		--				AND EP.Product_Line = 'C2E'
		--				And EP.Coverage_Line in ('C4O', 'C2ECYB')
		--				And UDF_2_Layer_No=0
		--				AND EP.Inward_Risk_Effective_Date  < '20230101' --SD-215581 
		--		Group by 
		--					Inward_Risk_Corp_Paper
		--					,Inward_Risk_ID
		--					,Inward_Risk_Year
		--					,Inward_Risk_Effective_Date
		--					,Product_Line
		--					,Coverage_Line
		--					,Coverage_Sub_Line
		--					,Transaction_Code
		--					,Currency_Code
		--					,Transaction_Source
		--				    ,Risk_Location_State_Code   
		--				    ,Accounting_Period_StartDate
		--				    ,Accounting_Period_EndDate
		--				    ,Direct_Entry_Date
		--				    ,UDF_21_TransactionID
		--				    ,Profit_Center_Code
		--				    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
		--					,UDF_24_Program_Indicator
		--					,UDF_13_Other_Indicator	
		--					,UDF_8_ReInsuranceDesig 
		--					,UDF_9_ReInsuranceDesig2
		--					,[Inward_Risk_Limit_Amount]
		--					,[Booking_Period_Year] 
		--					,[Booking_Period_Period]	
							
			-- (Onshore Construction XOL) 
					SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,Convert([varchar](6),'UPR') Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Amount) Gross_Premium
						,0 Earned_Premium
						,0 UnEarned_Premium
						,'GrossPrem' UEP_Type
						,Accounting_Period_StartDate
						,Accounting_Period_EndDate
						,Direct_Entry_Date
						,UDF_21_TransactionID
						,Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]
						,[Booking_Period_Year] 
						,[Booking_Period_Period]
				FROM Procede.STG_InwardPremiumData  EP 
				Where	EP.Transaction_Source = 'DRAGON'	
						AND EP.Product_Line = 'CEAR'
						And EP.Coverage_Line in ('GMIBR')
						And UDF_2_Layer_No=0
						
				Group by 
							Inward_Risk_Corp_Paper
							,Inward_Risk_ID
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
						    ,Risk_Location_State_Code   
						    ,Accounting_Period_StartDate
						    ,Accounting_Period_EndDate
						    ,Direct_Entry_Date
						    ,UDF_21_TransactionID
						    ,Profit_Center_Code
						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator	
							,UDF_8_ReInsuranceDesig 
							,UDF_9_ReInsuranceDesig2
							,[Inward_Risk_Limit_Amount]
							,[Booking_Period_Year] 
							,[Booking_Period_Period]	
							

		--Load Earnings Allocations records
		--Delete any Earnings Allocations Data for Dragon from [Procede].[UPR_UnEarnedPremium]
		--Commented to disable C2E
			--Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'ALLOC'				    
			
			--CALCULATE the UnEarned Premium. The STG_EarnedPremiumData Table already have Data. No Filters need to be applied.
			--INSERT INTO [Procede].[UPR_UnEarnedPremium]
			--	   ([Inward_Risk_Corp_Paper]
			--	   ,[Inward_Risk_ID]
			--	   ,[Inward_Risk_Year]
			--	   ,[Inward_Risk_Effective_Date]
			--	   ,[Inward_Risk_Expiry_Date]
			--	   ,[Product_Line]
			--	   ,[Coverage_Line]
			--	   ,[Coverage_Sub_Line]
			--	   ,[Transaction_Code]
			--	   ,[Currency_Code]
			--	   ,[Transaction_Source]
			--	   ,[Risk_Location_State_Code]
			--	   ,[Gross_Premium]
			--	   ,[Earned_Premium]
			--	   ,[UnEarned_Premium]
			--	   ,[MAX_Acc_Period]
			--	   ,[MIN_Acc_Period]
			--	   ,UEP_Type
			--	   ,UDF_21_TransactionID
			--	   ,Profit_Center_Code
			--	   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
			--		,UDF_24_Program_Indicator
			--		,UDF_13_Other_Indicator	
			--		,UDF_8_ReInsuranceDesig 
			--		,UDF_9_ReInsuranceDesig2
			--		,[Inward_Risk_Limit_Amount]	
			--		,[Booking_Period_Year] 
			--		,[Booking_Period_Period]
			--		,layer_number	   	   
			--	    )
			--	SELECT
			--			EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
			--			,EP.Inward_Risk_ID Inward_Risk_ID
			--			,EP.Inward_Risk_Year Inward_Risk_Year
			--			,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
			--			,EP.Inward_Risk_Expiry_Date Inward_Risk_Expiry_Date
			--			,EP.Product_Line Product_Line
			--			,EP.Coverage_Line Coverage_Line
			--			,EP.Coverage_Sub_Line Coverage_Sub_Line
			--			,EP.Transaction_Code Transaction_Code
			--			,EP.Currency_Code Currency_Code
			--			,EP.Transaction_Source Transaction_Source
			--			,EP.Risk_Location_State_Code Risk_Location_State_Code
			--			,Sum(EP.Gross_Premium) Gross_Premium
			--			,Sum(EP.Earned_Premium ) * -1 Earned_Premium -- send with opposite sign for allocations
			--			,Sum(EP.UnEarned_Premium) UnEarned_Premium
			--			,Max(Acc_Period) MAX_Acc_Period
			--			,Min(Acc_Period) MIN_Acc_Period
			--			,'EarnedPrem' UEP_Type
			--			,EP.UDF_21_TransactionID
			--			,EP.Profit_Center_Code
			--			,UDF_15_Master_Indicator,EDW_Affiliate_Branch
			--			,UDF_24_Program_Indicator
			--			,UDF_13_Other_Indicator
			--			,UDF_8_ReInsuranceDesig 
			--			,UDF_9_ReInsuranceDesig2
			--			,[Inward_Risk_Limit_Amount]
			--			,@BookingPeriod_Year
			--			,@BookingPeriod_Period
			--			,layer_number	   
			--	FROM Procede.STG_EarnedPremiumData  EP
			--	Where 
			--		EP.Transaction_Source = 'ALLOC'	
			--		And Acc_Period=@Acc_Date_Filter
			--		--and Acc_Period> 201601
			--		And [UnEarned_Premium] <> 0
   --                 AND EP.Product_Line = 'C2E'
			--		AND EP.Inward_Risk_Effective_Date  < '20230101' --SD-215581 
			--	Group by 
			--			Inward_Risk_Corp_Paper
			--			,Inward_Risk_ID
			--			,Inward_Risk_Year
			--			,Inward_Risk_Effective_Date
			--			,Inward_Risk_Expiry_Date
			--			,Product_Line
			--			,Coverage_Line
			--			,Coverage_Sub_Line
			--			,Transaction_Code
			--			,Currency_Code
			--			,Transaction_Source
			--		    ,Risk_Location_State_Code
			--		    ,UDF_21_TransactionID
			--		    ,Profit_Center_Code
			--		    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
			--			,UDF_24_Program_Indicator
			--			,UDF_13_Other_Indicator	
			--			,UDF_8_ReInsuranceDesig 
			--			,UDF_9_ReInsuranceDesig2
			--			,[Inward_Risk_Limit_Amount]	
			--			,layer_number	   			    
						   
		
		End				
									  
		Else If @strSource = 'GENIUS'
		Begin	

								
									
			--Delete any Earnings DAta for GENIUS from [Procede].[UPR_UnEarnedPremium]
			Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'GENIUS'				    
			
			--CALCULATE the UnEarned Premium as AT that Quarter. The Temp Tables already have Specific AS At Data. No Filters need to be applied.
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Inward_Risk_Expiry_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,[MAX_Acc_Period]
				   ,[MIN_Acc_Period]
				   ,UEP_Type
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator	
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]				   
				   )
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Inward_Risk_Expiry_Date Inward_Risk_Expiry_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,EP.Transaction_Code Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Gross_Premium) Gross_Premium
						,Sum(EP.Earned_Premium) Earned_Premium
						,Sum(EP.UnEarned_Premium) UnEarned_Premium
						,Max(Acc_Period) MAX_Acc_Period
						,Min(Acc_Period) MIN_Acc_Period
						,'EarnedPrem' UEP_Type
						,EP.UDF_21_TransactionID
						,EP.Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,@BookingPeriod_Year
						,@BookingPeriod_Period				
				FROM Procede.STG_EarnedPremiumData  EP
				Where 
					EP.Transaction_Source = 'GENIUS'	
					And Acc_Period=@Acc_Date_Filter
					--and Acc_Period> 201601
					And [UnEarned_Premium] <> 0
					
				Group by 
						Inward_Risk_Corp_Paper
						,Inward_Risk_ID
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Expiry_Date
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code
						,Currency_Code
						,Transaction_Source
					    ,Risk_Location_State_Code
					    ,UDF_21_TransactionID
					    ,Profit_Center_Code
					    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]				    
						   
			--Insert the WP Transactions as UPR Movements from STG Premium Data
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,UEP_Type
				   ,Accounting_Period_StartDate
				   ,Accounting_Period_EndDate
				   ,Direct_Entry_Date
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]			   
				   )
				--Cyber Treaty 04/01/2021
				--C2E commented to disable UPR
				--SELECT
				--		EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
				--		,EP.Inward_Risk_ID Inward_Risk_ID
				--		,EP.Inward_Risk_Year Inward_Risk_Year
				--		,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
				--		,EP.Product_Line Product_Line
				--		,EP.Coverage_Line Coverage_Line
				--		,EP.Coverage_Sub_Line Coverage_Sub_Line
				--		,Convert([varchar](6),'UPR') Transaction_Code
				--		,EP.Currency_Code Currency_Code
				--		,EP.Transaction_Source Transaction_Source
				--		,EP.Risk_Location_State_Code Risk_Location_State_Code
				--		,Sum(EP.Amount) Gross_Premium
				--		,0 Earned_Premium
				--		,0 UnEarned_Premium
				--		,'GrossPrem' UEP_Type
				--		,Accounting_Period_StartDate
				--		,Accounting_Period_EndDate
				--		,Direct_Entry_Date
				--		,UDF_21_TransactionID
				--		,Profit_Center_Code
				--		,UDF_15_Master_Indicator,EDW_Affiliate_Branch
				--		,UDF_24_Program_Indicator
				--		,UDF_13_Other_Indicator	
				--		,UDF_8_ReInsuranceDesig 
				--		,UDF_9_ReInsuranceDesig2
				--		,[Inward_Risk_Limit_Amount]	
				--		,[Booking_Period_Year] 
				--		,[Booking_Period_Period]				
				--FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
				--Where 
				--		EP.Transaction_Source = 'GENIUS'
				--	AND UDF_2_Layer_No=0	
				--	AND EP.Product_Line = 'C2E'
				--	And EP.Coverage_Line in ('C4O', 'C2ECYB', 'C6H','C6V')
				--	AND EP.Inward_Risk_Effective_Date  < '20230101' --SD-215581 
				--	--Profit_Center_Code -- Procede values have been used for branch
				--	and Profit_Center_Code IN  (
				--	'ATLANT',
				--	'BDA' ,  
				--	'BERMUD',
				--	'BOSTON',
				--	'CHICAG',
				--	'DALLAS',
				--	'FARMGT',
				--	'LLYBDA',
				--	'MIAMI',
				--	'NEWYOR',
				--	'PHILA' ,
				--	'SANFRA',
				--	'SOCAL' ,
				--	'SWSBDA',
				--	'TORNTO'
				--	)
				--	Group by 
				--			Inward_Risk_Corp_Paper
				--			,Inward_Risk_ID
				--			,Inward_Risk_Year
				--			,Inward_Risk_Effective_Date
				--			,Product_Line
				--			,Coverage_Line
				--			,Coverage_Sub_Line
				--			,Transaction_Code
				--			,Currency_Code
				--			,Transaction_Source
				--		    ,Risk_Location_State_Code   
				--		    ,Accounting_Period_StartDate
				--		    ,Accounting_Period_EndDate
				--		    ,Direct_Entry_Date
				--		    ,UDF_21_TransactionID
				--		    ,Profit_Center_Code
				--		    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
				--			,UDF_24_Program_Indicator
				--			,UDF_13_Other_Indicator	
				--			,UDF_8_ReInsuranceDesig 
				--			,UDF_9_ReInsuranceDesig2
				--			,[Inward_Risk_Limit_Amount]					    
				--			,[Booking_Period_Year] 
				--			,[Booking_Period_Period]
			
		    --	--2017 Global Market's Property XOL Renewal
			--	UNION
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,Convert([varchar](6),'UPR') Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Amount) Gross_Premium
						,0 Earned_Premium
						,0 UnEarned_Premium
						,'GrossPrem' UEP_Type
						,Accounting_Period_StartDate
						,Accounting_Period_EndDate
						,Direct_Entry_Date
						,UDF_21_TransactionID
						,Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,[Booking_Period_Year] 
						,[Booking_Period_Period]				
				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
				Where 
						EP.Transaction_Source = 'GENIUS'
						And UDF_2_Layer_No=0	
					--Inward_Risk_Effective_Date
					--05182018 - Remove Effective date criteria
					--AND EP.Inward_Risk_Effective_Date >= '20171101' 
					--[Product_Line]/[Coverage_Line]
					AND EP.Product_Line = 'CEAR'
					--Profit_Center_Code -- Procede values have been used for branch
					and Profit_Center_Code IN  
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
						'ZURICH',
						'LBRU'
						)
					--REINSDESIGNATIONCODE1
					AND 	isNull(RTrim(UDF_8_ReInsuranceDesig),'NULL') NOT IN ( 'RD104', 'RD105')
					--REINSDESIGNATIONCODE2
					AND 	isNull(RTrim(UDF_9_ReInsuranceDesig2),'NULL') 
					NOT IN ( 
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
							Inward_Risk_Corp_Paper
							,Inward_Risk_ID
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
						    ,Risk_Location_State_Code   
						    ,Accounting_Period_StartDate
						    ,Accounting_Period_EndDate
						    ,Direct_Entry_Date
						    ,UDF_21_TransactionID
						    ,Profit_Center_Code
						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator	
							,UDF_8_ReInsuranceDesig 
							,UDF_9_ReInsuranceDesig2
							,[Inward_Risk_Limit_Amount]					    
							,[Booking_Period_Year] 
							,[Booking_Period_Period]
			
				End	


	Else If @strSource = 'OPENBOX'
		Begin	

								
									
			--Delete any Earnings DAta for GENIUS from [Procede].[UPR_UnEarnedPremium]
			Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'OBOX'				    
			
			--CALCULATE the UnEarned Premium as AT that Quarter. The Temp Tables already have Specific AS At Data. No Filters need to be applied.
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Inward_Risk_Expiry_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,[MAX_Acc_Period]
				   ,[MIN_Acc_Period]
				   ,UEP_Type
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator	
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]				   
				   )
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Inward_Risk_Expiry_Date Inward_Risk_Expiry_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,EP.Transaction_Code Transaction_Code
						,EP.Currency_Code Currency_Code
						,'OBOX' Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Gross_Premium) Gross_Premium
						,Sum(EP.Earned_Premium) Earned_Premium
						,Sum(EP.UnEarned_Premium) UnEarned_Premium
						,Max(Acc_Period) MAX_Acc_Period
						,Min(Acc_Period) MIN_Acc_Period
						,'EarnedPrem' UEP_Type
						,EP.UDF_21_TransactionID
						,EP.Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,@BookingPeriod_Year
						,@BookingPeriod_Period				
				FROM Procede.STG_EarnedPremiumData  EP
				Where 
					EP.Transaction_Source = 'OPENBOX'	
					And Acc_Period=@Acc_Date_Filter
					--and Acc_Period> 201601
					And [UnEarned_Premium] <> 0
					
				Group by 
						Inward_Risk_Corp_Paper
						,Inward_Risk_ID
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Expiry_Date
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code
						,Currency_Code
						,Transaction_Source
					    ,Risk_Location_State_Code
					    ,UDF_21_TransactionID
					    ,Profit_Center_Code
					    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]				    
						   
			--Insert the WP Transactions as UPR Movements from STG Premium Data
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,UEP_Type
				   ,Accounting_Period_StartDate
				   ,Accounting_Period_EndDate
				   ,Direct_Entry_Date
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]			   
				   )
		           
				--2017 Global Market's Property XOL Renewal
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,Convert([varchar](6),'UPR') Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Amount) Gross_Premium
						,0 Earned_Premium
						,0 UnEarned_Premium
						,'GrossPrem' UEP_Type
						,Accounting_Period_StartDate
						,Accounting_Period_EndDate
						,Direct_Entry_Date
						,UDF_21_TransactionID
						,Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,[Booking_Period_Year] 
						,[Booking_Period_Period]				
				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
				Where 
						EP.Transaction_Source = 'OBOX'
						And UDF_2_Layer_No=0	
					--Inward_Risk_Effective_Date
					--05182018 - Remove Effective date criteria to include all policies
					--AND EP.Inward_Risk_Effective_Date >= '20171101' 
					--[Product_Line]/[Coverage_Line]
					AND EP.Product_Line = 'CEAR'
					--Profit_Center_Code -- Procede values have been used for branch
					and Profit_Center_Code IN  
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
						'ZURICH',
						'LBRU'
						)
					--REINSDESIGNATIONCODE1
					AND 	isNull(RTrim(UDF_8_ReInsuranceDesig),'NULL') NOT IN ( 'RD104', 'RD105')
					--REINSDESIGNATIONCODE2
					AND 	isNull(RTrim(UDF_9_ReInsuranceDesig2),'NULL') 
					NOT IN ( 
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
							Inward_Risk_Corp_Paper
							,Inward_Risk_ID
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
						    ,Risk_Location_State_Code   
						    ,Accounting_Period_StartDate
						    ,Accounting_Period_EndDate
						    ,Direct_Entry_Date
						    ,UDF_21_TransactionID
						    ,Profit_Center_Code
						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator	
							,UDF_8_ReInsuranceDesig 
							,UDF_9_ReInsuranceDesig2
							,[Inward_Risk_Limit_Amount]					    
							,[Booking_Period_Year] 
							,[Booking_Period_Period]

				--Onshore Construction XOL 
			UNION
			
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,Convert([varchar](6),'UPR') Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Amount) Gross_Premium
						,0 Earned_Premium
						,0 UnEarned_Premium
						,'GrossPrem' UEP_Type
						,Accounting_Period_StartDate
						,Accounting_Period_EndDate
						,Direct_Entry_Date
						,UDF_21_TransactionID
						,Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,[Booking_Period_Year] 
						,[Booking_Period_Period]				
				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
				Where 
						EP.Transaction_Source = 'OBOX'
						And UDF_2_Layer_No=0	
					
					--[Product_Line]/[Coverage_Line]
					AND EP.Product_Line = 'CD'
					AND EP.Coverage_Line  IN ('CDCA', 'CDCP')
								
					Group by 
							Inward_Risk_Corp_Paper
							,Inward_Risk_ID
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
						    ,Risk_Location_State_Code   
						    ,Accounting_Period_StartDate
						    ,Accounting_Period_EndDate
						    ,Direct_Entry_Date
						    ,UDF_21_TransactionID
						    ,Profit_Center_Code
						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator	
							,UDF_8_ReInsuranceDesig 
							,UDF_9_ReInsuranceDesig2
							,[Inward_Risk_Limit_Amount]					    
							,[Booking_Period_Year] 
							,[Booking_Period_Period]
				End	


		

		Else If @strSource = 'WEBSURE'
		Begin	

								
									
			--Delete any Earnings DAta for GENIUS from [Procede].[UPR_UnEarnedPremium]
			Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'WEBSUR'				    
			
			--CALCULATE the UnEarned Premium as AT that Quarter. The Temp Tables already have Specific AS At Data. No Filters need to be applied.
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Inward_Risk_Expiry_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,[MAX_Acc_Period]
				   ,[MIN_Acc_Period]
				   ,UEP_Type
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator	
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]				   
				   )
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Inward_Risk_Expiry_Date Inward_Risk_Expiry_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,EP.Transaction_Code Transaction_Code
						,EP.Currency_Code Currency_Code
						,'WEBSUR' Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Gross_Premium) Gross_Premium
						,Sum(EP.Earned_Premium) Earned_Premium
						,Sum(EP.UnEarned_Premium) UnEarned_Premium
						,Max(Acc_Period) MAX_Acc_Period
						,Min(Acc_Period) MIN_Acc_Period
						,'EarnedPrem' UEP_Type
						,EP.UDF_21_TransactionID
						,EP.Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,@BookingPeriod_Year
						,@BookingPeriod_Period				
				FROM Procede.STG_EarnedPremiumData  EP
				Where 
					EP.Transaction_Source = 'WEBSURE'	
					And Acc_Period=@Acc_Date_Filter
					--and Acc_Period> 201601
					And [UnEarned_Premium] <> 0
					
				Group by 
						Inward_Risk_Corp_Paper
						,Inward_Risk_ID
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Expiry_Date
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code
						,Currency_Code
						,Transaction_Source
					    ,Risk_Location_State_Code
					    ,UDF_21_TransactionID
					    ,Profit_Center_Code
					    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]				    
						   
			--Insert the WP Transactions as UPR Movements from STG Premium Data
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,UEP_Type
				   ,Accounting_Period_StartDate
				   ,Accounting_Period_EndDate
				   ,Direct_Entry_Date
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]			   
				   )
		           
				--05/10/2024 Onshore Const Contract
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,Convert([varchar](6),'UPR') Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Amount) Gross_Premium
						,0 Earned_Premium
						,0 UnEarned_Premium
						,'GrossPrem' UEP_Type
						,Accounting_Period_StartDate
						,Accounting_Period_EndDate
						,Direct_Entry_Date
						,UDF_21_TransactionID
						,Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,[Booking_Period_Year] 
						,[Booking_Period_Period]				
				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
				WHERE EP.Transaction_Source = 'WEBSUR'
						And UDF_2_Layer_No=0	
				--[Product_Line]/[Coverage_Line]
					AND  EP.Product_Line = 'CD' 
					AND  RTrim(EP.Coverage_Line) IN  ('CEM' , 'C1V')
					
					Group by 
							Inward_Risk_Corp_Paper
							,Inward_Risk_ID
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
						    ,Risk_Location_State_Code   
						    ,Accounting_Period_StartDate
						    ,Accounting_Period_EndDate
						    ,Direct_Entry_Date
						    ,UDF_21_TransactionID
						    ,Profit_Center_Code
						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator	
							,UDF_8_ReInsuranceDesig 
							,UDF_9_ReInsuranceDesig2
							,[Inward_Risk_Limit_Amount]					    
							,[Booking_Period_Year] 
							,[Booking_Period_Period]
			
				End	
		--PREMIUM added
		Else If @strSource = 'PREMIUM'
		Begin	

			--Delete any Earnings DAta for PREMIUM from [Procede].[UPR_UnEarnedPremium]
			Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'PRMIUM'				    
			
			--CALCULATE the UnEarned Premium as AT that Quarter. The Temp Tables already have Specific AS At Data. No Filters need to be applied.
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Inward_Risk_Expiry_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,[MAX_Acc_Period]
				   ,[MIN_Acc_Period]
				   ,UEP_Type
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator	
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]				   
				   )
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Inward_Risk_Expiry_Date Inward_Risk_Expiry_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,EP.Transaction_Code Transaction_Code
						,EP.Currency_Code Currency_Code
						,'PRMIUM' Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Gross_Premium) Gross_Premium
						,Sum(EP.Earned_Premium) Earned_Premium
						,Sum(EP.UnEarned_Premium) UnEarned_Premium
						,Max(Acc_Period) MAX_Acc_Period
						,Min(Acc_Period) MIN_Acc_Period
						,'EarnedPrem' UEP_Type
						,EP.UDF_21_TransactionID
						,EP.Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,@BookingPeriod_Year
						,@BookingPeriod_Period				
				FROM Procede.STG_EarnedPremiumData  EP
				Where 
					EP.Transaction_Source = 'PREMIUM'	
					And Acc_Period=@Acc_Date_Filter
					--and Acc_Period= 202005
					And [UnEarned_Premium] <> 0
					
				Group by 
						Inward_Risk_Corp_Paper
						,Inward_Risk_ID
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Expiry_Date
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code
						,Currency_Code
						,Transaction_Source
					    ,Risk_Location_State_Code
					    ,UDF_21_TransactionID
					    ,Profit_Center_Code
					    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]				    
						   
			--Insert the WP Transactions as UPR Movements from STG Premium Data
			INSERT INTO [Procede].[UPR_UnEarnedPremium]
				   ([Inward_Risk_Corp_Paper]
				   ,[Inward_Risk_ID]
				   ,[Inward_Risk_Year]
				   ,[Inward_Risk_Effective_Date]
				   ,[Product_Line]
				   ,[Coverage_Line]
				   ,[Coverage_Sub_Line]
				   ,[Transaction_Code]
				   ,[Currency_Code]
				   ,[Transaction_Source]
				   ,[Risk_Location_State_Code]
				   ,[Gross_Premium]
				   ,[Earned_Premium]
				   ,[UnEarned_Premium]
				   ,UEP_Type
				   ,Accounting_Period_StartDate
				   ,Accounting_Period_EndDate
				   ,Direct_Entry_Date
				   ,UDF_21_TransactionID
				   ,Profit_Center_Code
				   ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,UDF_24_Program_Indicator
					,UDF_13_Other_Indicator
					,UDF_8_ReInsuranceDesig 
					,UDF_9_ReInsuranceDesig2
					,[Inward_Risk_Limit_Amount]	
					,[Booking_Period_Year] 
					,[Booking_Period_Period]			   
				   )
		      
				SELECT
						EP.Inward_Risk_Corp_Paper Inward_Risk_Corp_Paper
						,EP.Inward_Risk_ID Inward_Risk_ID
						,EP.Inward_Risk_Year Inward_Risk_Year
						,EP.Inward_Risk_Effective_Date Inward_Risk_Effective_Date
						,EP.Product_Line Product_Line
						,EP.Coverage_Line Coverage_Line
						,EP.Coverage_Sub_Line Coverage_Sub_Line
						,Convert([varchar](6),'UPR') Transaction_Code
						,EP.Currency_Code Currency_Code
						,EP.Transaction_Source Transaction_Source
						,EP.Risk_Location_State_Code Risk_Location_State_Code
						,Sum(EP.Amount) Gross_Premium
						,0 Earned_Premium
						,0 UnEarned_Premium
						,'GrossPrem' UEP_Type
						,Accounting_Period_StartDate
						,Accounting_Period_EndDate
						,Direct_Entry_Date
						,UDF_21_TransactionID
						,Profit_Center_Code
						,UDF_15_Master_Indicator,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator	
						,UDF_8_ReInsuranceDesig 
						,UDF_9_ReInsuranceDesig2
						,[Inward_Risk_Limit_Amount]	
						,[Booking_Period_Year] 
						,[Booking_Period_Period]				
				FROM Procede.STG_InwardPremiumData  EP --#EarnedPremium
				Where 
						EP.Transaction_Source = 'PRMIUM'
						And UDF_2_Layer_No=0	
				--[Product_Line]/[Coverage_Line]
					AND 
					 (
					 EP.Product_Line = 'CEAR'
					OR 
					(
					EP.Product_Line IN ('CP1','PP1','PP2','CP2') 
					 AND    isNull(RTrim(EP.Coverage_Line),'NOMAP') IN(
					--'EBP' ,
					--'ECLA',
					--'ECM' ,
					--'EDMHK',
					--'EDS',
					--'EFCL',
					--'EFFI',
					--'EPA',
					--'ESPHK',
					--'FCA',
					--'FCA1',
					--'FCA2',
					--'FCL',
					--'FECL',
					--'FFF', 
					--'FFFR',
					--'FFFS',
					--'FFIHK',
					--'FHHHK',
					--'FHH', 
					--'FIA', 
					--'FIAR',
					--'FIAS',
					--'FLP' ,
					--'FLPR',
					--'FLPS',
					--'PFF',
					--'PFH',
					--'PHCM',
					--'PHCO',
					--'PHRM',
					--'PHRO',
					--'PRPM',
					--'PRPO',
					--02/07/2023 - only the following lines left
					-- ECA, ECL, ECLR, ECLS, EEA, EMD, EMDHK, EPL, EPLHK
					'ECL',
					'ECA', 
					'ECLR',
					'ECLS',
					'EEA' ,
					'EPL',
					'EPLHK',
					'EMD',
					'EMDHK'))
										)
					
					Group by 
							Inward_Risk_Corp_Paper
							,Inward_Risk_ID
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
						    ,Risk_Location_State_Code   
						    ,Accounting_Period_StartDate
						    ,Accounting_Period_EndDate
						    ,Direct_Entry_Date
						    ,UDF_21_TransactionID
						    ,Profit_Center_Code
						    ,UDF_15_Master_Indicator,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator	
							,UDF_8_ReInsuranceDesig 
							,UDF_9_ReInsuranceDesig2
							,[Inward_Risk_Limit_Amount]					    
							,[Booking_Period_Year] 
							,[Booking_Period_Period]
			
				End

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

  --       EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
  --          @pn_rows_processed = @vn_rows_processed,
  --          @pdt_process_start_datetime = @vdt_process_start_datetime,
  --          @pdt_data_datetime = @vdt_data_datetime,
  --          @pdt_process_end_datetime = @vdt_process_end_datetime,
  --          @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
  --          @pn_max_processed_event_id = @vn_max_event_id
            
		--/*Log error in error_log table */

  --      EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
  --          @object_name = @vs_object_name, @user_message = @vs_user_message,
  --          @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH

