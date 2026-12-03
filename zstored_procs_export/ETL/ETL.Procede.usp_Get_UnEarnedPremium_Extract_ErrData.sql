-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_UnEarnedPremium_Extract_ErrData


CREATE Procedure [Procede].[usp_Get_UnEarnedPremium_Extract_ErrData]
	(
		@strSource Varchar(10)
		,@AsAtDate Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: usp_Get_UnEarnedPremium_Extract_ErrData
* Description: Gets the UnEarned Premium 
* Input Parameters:	@strSource
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_UnEarnedPremium_Extract_ErrData @strSource = 'GENIUS',@AsAtDate = 201001
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 09/13/10	Vikram Bade			1.00			Initial Script picked up from Procede.usp_Get_UnEarnedPremium_Extract_AsAt_Data.sql
* 11/15/10	Vikram Bade			1.01			Added Transaction Source as UDF 20 for use in Attachment Criteria
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 02/28/12	Vikram Bade			3.00			Need to pass DARWIN TRX ID to Procede as part of UDF 21. So Should group by Darwin TRX ID.
* 07/31/13	Vikram Bade			4.00			AWW Updates
* 06/20/14  Vikram Bade			4.02            Add Program Indicator and Middle Market Property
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
							
							--Booking Year and Period to be Derived as of MonthEnd Date or Month when we are running the UPER BRIDGE
							,Convert(Varchar(4),Year(@AsAtDateDt)) Booking_Period_Year
							,Convert(Varchar(2),
								CASE
									When Year(@AsAtDateDt) >= 2010 THEN
											Replicate('0',2-len(Month(@AsAtDateDt))) + Convert(Varchar(2),Month(@AsAtDateDt))
									Else
										CASE
											WHEN Month(@AsAtDateDt) IN (1,2,3) Then '03'
											WHEN Month(@AsAtDateDt) IN (4,5,6) Then '06'
											WHEN Month(@AsAtDateDt) IN (7,8,9) Then '09'
											WHEN Month(@AsAtDateDt) IN (10,11,12) Then '12'
										END
							End) Booking_Period_Period_Month
							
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
							,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-')))) F_UDF_21_TransactionID
							,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-')))) F_ProfitCenter
							,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) F_UDF_15_Master_Indicator
							,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) F_UDF_23_Affiliate_Branch
							,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_11_AFF_Master_Crop_Paper
							,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) F_UDF_24_Program_Indicator
							,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) F_UDF_13_Other_Indicator							
					FROM [Procede].[STG_InwardPremiumData]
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
			End							  
			Else If @strSource = 'DRAGON'
			Begin	
			

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FINAL_UPR_DATA') AND Type = 'U') 
				BEGIN
					DROP TABLE #FINAL_UPR_DATA
				END
							
				Delete From [Procede].[UPR_UnEarnedPremium] Where Transaction_Source = 'DRAGON'				    
				
				--CALCULATE the UnEarned Premium as AT that Quarter. The Temp Tables already have Specific AS At Data. No Filters need to be applied.
				INSERT INTO [Procede].[UPR_UnEarnedPremium]
					   ([Inward_Risk_Corp_Paper]
					   ,[Inward_Risk_ID]
					   ,[Inward_Risk_Year]
					   ,[Inward_Risk_Effective_Date]
					   ,Inward_Risk_Expiry_Date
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
					   ,UDF_21_TransactionID
					   ,Profit_Center_Code
					   ,UDF_15_Master_Indicator
					   ,EDW_Affiliate_Branch
						,UDF_24_Program_Indicator
						,UDF_13_Other_Indicator						   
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
							,UDF_21_TransactionID
							,Profit_Center_Code
							,UDF_15_Master_Indicator
							,EDW_Affiliate_Branch
							,UDF_24_Program_Indicator
							,UDF_13_Other_Indicator								
					FROM Procede.STG_EarnedPremiumData  EP --#EarnedPremium
					Where EP.Transaction_Source = 'DRAGON'	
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
								,UDF_15_Master_Indicator
								,EDW_Affiliate_Branch
								,UDF_24_Program_Indicator
								,UDF_13_Other_Indicator									
				--Update the Inward Risk Corp incase they have it different than what we sent to Procede
				Update [Procede].[UPR_UnEarnedPremium] 
					Set Inward_Risk_Corp_Paper = AIR.Inward_Risk_Corp_Paper			
						From [Procede].[UPR_UnEarnedPremium]  UEP
							Inner Join Procede.ARCH_InwardRiskData AIR
								on UEP.Inward_Risk_ID = AIR.Inward_Risk_ID
								And AIR.Risk_Source  = UEP.Transaction_Source
							Left Outer Join
								(
									Select DISTINCT AIR.Inward_Risk_ID,AIR.Risk_Source,AIR.Inward_Risk_Corp_Paper From [Procede].[UPR_UnEarnedPremium]  UEP
									Inner Join Procede.ARCH_InwardRiskData AIR
										on UEP.Inward_Risk_ID = AIR.Inward_Risk_ID
										And AIR.Risk_Source  = UEP.Transaction_Source
									Where Transaction_Source ='DRAGON'
									And AIR.Inward_Risk_Corp_Paper = UEP.Inward_Risk_Corp_Paper
									--And AIR.Inward_Risk_ID = 'C000476'
								) SQ
								on SQ.Inward_Risk_ID = UEP.Inward_Risk_ID
									And SQ.Risk_Source = UEP.Transaction_Source
									--And SQ.Inward_Risk_Corp_Paper = UEP.Inward_Risk_Corp_Paper
							Where UEP.Transaction_Source ='DRAGON'
							And AIR.Inward_Risk_Corp_Paper != UEP.Inward_Risk_Corp_Paper				
									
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
											When Sum(UnEarned_Premium) < 0 Then
												'-' + (REPLICATE('0',19 - LEN(Replace(Sum(UnEarned_Premium) * -1,' ','-'))) + Convert(Varchar(19),Sum(UnEarned_Premium) * -1))
											Else
												'+' + (REPLICATE('0',19 - LEN(Replace(Sum(UnEarned_Premium),' ','-'))) + Convert(Varchar(19),Sum(UnEarned_Premium)))
										End) F_Amount
									--Booking Year and Period to be Derived as of MonthEnd Date or Month when we are running the UPER BRIDGE
									,Convert(Varchar(4),Year(@AsAtDateDt)) Booking_Period_Year
									,Convert(Varchar(2),
									CASE
										When Year(@AsAtDateDt) >= 2010 THEN
												Replicate('0',2-len(Month(@AsAtDateDt))) + Convert(Varchar(2),Month(@AsAtDateDt))
										Else
											CASE
												WHEN Month(@AsAtDateDt) IN (1,2,3) Then '03'
												WHEN Month(@AsAtDateDt) IN (4,5,6) Then '06'
												WHEN Month(@AsAtDateDt) IN (7,8,9) Then '09'
												WHEN Month(@AsAtDateDt) IN (10,11,12) Then '12'
											END
									End) Booking_Period_Period_Month
									
									,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-')))) F_Currency_Code
									,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-')))) F_Transaction_Source
								    ,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-')))) F_Risk_Location
								    ,Convert(Varchar(5),UPPER('0') + REPLICATE(' ',5 - LEN(Replace('0',' ','-')))) F_UDF_2_Layer_No
								    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_6_Treaty_Alloc
								    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_12_ConstructionInd
								    ,Convert(Varchar(18),REPLICATE('0',18)) F_Inward_Risk_Limit_Amount
								    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_8_ReInsuranceDesig
								    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_9_ReInsuranceDesig2	
								    ,Convert(Varchar(5),REPLICATE(' ',5)) F_UDF_1_Financial_Type		
								    ,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-')))) F_UDF_20_Transaction_Source			   
								    ,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-')))) F_UDF_21_TransactionID
								    ,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-')))) F_ProfitCenter
									,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) F_UDF_15_Master_Indicator
									,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) F_UDF_23_Affiliate_Branch
									,Inward_Risk_ID,UDF_15_Master_Indicator,Inward_Risk_Corp_Paper
									,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) F_UDF_24_Program_Indicator
									,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) F_UDF_13_Other_Indicator									
							INTO #FINAL_UPR_DATA									
							FROM Procede.UPR_UnEarnedPremium
							--Do not pick up UPR transactions where the Premium has already been earned more than 6 months back and is 0 or less than $1
							Where 
								Transaction_Source = 'DRAGON'
									And
								(
								(MAX_Acc_Period > Left(@PrevDate,6) And UnEarned_Premium < 1) -- If MAX Acc Period is > @PrevDate, even if UnEarnedPremium < $1, send it
									OR UnEarned_Premium > 1 -- Irrespective of the Date, if the UnEarned Premium is > $1, SEND IT.
								)
									And UnEarned_Premium <> 0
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
									,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-')))) 
									,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-'))))
									,Convert(Varchar(6),isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-'))))
									,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) 
									,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) 
									,Inward_Risk_ID,UDF_15_Master_Indicator,Inward_Risk_Corp_Paper
									,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) 
									,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) 
									
									
						Select *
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
				From #FINAL_UPR_DATA STG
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


