-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Generate_AsAt_Penny_Reserve_Tran_Data


CREATE Procedure Procede.usp_Generate_AsAt_Penny_Reserve_Tran_Data
	(
		@strSource Varchar(10),
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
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
	Exec Procede.usp_Generate_AsAt_Penny_Reserve_Tran_Data @strSource = 'Genius',@dtEDWStartDate = '01-Jan-2010',@dtEDWEndDate = '31-Jan-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 11/30/10	Vikram Bade			1.00			Initial Script Development
* 02/09/11	Vikram Bade			2.00			Removed @strSource in the Parameters and also changed the whole logic.
* 02/21/12	Vikram Bade			3.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 05/17/12	Vikram Bade			3.01			Added Claim Section UDF to all Queries: Convert(Varchar(10),MCE.CLM_SECT_CD) UDF_22_ClaimSection
* 05/21/12	Vikram Bade			3.02			Changed the value comparision for Clami Status MCE.CLM_STATUS_CD to Check for Character for Genius.	
* 07/29/12	Vikram Bade			3.03			Added RTRIM to DRAGON Coverage Line Code
* 10/17/13	Vikram Bade			4.00			Enabled the Genius Block as its going live
* 05/01/14  	MAS				5.00			Added OpenBox logic
* 03/28/17	MAS				6.00			Added FirstGen logic
* 03/26/18	MAS				7.00			Added ALL section for new soerces - Websure, FirstGen, ext.
* 01/30/25 	MAS				7.01			Added ISNULL checks
* 01/31/25 	KB				7.01			Adding comment to force redeployment as hotfix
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


			If ( @strSource = 'Genius' OR @strSource = 'FIRSTGEN' OR @strSource = 'WEBSURE')
					Begin
						--If the Claim is New and has been Opened during the Said Period, we need to put a filter for ATTCH_DT column.
						--Get all the Claims which opened during the Period. We need not worry about if the Claim is presently OPEN or CLOSED
						Select DISTINCT
										Convert(Varchar(50),'') Business_Object_ID
										,MPD.INSRD_CD as  Inward_Risk_Corp_ID
										 ,Convert(Varchar(24),UPPER(MPD.PLCY_NBR)) Inward_Risk_ID
										 ,Year(MPD.INCEPT__1) Inward_Risk_Year 
										 ,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
										 ,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
										 ,MPD.INSRD_CD           Claim_Corp
										 ,MCE.CLM_MSTR_REF as        Claim_ID
										 ,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
										 ,Convert(Varchar(50),isNull(RTRIM(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
										 ,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
 										  ,Convert(Varchar(5),'TBD') Claim_Feature
										  ,Convert(Varchar(1),'U') as Disposition
										  ,Convert(Varchar(6),'OSIIN')  Transaction_Code
										  ,.01 Amount
										  ,Convert(Varchar(3),'USD') Currency_Code
										 --,Convert(Varchar(10),'GENIUS') Transaction_Source
										 ,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
										 --,MPD.RISK_LOC_ST_NAME Risk_Location_State
										 ,IsNull(MPD.RISK_LOC_ST_NAME, 'XXX') Risk_Location_State
										 --,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
										 ,CASE WHEN ISNULL(MPD.RISK_LOC_ST_CD,'XXX') ='Not classified at this level' THEN '-9999' Else ISNULL(MPD.RISK_LOC_ST_CD,'XXX') END Risk_Location_State_Code
										 ,MPD.ASSRD_ST
										 --,MCE.LOSS_AREA_CD Loss_Location
										 ,ISNULL(MCE.LOSS_AREA_CD,'XXX')  Loss_Location
										 ,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
										 ,Convert(Numeric(6,0),'000000') Direct_Entry_Time
										 ,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
										 ,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
										 ,'Reserve' Transaction_Type
										 ,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
										 ,Convert(Numeric(8,0),0) Accounting_Period_End_Date
										 ,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
										 ,Convert(Varchar(5),
											Case
												When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
												Else 'No'
											End
											) UDF_12_ConstructionInd	
										,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
										,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount	
										,MCE.ATTCH_DT Claim_Open_Date
										,CASE When MCE.CLAIM_CLOSED_DATE ='1900-01-01 00:00:00.000' Then NULL Else MCE.CLAIM_CLOSED_DATE END Claim_Close_Date
										,CASE 
											  WHEN MCE.CLM_STATUS_CD = '1' OR MCE.CLM_STATUS_CD = '0' THEN 'OPEN'
											  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
											  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
											  ELSE 'CLOSE'
										END Claim_Present_Status										
										/*,CASE 
										  WHEN CLM_STATUS_CD = 1 OR CLM_STATUS_CD = 0 THEN 'OPEN'
										  WHEN CLM_STATUS_CD = 2 THEN 'REOPEN'
										  WHEN CLM_STATUS_CD = 4 THEN 'CLOSE'
										END Claim_Present_Status*/
										,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
										,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2								
										,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
										--,Convert(Varchar(10),MCE.CLM_SECT_CD) UDF_22_ClaimSection
								  From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
									INNER JOIN ETL.Procede.InwardBridgeSource InwSource -- make sure source was activated
										ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Join to get the Claim Information such as Claim ID, Source etc.
										   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Join to get the Subtreaty allocation and reinsurance designations
											ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Join to get the Inward Risk Limit Amounts
											on PSD.BE_ID = MPD.PLCY_SECT_DET 								                       
									Where 
										MCE.CLM_MSTR_REF <> '-9999'
										And MCE.CLM_SECT <> '$NOOID'
										And MCE.CLAIM_SOURCE = @strSource -- Pick by source
										And 
										(
											(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate)
											OR
											(MCE.CLAIM_CLOSED_DATE >= @dtEDWStartDate And MCE.CLAIM_CLOSED_DATE <= @dtEDWEndDate)
										)
										ORDER BY Convert(Varchar(24),UPPER(MPD.PLCY_NBR))
													
					End
			Else If @strSource = 'Dragon' 
					Begin
						--If the Claim is New and has been Opened during the Said Period, we need to put a filter for ATTCH_DT column.
						--Get all the Claims which opened during the Period. We need not worry about if the Claim is presently OPEN or CLOSED
						Select   DISTINCT
									Convert(Varchar(50),'') Business_Object_ID
									,MPD.INSRD_CD as  Inward_Risk_Corp_ID
									 ,Convert(Varchar(24),UPPER(MPD.PLCY_NBR)) Inward_Risk_ID
									 ,Year(VECM.POLICY_EFFECTIVE_DATE) Inward_Risk_Year -- Updated on 04/26/2010 to use this date.
									,Convert(Varchar(15),VECM.POLICY_EFFECTIVE_DATE,112) Inward_Risk_EffectiveDate
									,Convert(Varchar(15),0) Inward_Risk_EffectiveTime
									,MPD.INSRD_CD           Claim_Corp	
									,MCE.CLM_MSTR_REF as        Claim_ID		 
									 ,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
									 ,Convert(Varchar(50),isNull(RTRIM(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
									 ,Convert(Varchar(50),isNull(REPLACE(UPPER(VECM.DRG_COVERAGE),'&',''),'NOMAP')) Coverage_Sub_Line_Code
									  ,Convert(Varchar(5),'TBD') Claim_Feature
									  ,Convert(Varchar(1),'U') as Disposition
									,Convert(Varchar(6),'OSIIN')  Transaction_Code
									,.01 Amount
									,Convert(Varchar(3),'USD') Currency_Code
									,Convert(Varchar(10),UPPER(MCE.CLAIM_SOURCE)) Transaction_Source
									,MPD.RISK_LOC_ST_NAME Risk_Location_State
									,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
									,MPD.ASSRD_ST
									,MCE.LOSS_AREA_CD Loss_Location	
									,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
									,Convert(Numeric(6,0),'000000') Direct_Entry_Time
									,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
									,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
									,'Reserve' Transaction_Type
									,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
									,Convert(Numeric(8,0),0) Accounting_Period_End_Date
									,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
									,Convert(Varchar(5),
									Case
										When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
										Else 'No'
									End
									) UDF_12_ConstructionInd	
									,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount
									,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount

									,MCE.ATTCH_DT Claim_Open_Date
									,MCE.CLAIM_CLOSED_DATE Claim_Close_Date
									,CASE 
										  WHEN CLM_STATUS_CD = 1 THEN 'OPEN'
										  WHEN CLM_STATUS_CD = 2 THEN 'REOPEN'
										  WHEN CLM_STATUS_CD = 4 THEN 'CLOSE'
									END Claim_Present_Status			
									,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
									,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2	
									,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
									--,Convert(Varchar(10),MCE.CLM_SECT_CD) UDF_22_ClaimSection										
							From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Join to get the Claim Information such as Claim ID, Source etc.
										   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
									Left Outer Join SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER VECM --Join the Original Claim Master to pick transaction level Effective Dates
											on VECM.CLAIMNO = MCE.CLM_MSTR_REF collate SQL_Latin1_General_CP1_CI_AS		
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW ATP  -- Join to get the Subtreaty allocation and reinsurance designations
											on MPD.MSTR_PLCY_CD = ATP.MSTR_PLCY_CD Collate SQL_Latin1_General_CP1_CI_AS	 											   						   
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Join to get the Inward Risk Limit Amounts
											on PSD.BE_ID = MPD.PLCY_SECT_DET
								  Where 
												MCE.CLM_MSTR_REF <> '-9999'
												And MCE.CLM_SECT <> '$NOOID'
											   And MCE.CLAIM_SOURCE = 'iVOS' -- Only Pick IVOS Data
									And 
									(
										(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate)
										OR
										(MCE.CLAIM_CLOSED_DATE >= @dtEDWStartDate And MCE.CLAIM_CLOSED_DATE <= @dtEDWEndDate)
									)
											
							ORDER BY Convert(Varchar(24),UPPER(MPD.PLCY_NBR))
					End
			/**********************************************************/	
			Else If @strSource = 'OPENBOX'
					Begin
						Select DISTINCT
							Convert(Varchar(50),'') Business_Object_ID
							,MPD.INSRD_CD as  Inward_Risk_Corp_ID
							 ,Convert(Varchar(24),UPPER(MPD.PLCY_NBR)) Inward_Risk_ID
							 ,Year(MPD.INCEPT__1) Inward_Risk_Year 
							 ,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
							 ,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
							 ,MPD.INSRD_CD           Claim_Corp
							 ,MCE.CLM_MSTR_REF as        Claim_ID
							 ,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							 ,Convert(Varchar(50),isNull(MPD.PLCY_LOB_CD,'NOMAP')) Coverage_Line_Code
							 ,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
							  ,Convert(Varchar(5),'TBD') Claim_Feature
							  ,Convert(Varchar(1),'U') as Disposition
							  ,Convert(Varchar(6),'OSIIN')  Transaction_Code
							  ,.01 Amount
							  ,Convert(Varchar(3),'USD') Currency_Code
							 ,Convert(Varchar(10),'OBOX') Transaction_Source
							 ,MPD.RISK_LOC_ST_NAME Risk_Location_State
							 ,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
							 ,MPD.ASSRD_ST
							 ,MCE.LOSS_AREA_CD Loss_Location	
							 ,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
							 ,Convert(Numeric(6,0),'000000') Direct_Entry_Time
							 ,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
							 ,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
							 ,'Reserve' Transaction_Type
							 ,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
							 ,Convert(Numeric(8,0),0) Accounting_Period_End_Date
							 ,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							 ,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
							,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
							,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount	
							,MCE.ATTCH_DT Claim_Open_Date
							,MCE.CLAIM_CLOSED_DATE Claim_Close_Date
							,CASE
								WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
								ELSE 'OPEN' End Claim_Present_Status										
							,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
							,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2								
							,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Join to get the Claim Information such as Claim ID, Source etc.
						   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
					Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Join to get the Subtreaty allocation and reinsurance designations
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Join to get the Inward Risk Limit Amounts
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
					Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
							on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD									                       
					Where 
						MCE.CLM_MSTR_REF <> '-9999'
						And MCE.CLM_SECT <> '$NOOID'
						And MCE.CLAIM_SOURCE = 'OPENBOX' -- Only Pick OpenBox
						And 
						(
							(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate)
							OR
							(MCE.CLAIM_CLOSED_DATE >= @dtEDWStartDate And MCE.CLAIM_CLOSED_DATE <= @dtEDWEndDate)
						)
					ORDER BY Convert(Varchar(24),UPPER(MPD.PLCY_NBR))
						
				End

				ELSE IF ( @strSource = 'ALL' )
					Begin
						-- ALL is for everything besides DRAGGON, OPENBOX, GENIUS
						--If the Claim is New and has been Opened during the Said Period, we need to put a filter for ATTCH_DT column.
						--Get all the Claims which opened during the Period. We need not worry about if the Claim is presently OPEN or CLOSED
						Select DISTINCT
										Convert(Varchar(50),'') Business_Object_ID
										,MPD.INSRD_CD as  Inward_Risk_Corp_ID
										 ,Convert(Varchar(24),UPPER(MPD.PLCY_NBR)) Inward_Risk_ID
										 ,Year(MPD.INCEPT__1) Inward_Risk_Year 
										 ,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
										 ,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
										 ,MPD.INSRD_CD           Claim_Corp
										 ,MCE.CLM_MSTR_REF as        Claim_ID
										 ,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
										 ,Convert(Varchar(50),isNull(RTRIM(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
										 ,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
 										  ,Convert(Varchar(5),'TBD') Claim_Feature
										  ,Convert(Varchar(1),'U') as Disposition
										  ,Convert(Varchar(6),'OSIIN')  Transaction_Code
										  ,.01 Amount
										  ,Convert(Varchar(3),'USD') Currency_Code
										 --,Convert(Varchar(10),'GENIUS') Transaction_Source
										 ,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
										 ,MPD.RISK_LOC_ST_NAME Risk_Location_State
										 ,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
										 ,MPD.ASSRD_ST
										 ,MCE.LOSS_AREA_CD Loss_Location	
										 ,Convert(Numeric(8,0),Convert(Varchar(4),Year(@dtEDWEndDate)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) + Convert(Varchar(2),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Day(@dtEDWEndDate))),2))) Direct_Entry_Date
										 ,Convert(Numeric(6,0),'000000') Direct_Entry_Time
										 ,Convert(Numeric(4,0),Year(@dtEDWEndDate)) F_Booking_Period_Year
										 ,Convert(Numeric(2,0),Right(Convert(Varchar(4),'0' + Convert(Varchar(2),Month(@dtEDWEndDate))),2)) F_Booking_Period_Period
										 ,'Reserve' Transaction_Type
										 ,Convert(Numeric(8,0),0) Accounting_Period_Start_Date
										 ,Convert(Numeric(8,0),0) Accounting_Period_End_Date
										 ,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
										 ,Convert(Varchar(5),
											Case
												When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
												Else 'No'
											End
											) UDF_12_ConstructionInd	
										,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
										,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount	
										,MCE.ATTCH_DT Claim_Open_Date
										,CASE When MCE.CLAIM_CLOSED_DATE ='1900-01-01 00:00:00.000' Then NULL Else MCE.CLAIM_CLOSED_DATE END Claim_Close_Date
										,CASE 
											  WHEN MCE.CLM_STATUS_CD = '1' OR MCE.CLM_STATUS_CD = '0' THEN 'OPEN'
											  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
											  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
										END Claim_Present_Status										
										,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
										,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2								
										,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
										--,Convert(Varchar(10),MCE.CLM_SECT_CD) UDF_22_ClaimSection
								  From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
									INNER JOIN ETL.Procede.InwardBridgeSource InwSource -- make sure source was activated
										ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
											AND InwSource.[ActiveFlag] =1 AND InwardBridgeSourceID NOT IN (1,2,3) -- exclude Dragon, Genius, OpenBox
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Join to get the Claim Information such as Claim ID, Source etc.
										   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Join to get the Subtreaty allocation and reinsurance designations
											ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Join to get the Inward Risk Limit Amounts
											on PSD.BE_ID = MPD.PLCY_SECT_DET 								                       
									Where 
										MCE.CLM_MSTR_REF <> '-9999'
										And MCE.CLM_SECT <> '$NOOID'
										--And MCE.CLAIM_SOURCE = @strSource -- Pick by source
										And MCE.CLAIM_SOURCE collate SQL_Latin1_General_CP1_CI_AS  = InwSource.InwardBridgeSource_EDW
										And 
										(
											(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate)
											OR
											(MCE.CLAIM_CLOSED_DATE >= @dtEDWStartDate And MCE.CLAIM_CLOSED_DATE <= @dtEDWEndDate)
										)
										ORDER BY Convert(Varchar(24),UPPER(MPD.PLCY_NBR))
													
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

