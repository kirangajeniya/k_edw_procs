Use ETL
Go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


IF NOT EXISTS ( SELECT  1
                FROM    dbo.sysobjects
                WHERE   id = OBJECT_ID(N'Procede.usp_Get_UnEarnedPremium_Extract_Data')
                        AND OBJECTPROPERTY(id, N'IsProcedure') = 1 ) 
    EXEC('create procedure Procede.usp_Get_UnEarnedPremium_Extract_Data as select 1')
GO

ALTER Procedure Procede.usp_Get_UnEarnedPremium_Extract_Data
	(
		@strSource Varchar(10)
		,@AsAtDate Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: usp_Get_UnEarnedPremium_Extract_Data_Test
* Description: Gets the UnEarned Premium 
* Input Parameters:	@strSource
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_UnEarnedPremium_Extract_Data_Test @strSource = 'GENIUS',@AsAtDate = 201001
	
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
* 04/20/15  Masha Shtaveman     6.00			Add GENIUS Logic, Additional conditions for DRAGON
* 07/21/16  Masha Shtaveman		7.01            Add [Inward_Risk_Limit_Amount]
* 12/12/19  MAS					7.02			Populate Financial Type for Asia Fire portfolio transfer
* 04/03/24  Vlad. Savchuk       2017.01         Temp table replaced by CTE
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
		
		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
		If @strSource = 'DUMMY'
		Begin
				SELECT 
						Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-')))) F_Inward_Risk_Corp_Paper
						,Convert(Varchar(24),Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(Inward_Risk_ID,' ','-')))) F_Inward_Risk_ID
						,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year))) F_Inward_Risk_Year
						,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date))) F_Inward_Risk_Effective_Date
						,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace(Inward_Risk_Effective_Time,' ','-'))) + Convert(Varchar(6),Inward_Risk_Effective_Time))) F_Inward_Risk_Effective_Time
						,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-')))) F_Product_Line
						,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-')))) F_Coverage_Line
						,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-')))) F_Coverage_Sub_Line
						,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-')))) F_Transaction_Code
						,Convert(Varchar(20),
							Case
								When Sum(Amount) < 0 Then
									'-' + (REPLICATE('0',19 - LEN(Replace(Sum(Amount) * -1,' ','-'))) + Convert(Varchar(19),Sum(Amount) * -1))
								Else
									'+' + (REPLICATE('0',19 - LEN(Replace(Sum(Amount),' ','-'))) + Convert(Varchar(19),Sum(Amount)))
							End) F_Amount
						,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-')))) F_Currency_Code
						,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-')))) F_Transaction_Source
					    ,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-')))) F_Risk_Location
					    ,Convert(Varchar(5),UPPER(UDF_2_Layer_No) + REPLICATE(' ',5 - LEN(Replace(UDF_2_Layer_No,' ','-')))) F_UDF_2_Layer_No
					    ,Convert(Varchar(5),UPPER(UDF_6_Treaty_Alloc) + REPLICATE(' ',5 - LEN(Replace(UDF_6_Treaty_Alloc,' ','-')))) F_UDF_6_Treaty_Alloc
					    ,Convert(Varchar(5),UPPER(UDF_12_ConstructionInd) + REPLICATE(' ',5 - LEN(Replace(UDF_12_ConstructionInd,' ','-')))) F_UDF_12_ConstructionInd
					    ,Convert(Varchar(18),UPPER(Inward_Risk_Limit_Amount) + REPLICATE('0',18 - LEN(Replace(Inward_Risk_Limit_Amount,' ','-')))) F_Inward_Risk_Limit_Amount
					    ,Convert(Varchar(5),UPPER(UDF_8_ReInsuranceDesig) + REPLICATE(' ',5 - LEN(Replace(UDF_8_ReInsuranceDesig,' ','-')))) F_UDF_8_ReInsuranceDesig
					    ,Convert(Varchar(5),UPPER(UDF_9_ReInsuranceDesig2) + REPLICATE(' ',5 - LEN(Replace(UDF_9_ReInsuranceDesig2,' ','-')))) F_UDF_9_ReInsuranceDesig2
					    ,Convert(Varchar(5),UPPER(UDF_1_Financial_Type) + REPLICATE(' ',5 - LEN(Replace(UDF_1_Financial_Type,' ','-')))) F_UDF_1_Financial_Type			  
					    ,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-')))) F_UDF_20_Transaction_Source
					    ,Convert(Varchar(8),
							Convert(Varchar(4),Year(@Acc_Date)) 
							+ Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) 
							+ '01'
							) F_Accounting_Period_Start_Date
					    ,Convert
							(Varchar(8)
								,Convert(Varchar(4),Year(@Acc_Date)) 
								+ Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) 
								+ Right('00' + Convert(Varchar(2),DAy(@Acc_Date)),2) 
							) F_Accounting_Period_End_Date
					    ,Convert
							(Varchar(8)
								,Convert(Varchar(4),Year(@Acc_Date)) 
								+ Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) 
								+ Right('00' + Convert(Varchar(2),DAy(@Acc_Date)),2) 
							) F_Direct_Entry_Date	
						,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-')))) F_UDF_21_TransactionID
						,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-')))) F_ProfitCenter
						,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) F_UDF_15_Master_Indicator
						,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) F_UDF_23_Affiliate_Branch
						,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_11_AFF_Master_Crop_Paper
						,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) F_UDF_24_Program_Indicator
						,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) F_UDF_13_Other_Indicator
						,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) F_Booking_Period_Year
						,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) F_Booking_Period_Period
				FROM [Procede].[STG_InwardPremiumData] -- Get Data from Staging Table
				Where 1 = 2
				Group by
						Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-'))))
						,Convert(Varchar(24),Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(Inward_Risk_ID,' ','-'))))
						,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year)))
						,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date)))
						,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace(Inward_Risk_Effective_Time,' ','-'))) + Convert(Varchar(6),Inward_Risk_Effective_Time)))
						,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-'))))
						,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-'))))
						,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-'))))
						,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-'))))
						,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-'))))
						,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-'))))
						,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-'))))
						,Convert(Varchar(5),UPPER(UDF_2_Layer_No) + REPLICATE(' ',5 - LEN(Replace(UDF_2_Layer_No,' ','-'))))
						,Convert(Varchar(5),UPPER(UDF_6_Treaty_Alloc) + REPLICATE(' ',5 - LEN(Replace(UDF_6_Treaty_Alloc,' ','-'))))
						,Convert(Varchar(5),UPPER(UDF_12_ConstructionInd) + REPLICATE(' ',5 - LEN(Replace(UDF_12_ConstructionInd,' ','-')))) 
						,Convert(Varchar(18),UPPER(Inward_Risk_Limit_Amount) + REPLICATE('0',18 - LEN(Replace(Inward_Risk_Limit_Amount,' ','-')))) 
						,Convert(Varchar(5),UPPER(UDF_8_ReInsuranceDesig) + REPLICATE(' ',5 - LEN(Replace(UDF_8_ReInsuranceDesig,' ','-')))) 
						,Convert(Varchar(5),UPPER(UDF_9_ReInsuranceDesig2) + REPLICATE(' ',5 - LEN(Replace(UDF_9_ReInsuranceDesig2,' ','-')))) 	
						,Convert(Varchar(5),UPPER(UDF_1_Financial_Type) + REPLICATE(' ',5 - LEN(Replace(UDF_1_Financial_Type,' ','-'))))
						,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-')))) 
						,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-'))))
						,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-'))))	
						,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) 
						,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-'))))
						,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-'))))
						,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-'))))						 
						,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) 
						,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) 
		End							  
		Else 
		Begin
			
				----Drop the Temporary Table if it already exists.
				--IF  EXISTS 
				--	(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FINAL_UPR_DATA') AND Type = 'U') 
				--BEGIN
				--	DROP TABLE #FINAL_UPR_DATA
				--END
			
				--Get the AS AT Date to calculate the Earnings AS AT
				Set @Acc_Date_Str = Convert(Varchar(8),@AsAtDate)
				Set @Acc_Date_Dt  = Convert(DateTime,SUBSTRING(@Acc_Date_Str,5,2) + '/' + SUBSTRING(@Acc_Date_Str,7,2) + '/' +SUBSTRING(@Acc_Date_Str,1,4))

				Set @Acc_Date = DateAdd(d,-1,@Acc_Date_Dt)
				Set @Acc_Date_Filter =  Convert(Varchar(4),Year(@Acc_Date)) + Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2)
						
						
				--Once a Premium is Fully Earned and already sent to Procede...going forward, there is no use of sending it again and again
				--as 0 to Procede.
				--In Genius, there are rounding Issues and there are premiums where the Un-Earned Premium is less than $1.
				--In Such Scenario, if the premium is earned more than 3 months back, do not send such transactions to Procede
				Set @AsAtDatestr = Convert(Varchar(8),@AsAtDate)
				
				Set @AsAtDateDt  = Convert(DateTime,SUBSTRING(@AsAtDatestr,5,2) + '/' + SUBSTRING(@AsAtDatestr,7,2) + '/' +SUBSTRING(@AsAtDatestr,1,4))
				--Calculate the Previous Date
				Set @PrevDate = Convert(Numeric(8,0),Convert(Varchar(15),DateAdd(M,-2,@AsAtDateDt),112))
				--We Only want to apply this logic for 01-Oct-2003 and Up. Before that, we want to send everything to Procede
				If @AsAtDate = 20030401 OR @AsAtDate = 20030701
					Begin
						Set @PrevDate = 20000101
					End
				Else
					Begin
						Set @PrevDate = Convert(Numeric(8,0),Convert(Varchar(15),DateAdd(M,-2,@AsAtDateDt),112))
					End
				
				
				Set @AccStartDate = Convert(Varchar(4),Year(@Acc_Date)) + Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) + '01' 
				
				;WITH CTE AS (
				SELECT 
							Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-')))) F_Inward_Risk_Corp_Paper
							,Convert(Varchar(24),Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(Inward_Risk_ID,' ','-')))) F_Inward_Risk_ID
							,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year))) F_Inward_Risk_Year
							,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date))) F_Inward_Risk_Effective_Date
							,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace('0',' ','-'))) + Convert(Varchar(6),'0'))) F_Inward_Risk_Effective_Time
							,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-')))) F_Product_Line
							,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-')))) F_Coverage_Line
							,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-')))) F_Coverage_Sub_Line
							,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-')))) F_Transaction_Code
							,Convert(Varchar(20),
								Case
									When Sum(Gross_Premium) < 0 Then
										'-' + (REPLICATE('0',19 - LEN(Replace(Sum(Gross_Premium) * -1,' ','-'))) + Convert(Varchar(19),Sum(Gross_Premium) * -1))
									Else
										'+' + (REPLICATE('0',19 - LEN(Replace(Sum(Gross_Premium),' ','-'))) + Convert(Varchar(19),Sum(Gross_Premium)))
								End) F_Amount
							,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-')))) F_Currency_Code
							,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-')))) F_Transaction_Source
						    ,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-')))) F_Risk_Location
						    ,Convert(Varchar(5),UPPER('0') + REPLICATE(' ',5 - LEN(Replace('0',' ','-')))) F_UDF_2_Layer_No
						    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_6_Treaty_Alloc
						    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_12_ConstructionInd
						    --,Convert(Varchar(18),REPLICATE('0',18)) F_Inward_Risk_Limit_Amount
							--,Convert(Varchar(18),UPPER(Inward_Risk_Limit_Amount) + REPLICATE('0',18 - LEN(Replace(Inward_Risk_Limit_Amount,' ','-')))) F_Inward_Risk_Limit_Amount
							,Convert(Varchar(18),(REPLICATE('0',18 - LEN(Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))) + Convert(Varchar(18),Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))))  F_Inward_Risk_Limit_Amount
						   -- ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_8_ReInsuranceDesig
						   -- ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_9_ReInsuranceDesig2	
							,Convert(Varchar(5),
									Case
										When UDF_8_ReInsuranceDesig IS NULL Then   REPLICATE(' ',5)
										Else UDF_8_ReInsuranceDesig + REPLICATE(' ',5 - LEN(UDF_8_ReInsuranceDesig))
									End) F_UDF_8_ReInsuranceDesig
								,Convert(Varchar(5),
									Case
										When UDF_9_ReInsuranceDesig2 IS NULL Then   REPLICATE(' ',5)
										Else UDF_9_ReInsuranceDesig2 + REPLICATE(' ',5 - LEN(UDF_9_ReInsuranceDesig2))
									End) F_UDF_9_ReInsuranceDesig2					   
						    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_1_Financial_Type
						    ,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-')))) F_UDF_20_Transaction_Source
						    ,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Accounting_Period_StartDate,' ','-'))) + Convert(Varchar(8),Accounting_Period_StartDate))) F_Accounting_Period_Start_Date
						    ,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Accounting_Period_EndDate,' ','-'))) + Convert(Varchar(8),Accounting_Period_EndDate))) F_Accounting_Period_End_Date
						    ,Convert(Varchar(8),Direct_Entry_Date) F_Direct_Entry_Date
						    ,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-')))) F_UDF_21_TransactionID
						    ,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-')))) F_ProfitCenter
						    ,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) F_UDF_15_Master_Indicator
							,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) F_UDF_23_Affiliate_Branch
							,Inward_Risk_ID,UDF_15_Master_Indicator,Inward_Risk_Corp_Paper
							,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) F_UDF_24_Program_Indicator
							,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) F_UDF_13_Other_Indicator							
							,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) F_Booking_Period_Year
							,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) F_Booking_Period_Period
					--INTO #FINAL_UPR_DATA
					FROM Procede.UPR_UnEarnedPremium UEP
						--Do not pick up UPR transactions where the Premium has already been earned more than 6 months back and is 0 or less than $1
					Where
						--	Transaction_Source = 'DRAGON'
						--	And 
						UEP_Type = 'GrossPrem'
					Group by
							Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-'))))
							,Convert(Varchar(24),Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(Inward_Risk_ID,' ','-'))))
							,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year)))
							,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date)))
							,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-'))))
							,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-'))))
							,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-'))))
							,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-'))))
							,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-'))))
							,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-'))))
							,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-'))))
							,Convert(Varchar(18),(REPLICATE('0',18 - LEN(Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))) + Convert(Varchar(18),Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.','')))) 
							,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-'))))
							,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Accounting_Period_StartDate,' ','-'))) + Convert(Varchar(8),Accounting_Period_StartDate)))
							,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Accounting_Period_EndDate,' ','-'))) + Convert(Varchar(8),Accounting_Period_EndDate)))
							,Convert(Varchar(8),Direct_Entry_Date)
							,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-'))))
							 ,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-'))))
							,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) 
							,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) 
							,Inward_Risk_ID,UDF_15_Master_Indicator,Inward_Risk_Corp_Paper
							,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-'))))
							,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-'))))							
							,Convert(Varchar(5),
									Case
										When UDF_8_ReInsuranceDesig IS NULL Then   REPLICATE(' ',5)
										Else UDF_8_ReInsuranceDesig + REPLICATE(' ',5 - LEN(UDF_8_ReInsuranceDesig))
									End) 
							,Convert(Varchar(5),
									Case
										When UDF_9_ReInsuranceDesig2 IS NULL Then   REPLICATE(' ',5)
										Else UDF_9_ReInsuranceDesig2 + REPLICATE(' ',5 - LEN(UDF_9_ReInsuranceDesig2))
									End) 
							,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) 
							,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) 	
					UNION ALL
					SELECT 
								Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-')))) F_Inward_Risk_Corp_Paper
								,Convert(Varchar(24),Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(Inward_Risk_ID,' ','-')))) F_Inward_Risk_ID
								,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year))) F_Inward_Risk_Year
								,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date))) F_Inward_Risk_Effective_Date
								,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace('0',' ','-'))) + Convert(Varchar(6),'0'))) F_Inward_Risk_Effective_Time
								,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-')))) F_Product_Line
								,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-')))) F_Coverage_Line
								,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-')))) F_Coverage_Sub_Line
								,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-')))) F_Transaction_Code
								,Convert(Varchar(20),
									Case
										When Sum(Earned_Premium * -1) < 0 Then
											'-' + (REPLICATE('0',19 - LEN(Replace(Sum(Earned_Premium * -1) * -1,' ','-'))) + Convert(Varchar(19),Sum(Earned_Premium * -1) * -1))
										Else
											'+' + (REPLICATE('0',19 - LEN(Replace(Sum(Earned_Premium * -1),' ','-'))) + Convert(Varchar(19),Sum(Earned_Premium * -1)))
									End) F_Amount
								,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-')))) F_Currency_Code
								,Convert(Varchar(6),UPPER(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END  ) + REPLICATE(' ',6 - LEN(Replace(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END,' ','-')))) F_Transaction_Source
							    ,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-')))) F_Risk_Location
							    --,Convert(Varchar(5),UPPER(CASE Transaction_Source WHEN 'ALLOC' THEN '99' ELSE '0' END) + REPLICATE(' ',5 - LEN(Replace(CASE Transaction_Source WHEN 'ALLOC' THEN '99' ELSE '0' END,' ','-')))) F_UDF_2_Layer_No
								,Convert(Varchar(5),UPPER(CASE Transaction_Source WHEN 'ALLOC' THEN CASE layer_number WHEN 2 THEN '99' WHEN 3 THEN'100' END ELSE '0' END) + REPLICATE(' ',5 - LEN(Replace(CASE Transaction_Source WHEN 'ALLOC' THEN CASE layer_number WHEN 2 THEN '99' WHEN 3 THEN '100' END ELSE '0' END,' ','-')))) F_UDF_2_Layer_No
								,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_6_Treaty_Alloc
							    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_12_ConstructionInd
							    --,Convert(Varchar(18),REPLICATE('0',18)) F_Inward_Risk_Limit_Amount
								 ,Convert(Varchar(18),(REPLICATE('0',18 - LEN(Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))) + Convert(Varchar(18),Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))))  F_Inward_Risk_Limit_Amount
							   -- ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_8_ReInsuranceDesig
							   -- ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_9_ReInsuranceDesig2	
								,Convert(Varchar(5),
									Case
										When UDF_8_ReInsuranceDesig IS NULL Then   REPLICATE(' ',5)
										Else UDF_8_ReInsuranceDesig + REPLICATE(' ',5 - LEN(UDF_8_ReInsuranceDesig))
									End) F_UDF_8_ReInsuranceDesig
								,Convert(Varchar(5),
									Case
										When UDF_9_ReInsuranceDesig2 IS NULL Then   REPLICATE(' ',5)
										Else UDF_9_ReInsuranceDesig2 + REPLICATE(' ',5 - LEN(UDF_9_ReInsuranceDesig2))
									End) F_UDF_9_ReInsuranceDesig2				   
							    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_1_Financial_Type
							   ,Convert(Varchar(10),isNull(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END ,'') + REPLICATE(' ',10 - LEN(Replace(isNull(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END ,''),' ','-')))) F_UDF_20_Transaction_Source
	     					   ,Convert(Varchar(8),
									Convert(Varchar(4),Year(@Acc_Date)) 
									+ Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) 
									+ '01'
									) F_Accounting_Period_Start_Date
							    ,Convert
									(Varchar(8)
										,Convert(Varchar(4),Year(@Acc_Date)) 
										+ Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) 
										+ Right('00' + Convert(Varchar(2),DAy(@Acc_Date)),2) 
									) F_Accounting_Period_End_Date
							    ,Convert
									(Varchar(8)
										,Convert(Varchar(4),Year(@Acc_Date)) 
										+ Right('00' + Convert(Varchar(2),Month(@Acc_Date)),2) 
										+ Right('00' + Convert(Varchar(2),DAy(@Acc_Date)),2) 
									) F_Direct_Entry_Date
								,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-')))) F_UDF_21_TransactionID			   
								,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-')))) F_ProfitCenter
								,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) F_UDF_15_Master_Indicator
								,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) F_UDF_23_Affiliate_Branch
								,Inward_Risk_ID,UDF_15_Master_Indicator,Inward_Risk_Corp_Paper
								,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) F_UDF_24_Program_Indicator
								,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) F_UDF_13_Other_Indicator								
								,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) F_Booking_Period_Year
								,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) F_Booking_Period_Period
						FROM Procede.UPR_UnEarnedPremium
						--Do not pick up UPR transactions where the Premium has already been earned more than 6 months back and is 0 or less than $1
						Where
								--Transaction_Source = 'DRAGON'
								(
								(MAX_Acc_Period > Left(@PrevDate,6) And UnEarned_Premium <= 1) -- If MAX Acc Period is > @PrevDate, even if UnEarnedPremium < $1, send it
									OR UnEarned_Premium > 1 -- Irrespective of the Date, if the UnEarned Premium is > $1, SEND IT.
								)
								And 
								Earned_Premium <> 0
								And UEP_Type = 'EarnedPrem'
						Group by
								Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-'))))
								,Convert(Varchar(24),Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(Inward_Risk_ID,' ','-'))))
								,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year)))
								,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date)))
								,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-'))))
								,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-'))))
								,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-'))))
								,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-'))))
								,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-'))))
								,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-'))))
								,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-'))))
								,Convert(Varchar(18),(REPLICATE('0',18 - LEN(Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))) + Convert(Varchar(18),Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.','')))) 
								,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-'))))
								,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-'))))
								 ,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-'))))
								 ,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) 
							,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) 	
							,Inward_Risk_ID,UDF_15_Master_Indicator,Inward_Risk_Corp_Paper
							,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-'))))
							,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-'))))							
							,Convert(Varchar(5),
									Case
										When UDF_8_ReInsuranceDesig IS NULL Then   REPLICATE(' ',5)
										Else UDF_8_ReInsuranceDesig + REPLICATE(' ',5 - LEN(UDF_8_ReInsuranceDesig))
									End) 
								,Convert(Varchar(5),
									Case
										When UDF_9_ReInsuranceDesig2 IS NULL Then   REPLICATE(' ',5)
										Else UDF_9_ReInsuranceDesig2 + REPLICATE(' ',5 - LEN(UDF_9_ReInsuranceDesig2))
									End) 
							,Convert(Varchar(6),UPPER(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END  ) + REPLICATE(' ',6 - LEN(Replace(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END,' ','-')))) 
							,Convert(Varchar(10),isNull(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END ,'') + REPLICATE(' ',10 - LEN(Replace(isNull(CASE Transaction_Source WHEN 'ALLOC' THEN 'DRAGON' ELSE Transaction_Source END ,''),' ','-')))) 
							--,Convert(Varchar(5),UPPER(CASE Transaction_Source WHEN 'ALLOC' THEN '99' ELSE '0' END) + REPLICATE(' ',5 - LEN(Replace(CASE Transaction_Source WHEN 'ALLOC' THEN '99' ELSE '0' END,' ','-'))))
						    ,Convert(Varchar(5),UPPER(CASE Transaction_Source WHEN 'ALLOC' THEN CASE layer_number WHEN 2 THEN '99' WHEN 3 THEN'100' END ELSE '0' END) + REPLICATE(' ',5 - LEN(Replace(CASE Transaction_Source WHEN 'ALLOC' THEN CASE layer_number WHEN 2 THEN '99' WHEN 3 THEN '100' END ELSE '0' END,' ','-')))) 
							,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) 
							,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) 
					HAVING Sum(Earned_Premium * -1) <> 0
				) 
				
				
				Select
				F_Inward_Risk_Corp_Paper,
				F_Inward_Risk_ID,
				F_Inward_Risk_Year,
				F_Inward_Risk_Effective_Date,
				F_Inward_Risk_Effective_Time,
				F_Product_Line,
				F_Coverage_Line,
				F_Coverage_Sub_Line,
				F_Transaction_Code,
				F_Amount,
				F_Currency_Code,
				F_Transaction_Source,
				F_Risk_Location,
				F_UDF_2_Layer_No,
				F_UDF_6_Treaty_Alloc,
				F_UDF_12_ConstructionInd,
				F_Inward_Risk_Limit_Amount,
				F_UDF_8_ReInsuranceDesig,
				F_UDF_9_ReInsuranceDesig2,					   
				ISNULL(AFPL.USR01, STG.F_UDF_1_Financial_Type) F_UDF_1_Financial_Type, --Asia Fire Portfolio transfer UPDATE
				F_UDF_20_Transaction_Source,
				F_Accounting_Period_Start_Date,
				F_Accounting_Period_End_Date,
				F_Direct_Entry_Date,
				F_UDF_21_TransactionID,
				F_ProfitCenter,
				F_UDF_15_Master_Indicator,
				F_UDF_23_Affiliate_Branch				
				,Convert(Varchar(5),
					isNull(
						CASE 
							When UDF_15_Master_Indicator ='A' THEN SQ_AFF.ProcedeLegalEntityCode
							Else STG.Inward_Risk_Corp_Paper
						END,'')
						+ REPLICATE(' ',5 - LEN(Replace(isNull(
								CASE 
									When UDF_15_Master_Indicator ='A' THEN SQ_AFF.ProcedeLegalEntityCode
									Else STG.Inward_Risk_Corp_Paper
								END
						,''),' ','-')))
					) F_UDF_11_AFF_Master_Crop_Paper
					,F_UDF_24_Program_Indicator
					,F_UDF_13_Other_Indicator
					, F_Booking_Period_Year
					, F_Booking_Period_Period					
				From CTE AS STG
					LEFT	JOIN [ETL].[Procede].[AsiaFire_Policy_List] AFPL ON STG.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS = AFPL.[InwardRiskID]
					Left Outer Join 
							(
								select ATT_AFF.MSTR_PLCY_NBR MasterPolicyNumber,Convert(Varchar(24),ATT_AFF.PLCY_NBR) AffiliatePolicyNumber,MPD.INSRD_CD MasterInsuredCode
								,Convert(Varchar(5),LE_MAP.ProcedeLegalEntityCode + REPLICATE(' ',5 - LEN(Replace(LE_MAP.ProcedeLegalEntityCode,' ','-')))) ProcedeLegalEntityCode
											,ROW_NUMBER() OVER (PARTITION BY ATT_AFF.PLCY_NBR,ATT_AFF.MSTR_PLCY_NBR,MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc) as RowNumb				
											FROM 
												EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW ATT_AFF
													Inner Join EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_MAST
														on ATT_MAST.PLCY_NBR = ATT_AFF.MSTR_PLCY_NBR
													Inner Join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
														on MPD.MSTR_PLCY_CD = ATT_MAST.MSTR_PLCY_CD
													INNER Join DM_DATASTANDARD.Procede.LegalEntityMap LE_MAP
														on LE_MAP.LegalEntityCode = MPD.INSRD_CD Collate SQL_Latin1_General_CP1_CI_AS
													where LE_MAP.Active = 1 --and ATT_AFF.PLCY_NBR ='C017982/001'
							) SQ_AFF
								on SQ_AFF.AffiliatePolicyNumber = STG.Inward_Risk_ID Collate SQL_Latin1_General_CP1_CI_AS
					Where isNULL(SQ_AFF.RowNumb,1) = 1 			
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
