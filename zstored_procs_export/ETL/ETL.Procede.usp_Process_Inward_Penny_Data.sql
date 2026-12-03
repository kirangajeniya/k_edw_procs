-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Process_Inward_Penny_Data


CREATE Procedure Procede.usp_Process_Inward_Penny_Data
	(
		@intEnvironmentID Int,
		@strSourceSystem Varchar(25)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Process_Inward_Penny_Data
* Description: Processes the Penny Data to remove unwanted data before generating the Penny Extract
* Output Parameters: None. Runs Update/Delete Statements on appropriate bridge STG Tables

Execution:
	Exec Procede.usp_Process_Inward_Penny_Data
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 02/10/12	Vikram Bade			1.00			Initial Script.
* 02/21/12	Vikram Bade			1.00			Removed UDF_10_PLA_Indicator from the Query as per CR22 Reversal
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 02/23/12	Vikram Bade			2.01			Dropped the table and replaced it with Procede.ARCH_InwardLossPennyData which will have more details
*												Also have included an Update statement to update the Risk Location and Loss Location of the Monetary
*												transactions to be consistent of what we sent the 
*												Also included a DELETE Statement where the Present Close Status is derived to NULL and where  Claim Open DAte > Claim Close Date
* 03/12/12	Vikram Bade			2.02			Fixed the Logic to pick if the Claim opened and closed during the same month
* 06/12/12	Vikram Bade			2.03			Added UDF_22_ClaimSection to insert statement while loading Procede.STG2_InwardLossPennyData
* 08/15/12	Vikram Bade			2.04			Added Source System in the first query to work if we are doing Dragon and Genius seperately.
* 10/17/13	Vikram Bade			3.00			The Genius logic is going live with updates to queries and use Source System in the Stored Procedure Parameter too
* 03/19/14  MAS					4.00			Added OpenBox logic
* 07/08/14	MAS					4.01			Modified Booking Period population to work with early close
* 05/12/15  MAS                 4.10			Use Currency from the Contract Layer instead of hardcoded 'USD'
* 03/28/17	MAS					5.00			Added FirstGen logic
* 03/30/18	MAS					5.01			Added ALL logic to Cover Websure (ALL covers FirstGen+Websure)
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
	Declare @dtEDWStartDate DateTime
	Declare @dtEDWEndDate DateTime

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

			IF  @strSourceSystem = 'IVOS' OR  @strSourceSystem = 'Genius' OR  @strSourceSystem = 'OBOX'
			BEGIN
			
			-- Get the EDW Begin/End dates of the most recent run number of the Environment
			Select @dtEDWStartDate=EDWDataBeginDate,@dtEDWEndDate=EDWDataEndDate
				From  [Procede].[InwardBridge_Control] 
				INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON SourceSystem = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
				Where EnvironmentID = @intEnvironmentID
				And BridgeType_ID = 4 
				And RunNumber in
				(Select MAX(RunNumber) From [Procede].[InwardBridge_Control] 
					Where EnvironmentID = @intEnvironmentID
				)
				and InwardBridgeSource_Procede = CASE WHEN @strSourceSystem = 'IVOS' Then 'Dragon' Else @strSourceSystem END
				--And SourceSystem = CASE 
				--	When @strSourceSystem = 'IVOS' Then 'Dragon' 
				--	When @strSourceSystem = 'OBOX' Then 'OPENBOX'
				--Else @strSourceSystem END

			END
			ELSE
			BEGIN

			Select @dtEDWStartDate=EDWDataBeginDate,@dtEDWEndDate=EDWDataEndDate
				From  [Procede].[InwardBridge_Control] 
				Where EnvironmentID = @intEnvironmentID
				And BridgeType_ID = 4 
				And RunNumber in
				(Select MAX(RunNumber) From [Procede].[InwardBridge_Control] 
					Where EnvironmentID = @intEnvironmentID
				)
				and SourceSystem = 'ALL'
				
			END

			--For OpenBox close date is populated with default of '1/1/1900'. Update it with NULL, so logic will work.
			UPDATE Procede.STG2_InwardLossPennyData 
			SET Claim_Close_Date = NULL
			where Claim_Close_Date = '1/1/1900'
			and Transaction_Source='OBOX'
			
			/*SD-56611- Use the 'real' Claim Status from the EDW*/
			/*
			--Now, Update the Claim Status as per the Claim Open and Close Date of the EDW dates
			--rather than the most recent claim status.
			UPDATE STGDATA
			Set Claim_Present_Status =
					CASE
						--Claims Opened before EDW Start Date, Closed after or Same date as Start Date and Claim Cosed on or before EDW End Date
						When Claim_Open_Date < @dtEDWStartDate And isNull(Claim_Close_Date,@dtEDWEndDate) >= @dtEDWStartDate and isNull(Claim_Close_Date,@dtEDWEndDate) <= @dtEDWEndDate Then 'CLOSE'
						--Claim Opened and Closed during the same month
						When Claim_Open_Date >= @dtEDWStartDate And Claim_Open_Date <= @dtEDWEndDate And Claim_Close_Date <= @dtEDWEndDate THEN 'CLOSE'												
						--Claim Opened between EDW Start Date and End Dates but Claim closed in the future month.
						When 
								Claim_Open_Date >= @dtEDWStartDate 
								And Claim_Open_Date <= @dtEDWEndDate
								And isNull(Claim_Close_Date,Dateadd(d,1,@dtEDWEndDate)) > @dtEDWEndDate THEN 'OPEN'
						--Claim opened between EDW Start and End Dates and Claim closed during this month.
						When	Claim_Open_Date >= @dtEDWStartDate 
								And Claim_Open_Date <= @dtEDWEndDate
								And Dateadd(d,1,isNull(Claim_Close_Date,@dtEDWEndDate)) >= @dtEDWStartDate  
								And Dateadd(d,1,isNull(Claim_Close_Date,@dtEDWEndDate)) <= @dtEDWEndDate THEN 'CLOSE'						
					END
					FROM Procede.STG2_InwardLossPennyData STGDATA
					Where Transaction_Source=@strSourceSystem
			*/			
					
					
			--First, Delete any Inward Risks Which are NOT Mapping to a FAC from the Mapping Table
			DELETE From STGDATA
			FROM Procede.STG2_InwardLossPennyData STGDATA
				LEFT OUTER JOIN
							(Select Distinct InwardRiskID From Procede.InwardLoss_Penny_Fac_Map) MAPDATA
				on STGDATA.Inward_Risk_ID = MAPDATA.InwardRiskID
			WHERE MAPDATA.InwardRiskID is NULL
			and Transaction_Source=@strSourceSystem
			
			--Second Delete any Claims where the Claim Open DAte is before Claim Close Date and Present Claim Status is NULL
			DELETE From STGDATA
			FROM Procede.STG2_InwardLossPennyData STGDATA
			WHERE Claim_Present_Status is NULL
			And Claim_Open_Date > isNull(Claim_Close_Date,@dtEDWEndDate)
			and Transaction_Source=@strSourceSystem

			--Use Currency from the Contract Layer instead of hardcoded 'USD'
			UPDATE STGDATA 
			SET [Currency_Code] = [CLCurrencyCode]
			FROM Procede.STG2_InwardLossPennyData STGDATA
			INNER JOIN
							(Select Distinct InwardRiskID, CLCurrencyCode From Procede.InwardLoss_Penny_Fac_Map) MAPDATA
				on STGDATA.Inward_Risk_ID = MAPDATA.InwardRiskID
			WHERE Transaction_Source=@strSourceSystem
						
			--For all those Claims for which we sent a PENNY to Procede
			--AND now, we have monetory transaction in STG table
			--AND the sum of pennies sent to PROCEDE <> 0, we need to send a -VE Penny to bring down the +VE penny
			--as we have the monetory transactions. This has to be driven by Procede.STG_InwardLossData table where we have
			--monetory transactions without any change in the Dates for the Claims.
			--Before creating an entry into Procede.STG2_InwardLossPennyData, we need to check if we have an entry already there for this accounting period.
			Insert Into Procede.STG2_InwardLossPennyData
			(
			  [ControlID]
			  ,[RunSequenceNumber]
			  ,[Business_Object_ID]
			  ,[Inward_Risk_Corp_ID]
			  ,[Inward_Risk_ID]
			  ,[Inward_Risk_Year]
			  ,[Inward_Risk_Effective_Date]
			  ,[Inward_Risk_Effective_Time]
			  ,[Claim_ID]
			  ,[Claim_Corp]
			  ,[Product_Line]
			  ,[Coverage_Line]
			  ,[Coverage_Sub_Line]
			  ,[Claim_Feature]
			  ,[Disposition]
			  ,[Booking_Period_Year]
			  ,[Booking_Period_Period]
			  ,[Direct_Entry_Date]
			  ,[Direct_Entry_Time]
			  ,[Transaction_Code]
			  ,[Transaction_Type]
			  ,[Amount]
			  ,[Currency_Code]
			  ,[Transaction_Source]
			  ,[Accounting_Period_Start_Date]
			  ,[Accounting_Period_End_Date]
			  ,[Risk_Location_State_Code]
			  ,[Loss_Location_State_Code]
			  ,[UDF_6_Treaty_Alloc]
			  ,[UDF_12_ConstructionInd]
			  ,[UDF_7_ULL_Indicator]
			  ,[Inward_Risk_Limit_Amount]
			  ,[EDW_ReInsuranceDesig]
			  ,[UDF_8_ReInsuranceDesig]
			  ,[EDW_ReInsuranceDesig2]
			  ,[UDF_9_ReInsuranceDesig2]
			  ,[UDF_1_Financial_Type]
			  ,[Claim_Present_Status]
			  --,[UDF_22_ClaimSection]
			)
		Select
			  DISTINCT STGLoss_Data.[ControlID]
			  ,STGLoss_Data.[RunSequenceNumber]
			  ,'MONTRANS' [Business_Object_ID]
			  ,STGLoss_Data.[Inward_Risk_Corp_ID]
			  ,STGLoss_Data.[Inward_Risk_ID]
			  ,STGLoss_Data.[Inward_Risk_Year]
			  ,STGLoss_Data.[Inward_Risk_Effective_Date]
			  ,STGLoss_Data.[Inward_Risk_Effective_Time]
			  ,STGLoss_Data.[Claim_ID]
			  ,STGLoss_Data.[Claim_Corp]
			  ,STGLoss_Data.[Product_Line]
			  ,STGLoss_Data.[Coverage_Line]
			  ,STGLoss_Data.[Coverage_Sub_Line]
			  ,STGLoss_Data.[Claim_Feature]
			  ,STGLoss_Data.[Disposition]
			  ,STGLoss_Data.[Booking_Period_Year]
			  ,STGLoss_Data.[Booking_Period_Period]
			  ,Convert(Varchar(15),@dtEDWEndDate,112) [Direct_Entry_Date]
			  ,STGLoss_Data.[Direct_Entry_Time]
			  ,'OSIIN' [Transaction_Code]
			  ,'Reserve' [Transaction_Type]
			  ,0 [Amount]
			  ,STGLoss_Data.[Currency_Code]
			  ,STGLoss_Data.Transaction_Source [Transaction_Source]
			  ,0 [Accounting_Period_Start_Date]
			  ,0 [Accounting_Period_End_Date]
			  ,STGLoss_Data.[Risk_Location_State_Code]
			  ,STGLoss_Data.[Loss_Location_State_Code]
			  ,STGLoss_Data.[UDF_6_Treaty_Alloc]
			  ,STGLoss_Data.[UDF_12_ConstructionInd]
			  ,'' [UDF_7_ULL_Indicator]
			  ,0 [Inward_Risk_Limit_Amount]
			  ,STGLoss_Data.[EDW_ReInsuranceDesig]
			  ,STGLoss_Data.[UDF_8_ReInsuranceDesig]
			  ,STGLoss_Data.[EDW_ReInsuranceDesig2]
			  ,STGLoss_Data.[UDF_9_ReInsuranceDesig2]
			  ,STGLoss_Data.[UDF_1_Financial_Type]
			  ,'MONTRANS' Claim_Present_Status
			  --,STGLoss_Data.UDF_22_ClaimSection
			From Procede.STG2_InwardLossData STGLoss_Data
			Left Outer Join
					(
						Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT,SUM(APD.Amount) SumAmtSent
							From Procede.ARCH_InwardLossPennyData APD
						--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
						Where APD.Transaction_Source=@strSourceSystem
						--	and IBC.EnvironmentID = @intEnvironmentID
						Group by Claim_ID,Inward_Risk_ID
					) ARCH_PENNY
				on ARCH_PENNY.Claim_ID = STGLoss_Data.Claim_ID
			LEFT OUTER JOIN
					(Select Distinct InwardRiskID From Procede.InwardLoss_Penny_Fac_Map) MAPDATA
						on STGLoss_Data.Inward_Risk_ID = MAPDATA.InwardRiskID
			LEFT OUTER JOIN Procede.STG2_InwardLossPennyData STGPennyData
				on STGPennyData.Claim_ID = STGLoss_Data.Claim_Corp
			Where 
				ARCH_PENNY.Claim_ID is NOT NULL
				And ARCH_PENNY.SumAmtSent <> 0
				And ARCH_PENNY.CNT = 1
				AND MAPDATA.InwardRiskID is NOT NULL
				And STGPennyData.Claim_ID is NULL	
				And STGLoss_Data.Amount <> 0 -- Only Pick the Data which is going to Procede and Amount is NOT 0 as the 0 Amounts are ignored/rejected by Procede.
				and STGLoss_Data.Transaction_Source=@strSourceSystem
			
			
			--Now that we picked up all the Claims which received MONETARY transactions, we need to update the columns so that we send the UDF and other parameters
			--which were sent when we sent a OPEN OSIIN to Procede.
			--For now, we are only updating the Risk Location State Code and Loss Location State Code where they are NOT the Same.
			--We can look at other parameters if they are falling through the Crack.
			Update STGLOSSData
				Set
					STGLOSSData.Risk_Location_State_Code = APD.Risk_Location_State_Code
					,STGLOSSData.Loss_Location_State_Code = APD.Loss_Location_State_Code
				From 
					Procede.STG2_InwardLossPennyData STGLOSSData
						Inner Join Procede.ARCH_InwardLossPennyData APD
							on APD.Claim_ID = STGLOSSData.Claim_ID
					--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
				Where 
					STGLOSSData.Business_Object_ID = 'MONTRANS'
					--And IBC.EnvironmentID = @intEnvironmentID
					And (STGLOSSData.Risk_Location_State_Code != APD.Risk_Location_State_Code 
						OR STGLOSSData.Loss_Location_State_Code != APD.Loss_Location_State_Code)
					and STGLOSSData.Transaction_Source=@strSourceSystem


			--For Reversals - Use Currency from the ARCH PENNY table, so the currency for
			--the reversal will match Currency of the original penny
			Update STGLOSSData
				Set
				STGLOSSData.[Currency_Code] = ARCH_PENNY.[Currency_Code],
				STGLOSSData.UDF_6_Treaty_Alloc= ARCH_PENNY.UDF_6_Treaty_Alloc,
				STGLOSSData.UDF_12_ConstructionInd= ARCH_PENNY.UDF_12_ConstructionInd,
				STGLOSSData.UDF_7_ULL_Indicator= ARCH_PENNY.UDF_7_ULL_Indicator,
				STGLOSSData.Inward_Risk_Limit_Amount= ARCH_PENNY.Inward_Risk_Limit_Amount,
				STGLOSSData.EDW_ReInsuranceDesig= ARCH_PENNY.EDW_ReInsuranceDesig,
				STGLOSSData.UDF_8_ReInsuranceDesig= ARCH_PENNY.UDF_8_ReInsuranceDesig,
				STGLOSSData.EDW_ReInsuranceDesig2= ARCH_PENNY.EDW_ReInsuranceDesig2,
				STGLOSSData.UDF_9_ReInsuranceDesig2= ARCH_PENNY.UDF_9_ReInsuranceDesig2,
				STGLOSSData.UDF_1_Financial_Type= ARCH_PENNY.UDF_1_Financial_Type 
				From 
					Procede.STG2_InwardLossPennyData STGLOSSData
				Inner Join
					(
						Select distinct Inward_Risk_ID,Claim_ID,Currency_Code
						,UDF_6_Treaty_Alloc
						,UDF_12_ConstructionInd
						,UDF_7_ULL_Indicator
						,Inward_Risk_Limit_Amount
						,EDW_ReInsuranceDesig
						,UDF_8_ReInsuranceDesig
						,EDW_ReInsuranceDesig2
						,UDF_9_ReInsuranceDesig2
						,UDF_1_Financial_Type 
						From Procede.ARCH_InwardLossPennyData APD
						--Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
						Where APD.Transaction_Source=@strSourceSystem
							--and IBC.EnvironmentID = @intEnvironmentID
						) ARCH_PENNY
				on ARCH_PENNY.Claim_ID = STGLOSSData.Claim_ID	AND ARCH_PENNY.Inward_Risk_ID = STGLOSSData.Inward_Risk_ID			
				Where 
					STGLOSSData.Business_Object_ID = 'MONTRANS'
				And STGLOSSData.Transaction_Source=@strSourceSystem
			
			
			--Check if there are any Monetory Transactions during This Period
			--DELETE data from Penny Table if a Claim ever had any Monetory Transaction in STG Table
			DELETE From STGDATA
				FROM Procede.STG2_InwardLossPennyData STGDATA
					Left Outer Join 
						(
						select Claim_ID,Inward_Risk_ID,COUNT(*) CNT from Procede.STG2_InwardLossData AIL
						--	Inner Join Procede.InwardBridge_Control IBC on AIL.ControlID = IBC.ControlID
						Where Amount <> 0
						--and IBC.EnvironmentID = @intEnvironmentID
						Group by Claim_ID,Inward_Risk_ID
						) STG_LOSS
					on STG_LOSS.Claim_ID = STGDATA.Claim_ID
				Where 
					STG_LOSS.Claim_ID is NOT NULL
					And STGDATA.Business_Object_ID = '' -- Only DELETE rows which were picked up from EDW for Claim Changes and not by INSERT above.
					and STGDATA.Transaction_Source=@strSourceSystem
			--Check if there were any Monetory Transactions during the Past in ARCH Table.
			--DELETE data from Penny Table if a Claim ever had any Monetory Transaction in ARCH Table
			--As we look for Transactions at month to month, we really do not need to go back to ARCH TAble.
			--Comment Out the Code
			/*DELETE From STGDATA
				FROM Procede.STG2_InwardLossPennyData STGDATA
					Left Outer Join 
						(
						select Claim_ID,Inward_Risk_ID,COUNT(*) CNT from Procede.ARCH_InwardLossData AIL
							Inner Join Procede.InwardBridge_Control IBC on AIL.ControlID = IBC.ControlID
						Where 
						IBC.EnvironmentID = @intEnvironmentID
						Group by Claim_ID,Inward_Risk_ID
						) ARCH_LOSS
					on ARCH_LOSS.Claim_ID = STGDATA.Claim_ID
				Where ARCH_LOSS.Claim_ID is NOT NULL
				And STGDATA.Business_Object_ID = '' -- Only DELETE rows which were picked up from EDW for Claim Changes and not by INSERT above.
			*/
			
			--For all Claims which have a PRESENT Status of CLOSE, check if a Penny was sent to Procede:
			--If NO PENNY was sent to Procede, we do not need to send anything to Procede in this Cycle.
			DELETE From STGDATA
					FROM Procede.STG2_InwardLossPennyData STGDATA
						Left Outer Join 
							(
							Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT from Procede.ARCH_InwardLossPennyData APD
							--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
							--Where 
							--IBC.EnvironmentID = @intEnvironmentID
							Group by Claim_ID,Inward_Risk_ID
							) ARCH_PENNY
						on ARCH_PENNY.Claim_ID = STGDATA.Claim_ID
					Where ARCH_PENNY.Claim_ID is NULL
					And STGDATA.Claim_Present_Status = 'CLOSE'
					and STGDATA.Transaction_Source=@strSourceSystem
			--For all Claims which have a PRESENT Status of CLOSE, check if a Penny was sent to Procede:
			--If PENNY transactions were sent to Procede and the sum of the amount is NOT 0 and Count > 1
			--This means that a +VE Penny and a $0 was sent to Procede to bring down the AS AT amount to 0
			--We no longer need to send any more penny's to Procede. DELETE DATA from STG Table.
			DELETE From STGDATA
					FROM Procede.STG2_InwardLossPennyData STGDATA
						Left Outer Join 
							(
							Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT,SUM(APD.Amount) SumAmtSent from Procede.ARCH_InwardLossPennyData APD
							--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
							--Where 
							--IBC.EnvironmentID = @intEnvironmentID 
							Group by Claim_ID,Inward_Risk_ID
							) ARCH_PENNY
						on ARCH_PENNY.Claim_ID = STGDATA.Claim_ID
					Where ARCH_PENNY.Claim_ID is Not NULL
					And ARCH_PENNY.SumAmtSent <> 0
					And ARCH_PENNY.CNT > 1
					And STGDATA.Claim_Present_Status = 'CLOSE'
					and STGDATA.Transaction_Source=@strSourceSystem
					
			--For all Claims which have a PRESENT Status of CLOSE, check if a Penny was sent to Procede:
			--If PENNY transactions were sent to Procede and the sum of the amount NOT 0 (meaning only a +VE Penny AND 0 need to be sent)
			--Also the Count = 1 meaning, we only sent a +VE Penny and need to send a $0.
			--Update the column Send Amount to a 0 penny.
			UPDATE STGDATA
			Set Amount = 0
					FROM Procede.STG2_InwardLossPennyData STGDATA
						Left Outer Join 
							(
							Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT,SUM(APD.Amount) SumAmtSent from Procede.ARCH_InwardLossPennyData APD
							--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
							--Where 
							--IBC.EnvironmentID = @intEnvironmentID
							Group by Claim_ID,Inward_Risk_ID
							) ARCH_PENNY
						on ARCH_PENNY.Claim_ID = STGDATA.Claim_ID
					Where ARCH_PENNY.Claim_ID is Not NULL
					And ARCH_PENNY.SumAmtSent <> 0
					And ARCH_PENNY.CNT = 1
					And STGDATA.Claim_Present_Status = 'CLOSE'
					and STGDATA.Transaction_Source=@strSourceSystem
			--This Should complete the processing of the data where the Claim Present Status is CLOSE.					
			

			--For all Claims which have a PRESENT Status of 'OPEN' OR 'REOPEN', check if a Penny was sent to Procede:
			--If PENNY transactions were sent to Procede and the sum of the amount NOT 0 (meaning only a +VE Penny)
			--And Count of Rows is only 1 (meaning only + VE is sent)
			--We do NOT need to send anything now. DELETE SUCH RECORDS
			DELETE From STGDATA
					FROM Procede.STG2_InwardLossPennyData STGDATA
						Left Outer Join 
							(
							Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT,SUM(APD.Amount) SumAmtSent from Procede.ARCH_InwardLossPennyData APD
							--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
							--Where 
							--IBC.EnvironmentID = @intEnvironmentID
							Group by Claim_ID,Inward_Risk_ID
							) ARCH_PENNY
						on ARCH_PENNY.Claim_ID = STGDATA.Claim_ID
					Where ARCH_PENNY.Claim_ID is Not NULL
					And ARCH_PENNY.SumAmtSent <> 0
					And ARCH_PENNY.CNT = 1
					And STGDATA.Claim_Present_Status IN ('OPEN','REOPEN')
					and STGDATA.Transaction_Source=@strSourceSystem
					
					
			--For all Claims which have a PRESENT Status of 'OPEN' OR 'REOPEN', check if a Penny was sent to Procede:
			--If PENNY transactions were sent to Procede and the sum of the amount NOT 0 and Count > 1 (meaning a +VE Penny AND 0 Penny were sent)
			--We do NOT need to send anything now. DELETE SUCH RECORDS
			DELETE From STGDATA
					FROM Procede.STG2_InwardLossPennyData STGDATA
						Left Outer Join 
							(
							Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT,SUM(APD.Amount) SumAmtSent from Procede.ARCH_InwardLossPennyData APD
							--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
							--Where 
							--IBC.EnvironmentID = @intEnvironmentID
							Group by Claim_ID,Inward_Risk_ID
							) ARCH_PENNY
						on ARCH_PENNY.Claim_ID = STGDATA.Claim_ID
					Where ARCH_PENNY.Claim_ID is Not NULL
					And ARCH_PENNY.SumAmtSent <> 0
					And ARCH_PENNY.CNT > 1
					And STGDATA.Claim_Present_Status IN ('OPEN','REOPEN')
					and STGDATA.Transaction_Source=@strSourceSystem
								
			--For all Claims which have a PRESENT Status of 'OPEN' OR 'REOPEN', check if a Penny was sent to Procede:
			--If PENNY transactions were NOT SENT to Procede
			--Update the column Send Amount to a +VE penny.
			UPDATE STGDATA
			--Set Amount = 0.01
			Set Amount = 0.50 --SD-56611 
					FROM Procede.STG2_InwardLossPennyData STGDATA
						Left Outer Join 
							(
							Select Inward_Risk_ID,Claim_ID,COUNT(*) CNT,SUM(APD.Amount) SumAmtSent from Procede.ARCH_InwardLossPennyData APD
							--	Inner Join Procede.InwardBridge_Control IBC on APD.ControlID = IBC.ControlID
							--Where 
							--IBC.EnvironmentID = @intEnvironmentID
							Group by Claim_ID,Inward_Risk_ID
							) ARCH_PENNY
						on ARCH_PENNY.Claim_ID = STGDATA.Claim_ID
					Where ARCH_PENNY.Claim_ID is NULL
					And STGDATA.Claim_Present_Status IN ('OPEN','REOPEN')
					and STGDATA.Transaction_Source=@strSourceSystem
					
					
			--Update Booking Period with the earliest open Booking Period from Procede
			--Use Earning Control Table to get latest closed Procede booking period
			;
			With CTE as
				( SELECT [BookingPeriod],
					[AccountingPeriodStartDate],
					[AccountingPeriodEndDate],
					ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
					FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
				 )
				 
			UPDATE Procede.STG2_InwardLossPennyData 
			SET [Booking_Period_Year] = Convert(Numeric(4,0),Year(DateAdd( dd , 1, [AccountingPeriodEndDate])))
			  ,[Booking_Period_Period] = Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(DateAdd( dd , 1, [AccountingPeriodEndDate])))),2))
			FROM CTE WHERE RowNumb=1

			--SD-53020	Update RD1 with  'RD105'. Do not update reversal penny - reversals are updated with the same RD code as original Penny record - see above
			UPDATE Procede.STG2_InwardLossPennyData 
			SET EDW_ReInsuranceDesig= 'RD105',
				UDF_8_ReInsuranceDesig= 'RD105'
			Where Transaction_Source=@strSourceSystem
			AND Business_Object_ID <> 'MONTRANS'
										  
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

