-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_AsAtReserve_Transaction_Data


CREATE Procedure Procede.usp_Get_AsAtReserve_Transaction_Data
	(
		@strSource Varchar(10),
		@dtEDWEndDate DateTime,
		@intEnvironmentID Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_AsAtReserve_Transaction_Data
* Description: Gets the EDW Data for Inward Losss based on the Source being Passed
* Input Parameters:	@strSource, @dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_AsAtReserve_Transaction_Data @strSource = 'Genius',@dtEDWStartDate = '01-Jan-2010',@dtEDWEndDate = '31-Jan-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/23/10	Vikram Bade			1.00			Initial Script Development
* 02/21/12	Vikram Bade			4.00			Formatted the Stored Procedure as per Procedure Coding Standards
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

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
			BEGIN

			If @strSource = 'DUMMY'
			Begin
				Select 
						Convert(Varchar(50),'') Business_Object_ID
						,Convert(Varchar(6),'') Inward_Risk_Corp_ID 
						,Convert(Varchar(24),'') Inward_Risk_ID 
						,Convert(Numeric(4,0),0) Inward_Risk_Year
						,Convert(Numeric(8,0),0) Inward_Risk_Effective_Date
						,Convert(Numeric(6,0),0) Inward_Risk_Effective_Time
						,Convert(Varchar(6),'') Claim_Corp
						,Convert(Varchar(255),'') Claim_ID
						,Convert(Varchar(6),'') Product_Line
						,Convert(Varchar(6),'') Coverage_Line
						,Convert(Varchar(6),'') Coverage_Sub_Line
						,Convert(Varchar(5),'') Claim_Feature
						,Convert(Varchar(1),'') Disposition
						,Convert(Varchar(6),'') Transaction_Code
						,Convert(Numeric(16,2),0) Amount
						,Convert(Varchar(3),'') Currency_Code
						,Convert(Varchar(10),'') Transaction_Source
						,Convert(Varchar(6),'') Risk_Location_State_Code
						,Convert(Varchar(6),'') Loss_Location_State_Code
						,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
						,Convert(Numeric(6,0),'000000') Direct_Entry_Time
						,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
						,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
						,'Reserve' Transaction_Type
						,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
						,Convert(Numeric(8,0),0) Accounting_Period_End_Date
						,Convert(Varchar(5),'') UDF_6_Treaty_Alloc
						,Convert(Varchar(5),'') UDF_12_ConstructionInd
						,Convert(Numeric(16,2),'0') Inward_Risk_Limit_Amount
						,Convert(Varchar(100),'') EDW_ReInsuranceDesig
						,Convert(Varchar(5),'') UDF_8_ReInsuranceDesig
						,Convert(Varchar(100),'') EDW_ReInsuranceDesig2
						,Convert(Varchar(5),'') UDF_9_ReInsuranceDesig2
						,Convert(Varchar(5),'') UDF_1_Financial_Type
						
			End
			Else If @strSource = 'Genius'
			Begin

					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Current_GeniusDistinctClaims') AND Type = 'U') 
					BEGIN
						DROP TABLE #Current_GeniusDistinctClaims
					END	
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FinalReserveTrans') AND Type = 'U') 
					BEGIN
						DROP TABLE #FinalGeniusReserveTrans
					END	
							
					--Get Distinct Values for all claims for GENIUS
					--This distinct list is used to Join with ARCH table and get the Reserve Buckets
					SELECT DISTINCT
						Inward_Risk_Corp_ID 
						,Inward_Risk_ID 
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Claim_Corp
						,Claim_ID
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code
						,Transaction_Type
						,Currency_Code -- We need the Currency Code here as we will only calculate at this Bucket Level
						,Transaction_Source
						,Risk_Location_State_Code
						,Loss_Location_State_Code
						,UDF_6_Treaty_Alloc
						,UDF_12_ConstructionInd
						,Inward_Risk_Limit_Amount
						,EDW_ReInsuranceDesig
						,UDF_8_ReInsuranceDesig
						,EDW_ReInsuranceDesig2
						,UDF_9_ReInsuranceDesig2
						,UDF_1_Financial_Type
						INTO #Current_GeniusDistinctClaims
					FROM [Procede].[STG_InwardLossData]
					Where Transaction_Source = 'Genius' -- If we are loading both Genius and Dragon data, we only need to pick Genius Data.
					And Transaction_Type = 'Reserve' -- Pick Only Reserves.
					
					
					--Next, we get the Result Set of Reserve Transactions from Current tables
					Select
						Inward_Risk_Corp_ID 
						,Inward_Risk_ID 
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Effective_Time
						,Claim_Corp
						,Claim_ID
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Claim_Feature
						,Disposition
						,Transaction_Code
						,Amount Amount
						,Currency_Code
						,Transaction_Source
						,Risk_Location_State_Code
						,Loss_Location_State_Code
						,Transaction_Type
						,UDF_6_Treaty_Alloc
						,UDF_12_ConstructionInd
						,Inward_Risk_Limit_Amount
						,EDW_ReInsuranceDesig
						,UDF_8_ReInsuranceDesig
						,EDW_ReInsuranceDesig2
						,UDF_9_ReInsuranceDesig2	
						,UDF_1_Financial_Type		
					Into #FinalGeniusReserveTrans 
						From [Procede].[STG_InwardLossData] 
						Where Transaction_Source = 'Genius'  -- If we are loading both Genius and Dragon data, we only need to pick Genius Data.
						And Transaction_Type = 'Reserve'  -- Only pick reserves
					UNION ALL
					--Next, get all Reserve from ARCH for the claims in Current Table
					Select AILD.Inward_Risk_Corp_ID 
							,AILD.Inward_Risk_ID 
							,AILD.Inward_Risk_Year
							,AILD.Inward_Risk_Effective_Date
							,AILD.Inward_Risk_Effective_Time
							,AILD.Claim_Corp
							,AILD.Claim_ID
							,AILD.Product_Line
							,AILD.Coverage_Line
							,AILD.Coverage_Sub_Line
							,AILD.Claim_Feature
							,AILD.Disposition
							,AILD.Transaction_Code
							,AILD.Amount Amount
							,AILD.Currency_Code
							,AILD.Transaction_Source
							,AILD.Risk_Location_State_Code
							,AILD.Loss_Location_State_Code
							,AILD.Transaction_Type
							,AILD.UDF_6_Treaty_Alloc
							,AILD.UDF_12_ConstructionInd
							,AILD.Inward_Risk_Limit_Amount
							,AILD.EDW_ReInsuranceDesig
							,AILD.UDF_8_ReInsuranceDesig
							,AILD.EDW_ReInsuranceDesig2
							,AILD.UDF_9_ReInsuranceDesig2	
							,AILD.UDF_1_Financial_Type			
							 From Procede.ARCH_InwardLossData AILD
								Inner Join Procede.InwardBridge_Control IBC on AILD.ControlID = IBC.ControlID -- Join to Inward Bridge control table to filter on Environment
								Inner Join #Current_GeniusDistinctClaims CRT -- Join to Distinct Claims from above  to only pick the data from ARCH which have Transactions this month.
									on CRT.Inward_Risk_Corp_ID = AILD.Inward_Risk_Corp_ID
										And CRT.Inward_Risk_ID = AILD.Inward_Risk_ID
										And CRT.Inward_Risk_Year = AILD.Inward_Risk_Year
										And CRT.Inward_Risk_Effective_Date = AILD.Inward_Risk_Effective_Date
										And CRT.Claim_Corp = AILD.Claim_Corp
										And CRT.Claim_ID = AILD.Claim_ID
										And CRT.Product_Line = AILD.Product_Line
										And CRT.Coverage_Line = AILD.Coverage_Line
										And isNull(CRT.Coverage_Sub_Line,'NOMAP') = isNull(AILD.Coverage_Sub_Line,'NOMAP')
										And CRT.Transaction_Code = AILD.Transaction_Code
										And CRT.Currency_Code = AILD.Currency_Code
										And CRT.Transaction_Type = AILD.Transaction_Type
										And CRT.Risk_Location_State_Code = AILD.Risk_Location_State_Code
										And CRT.Loss_Location_State_Code = AILD.Loss_Location_State_Code
										And CRT.Transaction_Source = AILD.Transaction_Source
										And isNull(CRT.UDF_6_Treaty_Alloc,'NOMAP') = isNull(AILD.UDF_6_Treaty_Alloc,'NOMAP')
										And isNull(CRT.UDF_12_ConstructionInd,'NOMAP') = isNull(AILD.UDF_12_ConstructionInd,'NOMAP')
										And isNull(CRT.Inward_Risk_Limit_Amount,'0') = isNull(AILD.Inward_Risk_Limit_Amount,'0')
										And isNull(CRT.EDW_ReInsuranceDesig,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.UDF_8_ReInsuranceDesig,'NOMAP') = isNull(AILD.UDF_8_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.EDW_ReInsuranceDesig2,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig2,'NOMAP')
										And isNull(CRT.UDF_9_ReInsuranceDesig2,'NOMAP') = isNull(AILD.UDF_9_ReInsuranceDesig2,'NOMAP')
										And isNull(CRT.UDF_1_Financial_Type,'NOMAP') = isNull(AILD.UDF_1_Financial_Type,'NOMAP')
								Where IBC.EnvironmentID= @intEnvironmentID -- Only pick the Environment we are loading.
										
										
					--Finally, get the Reserve Result set for GENIUS
					SELECT 
							Convert(Varchar(50),Inward_Risk_ID + '_' + Claim_ID + '_' + Convert(Varchar(8),Inward_Risk_Effective_Date) + '_' + Transaction_Code + '_' + Currency_Code) Business_Object_ID
							,Inward_Risk_Corp_ID 
							,Inward_Risk_ID 
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Inward_Risk_Effective_Time
							,Claim_Corp
							,Claim_ID
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Claim_Feature
							,Disposition
							,Transaction_Code
							,Convert(numeric(16, 2),SUM(Amount)) Amount
							,Currency_Code
							,Transaction_Source
							,Risk_Location_State_Code
							,Loss_Location_State_Code
							,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
							,Convert(Numeric(6,0),'000000') Direct_Entry_Time
							,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
							,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
							,'Reserve' Transaction_Type
							,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
							,Convert(Numeric(8,0),0) Accounting_Period_End_Date
							,UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd
							,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2	
							,UDF_1_Financial_Type				
						FROM #FinalGeniusReserveTrans
						Group By
   							Inward_Risk_Corp_ID 
							,Inward_Risk_ID 
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Inward_Risk_Effective_Time
							,Claim_Corp
							,Claim_ID
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Claim_Feature
							,Disposition
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
							,Risk_Location_State_Code
							,Loss_Location_State_Code
							,UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd
							,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2	
							,UDF_1_Financial_Type			    
						Order by 
	 						Inward_Risk_Corp_ID 
							,Inward_Risk_ID 
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Inward_Risk_Effective_Time
							,Claim_Corp
							,Claim_ID
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Claim_Feature
							,Disposition
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
							,Risk_Location_State_Code
							,Loss_Location_State_Code
							,UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd
							,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2	
							,UDF_1_Financial_Type			    
					
			End
			Else If @strSource = 'Dragon'
			Begin
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Current_DragonDistinctClaims') AND Type = 'U') 
					BEGIN
						DROP TABLE #Current_DragonDistinctClaims
					END	
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FinalDragonReserveTrans') AND Type = 'U') 
					BEGIN
						DROP TABLE #FinalDragonReserveTrans
					END	
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DragonReserveTransactions') AND Type = 'U') 
					BEGIN
						DROP TABLE #DragonReserveTransactions
					END	
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DragonPaidTransactions') AND Type = 'U') 
					BEGIN
						DROP TABLE #DragonPaidTransactions
					END							
					

					--Get Distinct Values for all claims for DRAGON, This includes the values for both Paids and Reserves
					--This distinct list is used to Join with ARCH table and get the Paid and Reserve Buckets
					SELECT DISTINCT
						Inward_Risk_Corp_ID 
						,Inward_Risk_ID 
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Claim_Corp
						,Claim_ID
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Transaction_Code -- Not used for Join but will be used for final summary
						,Transaction_Type
						,CASE
							When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
							When Transaction_Code = 'DEFPD' Then 'OSDEF'
							When Transaction_Code = 'INDPD' Then 'OSIND'
							When Transaction_Code = 'LAEPD' Then 'OSLAE'
							When Transaction_Code = 'SALPD' Then 'OSSAL'
							When Transaction_Code = 'SUBPD' Then 'OSSUB'
						END Paid_Reserve_Map_Code -- Should be used to get the Corresponding Reserve Transactions for Current Paids
						,CASE
							When Transaction_Code = 'OSDEFI' Then 'DEFIPD'
							When Transaction_Code = 'OSDEF' Then 'DEFPD'
							When Transaction_Code = 'OSIND' Then 'INDPD'
							When Transaction_Code = 'OSLAE' Then 'LAEPD'
							When Transaction_Code = 'OSSAL' Then 'SALPD'
							When Transaction_Code = 'OSSUB' Then 'SUBPD'
						END Reserve_Paid_Map_Code -- Should be used to get the Corresponding Paid Transactions for Current Reserves
						,Currency_Code
						,Transaction_Source
						,Risk_Location_State_Code
						,Loss_Location_State_Code
						,UDF_6_Treaty_Alloc
						,UDF_12_ConstructionInd
						,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2
							,UDF_1_Financial_Type				
						INTO #Current_DragonDistinctClaims
					FROM [Procede].[STG_InwardLossData]
					Where Transaction_Source = 'IVOS' -- If we are loading both Genius and Dragon data, we only need to pick iVOS Data.
					
					--Next, we get the Result Set of Reserve Transactions from Current tables
					Select
						Business_Object_ID
						,Inward_Risk_Corp_ID 
						,Inward_Risk_ID 
						,Inward_Risk_Year
						,Inward_Risk_Effective_Date
						,Inward_Risk_Effective_Time
						,Claim_Corp
						,Claim_ID
						,Product_Line
						,Coverage_Line
						,Coverage_Sub_Line
						,Claim_Feature
						,Disposition
						,Transaction_Code
						,Amount Amount
						,Currency_Code
						,Transaction_Source
						,Risk_Location_State_Code
						,Loss_Location_State_Code
						,Transaction_Type
						,UDF_6_Treaty_Alloc
						,UDF_12_ConstructionInd
						,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2
							,UDF_1_Financial_Type				
					Into #FinalDragonReserveTrans 
						From [Procede].[STG_InwardLossData] 
						Where Transaction_Source = 'IVOS'  -- If we are loading both Genius and Dragon data, we only need to pick IVOS Data.
					UNION
					--Next, get all Reserve from ARCH for the Paid Transactions in Current Table
					Select 
							AILD.Business_Object_ID
							,AILD.Inward_Risk_Corp_ID 
							,AILD.Inward_Risk_ID 
							,AILD.Inward_Risk_Year
							,AILD.Inward_Risk_Effective_Date
							,AILD.Inward_Risk_Effective_Time
							,AILD.Claim_Corp
							,AILD.Claim_ID
							,AILD.Product_Line
							,AILD.Coverage_Line
							,AILD.Coverage_Sub_Line
							,AILD.Claim_Feature
							,AILD.Disposition
							,AILD.Transaction_Code
							,AILD.Amount Amount
							,AILD.Currency_Code
							,AILD.Transaction_Source
							,AILD.Risk_Location_State_Code
							,AILD.Loss_Location_State_Code
							,'Reserve' Transaction_Type
							,AILD.UDF_6_Treaty_Alloc
							,AILD.UDF_12_ConstructionInd
							,AILD.Inward_Risk_Limit_Amount
							,AILD.EDW_ReInsuranceDesig
							,AILD.UDF_8_ReInsuranceDesig
							,AILD.EDW_ReInsuranceDesig2
							,AILD.UDF_9_ReInsuranceDesig2	
							,AILD.UDF_1_Financial_Type			
							 From Procede.ARCH_InwardLossData AILD
								Inner Join Procede.InwardBridge_Control IBC on AILD.ControlID = IBC.ControlID -- Join to IW Control table to apply filter on Environment
								Inner Join #Current_DragonDistinctClaims CRT -- Join to distinct claims to only pick data belonging to the claims having transactions this month.
									on CRT.Inward_Risk_Corp_ID = AILD.Inward_Risk_Corp_ID
										And CRT.Inward_Risk_ID = AILD.Inward_Risk_ID
										And CRT.Inward_Risk_Year = AILD.Inward_Risk_Year
										And CRT.Inward_Risk_Effective_Date = AILD.Inward_Risk_Effective_Date
										And CRT.Claim_Corp = AILD.Claim_Corp
										And CRT.Claim_ID = AILD.Claim_ID
										And CRT.Product_Line = AILD.Product_Line
										And CRT.Coverage_Line = AILD.Coverage_Line
										And isNull(CRT.Coverage_Sub_Line,'NOMAP') = isNull(AILD.Coverage_Sub_Line,'NOMAP')
										And CRT.Paid_Reserve_Map_Code = AILD.Transaction_Code
										And CRT.Currency_Code = AILD.Currency_Code
										And CRT.Risk_Location_State_Code = AILD.Risk_Location_State_Code
										And CRT.Loss_Location_State_Code = AILD.Loss_Location_State_Code
										And CRT.Transaction_Source = AILD.Transaction_Source
										And isNull(CRT.UDF_6_Treaty_Alloc,'NOMAP') = isNULL(AILD.UDF_6_Treaty_Alloc,'NOMAP')
										And isNull(CRT.UDF_12_ConstructionInd,'NOMAP') = isNULL(AILD.UDF_12_ConstructionInd,'NOMAP')
										And isNull(CRT.Inward_Risk_Limit_Amount,'0') = isNULL(AILD.Inward_Risk_Limit_Amount,'0')
										And isNull(CRT.EDW_ReInsuranceDesig,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.UDF_8_ReInsuranceDesig,'NOMAP') = isNull(AILD.UDF_8_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.EDW_ReInsuranceDesig2,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig2,'NOMAP')
										And isNull(CRT.UDF_9_ReInsuranceDesig2,'NOMAP') = isNull(AILD.UDF_9_ReInsuranceDesig2,'NOMAP')								
										And isNull(CRT.UDF_1_Financial_Type,'NOMAP') = isNull(AILD.UDF_1_Financial_Type,'NOMAP')	
							Where CRT.Transaction_Type = 'Paid' -- Get only paids.
							AND IBC.EnvironmentID= @intEnvironmentID -- Filter the Envirnoment
					UNION
					--Next, get all Paid from ARCH for the Reserve Transactions in Current Table
					Select
							AILD.Business_Object_ID
							,AILD.Inward_Risk_Corp_ID 
							,AILD.Inward_Risk_ID 
							,AILD.Inward_Risk_Year
							,AILD.Inward_Risk_Effective_Date
							,AILD.Inward_Risk_Effective_Time
							,AILD.Claim_Corp
							,AILD.Claim_ID
							,AILD.Product_Line
							,AILD.Coverage_Line
							,AILD.Coverage_Sub_Line
							,AILD.Claim_Feature
							,AILD.Disposition
							,AILD.Transaction_Code
							,AILD.Amount Amount
							,AILD.Currency_Code
							,AILD.Transaction_Source
							,AILD.Risk_Location_State_Code
							,AILD.Loss_Location_State_Code
							,'Paid' Transaction_Type
							,AILD.UDF_6_Treaty_Alloc
							,AILD.UDF_12_ConstructionInd
							,AILD.Inward_Risk_Limit_Amount
							,AILD.EDW_ReInsuranceDesig
							,AILD.UDF_8_ReInsuranceDesig
							,AILD.EDW_ReInsuranceDesig2
							,AILD.UDF_9_ReInsuranceDesig2	
							,AILD.UDF_1_Financial_Type			
							 From Procede.ARCH_InwardLossData AILD
								Inner Join Procede.InwardBridge_Control IBC on AILD.ControlID = IBC.ControlID -- Join to IW Control table to apply filter on Environment
								Inner Join #Current_DragonDistinctClaims CRT -- Join to distinct claims to only pick data belonging to the claims having transactions this month.
									on CRT.Inward_Risk_Corp_ID = AILD.Inward_Risk_Corp_ID
										And CRT.Inward_Risk_ID = AILD.Inward_Risk_ID
										And CRT.Inward_Risk_Year = AILD.Inward_Risk_Year
										And CRT.Inward_Risk_Effective_Date = AILD.Inward_Risk_Effective_Date
										And CRT.Claim_Corp = AILD.Claim_Corp
										And CRT.Claim_ID = AILD.Claim_ID
										And CRT.Product_Line = AILD.Product_Line
										And CRT.Coverage_Line = AILD.Coverage_Line
										And isNull(CRT.Coverage_Sub_Line,'NOMAP') = isNull(AILD.Coverage_Sub_Line,'NOMAP')
										And CRT.Reserve_Paid_Map_Code = AILD.Transaction_Code
										And CRT.Currency_Code = AILD.Currency_Code
										And CRT.Risk_Location_State_Code = AILD.Risk_Location_State_Code
										And CRT.Loss_Location_State_Code = AILD.Loss_Location_State_Code
										And CRT.Transaction_Source = AILD.Transaction_Source
										And isNULL(CRT.UDF_6_Treaty_Alloc,'NOMAP') = isNull(AILD.UDF_6_Treaty_Alloc,'NOMAP')
										And isNULL(CRT.UDF_12_ConstructionInd,'NOMAP') = isNull(AILD.UDF_12_ConstructionInd,'NOMAP')
										And isNull(CRT.Inward_Risk_Limit_Amount,'0') = isNULL(AILD.Inward_Risk_Limit_Amount,'0')	
										And isNull(CRT.EDW_ReInsuranceDesig,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.UDF_8_ReInsuranceDesig,'NOMAP') = isNull(AILD.UDF_8_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.EDW_ReInsuranceDesig2,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig2,'NOMAP')
										And isNull(CRT.UDF_9_ReInsuranceDesig2,'NOMAP') = isNull(AILD.UDF_9_ReInsuranceDesig2,'NOMAP')														
										And isNull(CRT.UDF_1_Financial_Type,'NOMAP') = isNull(AILD.UDF_1_Financial_Type,'NOMAP')	
							Where CRT.Transaction_Type = 'Reserve' -- Pick Only Reserves
							AND IBC.EnvironmentID= @intEnvironmentID -- Filter the Envirnoment
					UNION
					--Next, get all Corresponding Paid/Reservs from ARCH for those where we do not have the oppisite type in Current
					Select 
							AILD.Business_Object_ID
							,AILD.Inward_Risk_Corp_ID 
							,AILD.Inward_Risk_ID 
							,AILD.Inward_Risk_Year
							,AILD.Inward_Risk_Effective_Date
							,AILD.Inward_Risk_Effective_Time
							,AILD.Claim_Corp
							,AILD.Claim_ID
							,AILD.Product_Line
							,AILD.Coverage_Line
							,AILD.Coverage_Sub_Line
							,AILD.Claim_Feature
							,AILD.Disposition
							,AILD.Transaction_Code
							,AILD.Amount Amount
							,AILD.Currency_Code
							,AILD.Transaction_Source
							,AILD.Risk_Location_State_Code
							,AILD.Loss_Location_State_Code
							,AILD.Transaction_Type
							,AILD.UDF_6_Treaty_Alloc
							,AILD.UDF_12_ConstructionInd
							,AILD.Inward_Risk_Limit_Amount
							,AILD.EDW_ReInsuranceDesig
							,AILD.UDF_8_ReInsuranceDesig
							,AILD.EDW_ReInsuranceDesig2
							,AILD.UDF_9_ReInsuranceDesig2		
							,AILD.UDF_1_Financial_Type		
							 From Procede.ARCH_InwardLossData AILD
								Inner Join Procede.InwardBridge_Control IBC on AILD.ControlID = IBC.ControlID -- Join to IW Control table to apply filter on Environment
								Inner Join #Current_DragonDistinctClaims CRT -- Join to distinct claims to only pick data belonging to the claims having transactions this month.
									on CRT.Inward_Risk_Corp_ID = AILD.Inward_Risk_Corp_ID
										And CRT.Inward_Risk_ID = AILD.Inward_Risk_ID
										And CRT.Inward_Risk_Year = AILD.Inward_Risk_Year
										And CRT.Inward_Risk_Effective_Date = AILD.Inward_Risk_Effective_Date
										And CRT.Claim_Corp = AILD.Claim_Corp
										And CRT.Claim_ID = AILD.Claim_ID
										And CRT.Product_Line = AILD.Product_Line
										And CRT.Coverage_Line = AILD.Coverage_Line
										And isNull(CRT.Coverage_Sub_Line,'NOMAP') = isNull(AILD.Coverage_Sub_Line,'NOMAP')
										And CRT.Transaction_Code = AILD.Transaction_Code
										And CRT.Currency_Code = AILD.Currency_Code
										And CRT.Risk_Location_State_Code = AILD.Risk_Location_State_Code
										And CRT.Loss_Location_State_Code = AILD.Loss_Location_State_Code
										And CRT.Transaction_Source = AILD.Transaction_Source
										And isNull(CRT.UDF_6_Treaty_Alloc,'NOMAP') = isNull(AILD.UDF_6_Treaty_Alloc,'NOMAP')
										And isNull(CRT.UDF_12_ConstructionInd,'NOMAP') = isNull(AILD.UDF_12_ConstructionInd,'NOMAP')
										And isNull(CRT.Inward_Risk_Limit_Amount,'0') = isNULL(AILD.Inward_Risk_Limit_Amount,'0')	
										And isNull(CRT.EDW_ReInsuranceDesig,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.UDF_8_ReInsuranceDesig,'NOMAP') = isNull(AILD.UDF_8_ReInsuranceDesig,'NOMAP')
										And isNull(CRT.EDW_ReInsuranceDesig2,'NOMAP') = isNull(AILD.EDW_ReInsuranceDesig2,'NOMAP')
										And isNull(CRT.UDF_9_ReInsuranceDesig2,'NOMAP') = isNull(AILD.UDF_9_ReInsuranceDesig2,'NOMAP')							
										And isNull(CRT.UDF_1_Financial_Type,'NOMAP') = isNull(AILD.UDF_1_Financial_Type,'NOMAP')	
								Where IBC.EnvironmentID= @intEnvironmentID -- Filter the Envirnoment
					
					--Get the Paid Transactions into Table
					SELECT 
							Convert(Varchar(50),Inward_Risk_ID + '_' + Claim_ID + '_' + Convert(Varchar(8),Inward_Risk_Effective_Date) + '_' + Transaction_Code + '_' + Currency_Code) Business_Object_ID
							,Inward_Risk_Corp_ID 
							,Inward_Risk_ID 
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Inward_Risk_Effective_Time
							,Claim_Corp
							,Claim_ID
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Claim_Feature
							,Disposition
							,Transaction_Code
							,Convert(numeric(16, 2),SUM(Amount)) Amount
							,Currency_Code
							,Transaction_Source
							,Risk_Location_State_Code
						   ,Loss_Location_State_Code
						   ,CASE
								When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
								When Transaction_Code = 'DEFPD' Then 'OSDEF'
								When Transaction_Code = 'INDPD' Then 'OSIND'
								When Transaction_Code = 'LAEPD' Then 'OSLAE'
								When Transaction_Code = 'SALPD' Then 'OSSAL'
								When Transaction_Code = 'SUBPD' Then 'OSSUB'
							END Paid_Reserve_Map_Code
							,UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd
							,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2	
							,UDF_1_Financial_Type			
						Into #DragonPaidTransactions
						FROM #FinalDragonReserveTrans
						Where Transaction_Type = 'Paid'
						Group By
   							Inward_Risk_Corp_ID 
							,Inward_Risk_ID 
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Inward_Risk_Effective_Time
							,Claim_Corp
							,Claim_ID
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Claim_Feature
							,Disposition
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
							,Risk_Location_State_Code
						   ,Loss_Location_State_Code
						   ,CASE
								When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
								When Transaction_Code = 'DEFPD' Then 'OSDEF'
								When Transaction_Code = 'INDPD' Then 'OSIND'
								When Transaction_Code = 'LAEPD' Then 'OSLAE'
								When Transaction_Code = 'SALPD' Then 'OSSAL'
								When Transaction_Code = 'SUBPD' Then 'OSSUB'
							END
							,UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd
							,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2				
							,UDF_1_Financial_Type
						Order by 
	 						Inward_Risk_Corp_ID 
							,Inward_Risk_ID 
							,Inward_Risk_Year
							,Inward_Risk_Effective_Date
							,Inward_Risk_Effective_Time
							,Claim_Corp
							,Claim_ID
							,Product_Line
							,Coverage_Line
							,Coverage_Sub_Line
							,Claim_Feature
							,Disposition
							,Transaction_Code
							,Currency_Code
							,Transaction_Source
							,Risk_Location_State_Code
						   ,Loss_Location_State_Code
						   ,CASE
								When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
								When Transaction_Code = 'DEFPD' Then 'OSDEF'
								When Transaction_Code = 'INDPD' Then 'OSIND'
								When Transaction_Code = 'LAEPD' Then 'OSLAE'
								When Transaction_Code = 'SALPD' Then 'OSSAL'
								When Transaction_Code = 'SUBPD' Then 'OSSUB'
							END
							,UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd
							,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2	
							,UDF_1_Financial_Type			
				
						--Get Dragon Reserve Transactions
						SELECT 
							Convert(Varchar(50),Inward_Risk_ID + '_' + Claim_ID + '_' + Convert(Varchar(8),Inward_Risk_Effective_Date) + '_' + Transaction_Code + '_' + Currency_Code) Business_Object_ID
							,Inward_Risk_Corp_ID 
								,Inward_Risk_ID 
								,Inward_Risk_Year
								,Inward_Risk_Effective_Date
								,Inward_Risk_Effective_Time
								,Claim_Corp
								,Claim_ID
								,Product_Line
								,Coverage_Line
								,Coverage_Sub_Line
								,Claim_Feature
								,Disposition
								,Transaction_Code
								,Convert(numeric(16, 2),SUM(Amount)) Amount
								,Currency_Code
								,Transaction_Source
								,Risk_Location_State_Code
							   ,Loss_Location_State_Code
							   ,CASE
									When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
									When Transaction_Code = 'DEFPD' Then 'OSDEF'
									When Transaction_Code = 'INDPD' Then 'OSIND'
									When Transaction_Code = 'LAEPD' Then 'OSLAE'
									When Transaction_Code = 'SALPD' Then 'OSSAL'
									When Transaction_Code = 'SUBPD' Then 'OSSUB'
								END Paid_Reserve_Map_Code
								,UDF_6_Treaty_Alloc
								,UDF_12_ConstructionInd
								,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2		
							,UDF_1_Financial_Type			
							Into #DragonReserveTransactions
							FROM #FinalDragonReserveTrans
							Where 
							Transaction_Type = 'Reserve' 
							Group By
   								Inward_Risk_Corp_ID 
								,Inward_Risk_ID 
								,Inward_Risk_Year
								,Inward_Risk_Effective_Date
								,Inward_Risk_Effective_Time
								,Claim_Corp
								,Claim_ID
								,Product_Line
								,Coverage_Line
								,Coverage_Sub_Line
								,Claim_Feature
								,Disposition
								,Transaction_Code
								,Currency_Code
								,Transaction_Source
								,Risk_Location_State_Code
							   ,Loss_Location_State_Code
							   ,CASE
									When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
									When Transaction_Code = 'DEFPD' Then 'OSDEF'
									When Transaction_Code = 'INDPD' Then 'OSIND'
									When Transaction_Code = 'LAEPD' Then 'OSLAE'
									When Transaction_Code = 'SALPD' Then 'OSSAL'
									When Transaction_Code = 'SUBPD' Then 'OSSUB'
								END
								,UDF_6_Treaty_Alloc
								,UDF_12_ConstructionInd
								,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2		
							,UDF_1_Financial_Type			
							Order by 
	 								Inward_Risk_Corp_ID 
								,Inward_Risk_ID 
								,Inward_Risk_Year
								,Inward_Risk_Effective_Date
								,Inward_Risk_Effective_Time
								,Claim_Corp
								,Claim_ID
								,Product_Line
								,Coverage_Line
								,Coverage_Sub_Line
								,Claim_Feature
								,Disposition
								,Transaction_Code
								,Currency_Code
								,Transaction_Source
								,Risk_Location_State_Code
							   ,Loss_Location_State_Code
							   ,CASE
									When Transaction_Code = 'DEFIPD' Then 'OSDEFI'
									When Transaction_Code = 'DEFPD' Then 'OSDEF'
									When Transaction_Code = 'INDPD' Then 'OSIND'
									When Transaction_Code = 'LAEPD' Then 'OSLAE'
									When Transaction_Code = 'SALPD' Then 'OSSAL'
									When Transaction_Code = 'SUBPD' Then 'OSSUB'
								END
								,UDF_6_Treaty_Alloc
								,UDF_12_ConstructionInd
								,Inward_Risk_Limit_Amount
							,EDW_ReInsuranceDesig
							,UDF_8_ReInsuranceDesig
							,EDW_ReInsuranceDesig2
							,UDF_9_ReInsuranceDesig2	
							,UDF_1_Financial_Type				
								
						--Finally, get the Reserve Result set for Dragon
						Select 
							Convert(Varchar(50),DRT.Inward_Risk_ID + '_' + DRT.Claim_ID + '_' + Convert(Varchar(8),DRT.Inward_Risk_Effective_Date) + '_' + DRT.Transaction_Code + '_' + DRT.Currency_Code) Business_Object_ID
							,DRT.Inward_Risk_Corp_ID 
							,DRT.Inward_Risk_ID 
							,DRT.Inward_Risk_Year
							,DRT.Inward_Risk_Effective_Date
							,DRT.Inward_Risk_Effective_Time
							,DRT.Claim_Corp
							,DRT.Claim_ID
							,DRT.Product_Line
							,DRT.Coverage_Line
							,DRT.Coverage_Sub_Line
							,DRT.Claim_Feature
							,DRT.Disposition
							,DRT.Transaction_Code
							,Convert(numeric(16, 2),SUM(
								Case
									When DPT.Amount IS NULL Then DRT.Amount 
									Else DRT.Amount - DPT.Amount
								End
							)) Amount
							,DRT.Currency_Code
							,DRT.Transaction_Source
							,DRT.Risk_Location_State_Code
							,DRT.Loss_Location_State_Code
			   				,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
							,Convert(Numeric(6,0),'000000') Direct_Entry_Time
							,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
							,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
							,'Reserve' Transaction_Type
							,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
							,Convert(Numeric(8,0),0) Accounting_Period_End_Date
							,DRT.UDF_6_Treaty_Alloc
							,DRT.UDF_12_ConstructionInd
							,DRT.Inward_Risk_Limit_Amount
							,DRT.EDW_ReInsuranceDesig
							,DRT.UDF_8_ReInsuranceDesig
							,DRT.EDW_ReInsuranceDesig2
							,DRT.UDF_9_ReInsuranceDesig2
							,DRT.UDF_1_Financial_Type
					From #DragonReserveTransactions DRT
						Left Outer Join #DragonPaidTransactions DPT
							ON DRT.Inward_Risk_Corp_ID = DPT.Inward_Risk_Corp_ID
							And DRT.Inward_Risk_ID = DPT.Inward_Risk_ID
							And DRT.Inward_Risk_Year = DPT.Inward_Risk_Year
							And DRT.Inward_Risk_Effective_Date = DPT.Inward_Risk_Effective_Date
							And DRT.Claim_Corp = DPT.Claim_Corp
							And DRT.Claim_ID = DPT.Claim_ID
							And DRT.Product_Line = DPT.Product_Line
							And DRT.Coverage_Line = DPT.Coverage_Line
							And isNull(DRT.Coverage_Sub_Line,'NOMAP') = isNull(DPT.Coverage_Sub_Line,'NOMAP')
							And DRT.Transaction_Code = DPT.Paid_Reserve_Map_Code
							And isNull(DRT.UDF_6_Treaty_Alloc,'NOMAP') = isNull(DPT.UDF_6_Treaty_Alloc,'NOMAP')
							And isNull(DRT.UDF_12_ConstructionInd,'NOMAP') = isNull(DPT.UDF_12_ConstructionInd,'NOMAP')
							And isNull(DRT.Inward_Risk_Limit_Amount,'0') = isNull(DPT.Inward_Risk_Limit_Amount,'0')
							And isNull(DRT.EDW_ReInsuranceDesig,'NOMAP') = isNull(DPT.EDW_ReInsuranceDesig,'NOMAP')
							And isNull(DRT.UDF_8_ReInsuranceDesig,'NOMAP') = isNull(DPT.UDF_8_ReInsuranceDesig,'NOMAP')
							And isNull(DRT.EDW_ReInsuranceDesig2,'NOMAP') = isNull(DPT.EDW_ReInsuranceDesig2,'NOMAP')
							And isNull(DRT.UDF_9_ReInsuranceDesig2,'NOMAP') = isNull(DPT.UDF_9_ReInsuranceDesig2,'NOMAP')					
							And isNull(DRT.UDF_1_Financial_Type,'NOMAP') = isNull(DPT.UDF_1_Financial_Type,'NOMAP')	
					Group By
									DRT.Inward_Risk_Corp_ID 
									,DRT.Inward_Risk_ID 
									,DRT.Inward_Risk_Year
									,DRT.Inward_Risk_Effective_Date
									,DRT.Inward_Risk_Effective_Time
									,DRT.Claim_Corp
									,DRT.Claim_ID
									,DRT.Product_Line
									,DRT.Coverage_Line
									,DRT.Coverage_Sub_Line
									,DRT.Claim_Feature
									,DRT.Disposition
									,DRT.Transaction_Code
									,DRT.Currency_Code
									,DRT.Transaction_Source
									,DRT.Risk_Location_State_Code
									,DRT.Loss_Location_State_Code
									,DRT.UDF_6_Treaty_Alloc
									,DRT.UDF_12_ConstructionInd
									,DRT.Inward_Risk_Limit_Amount
							,DRT.EDW_ReInsuranceDesig
							,DRT.UDF_8_ReInsuranceDesig
							,DRT.EDW_ReInsuranceDesig2
							,DRT.UDF_9_ReInsuranceDesig2	
							,DRT.UDF_1_Financial_Type					
									
				End
			END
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
