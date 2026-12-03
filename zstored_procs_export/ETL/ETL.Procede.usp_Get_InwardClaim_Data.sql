-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardClaim_Data


CREATE Procedure Procede.usp_Get_InwardClaim_Data
	(
		@strSource Varchar(10),
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardClaim_Data
* Description: Gets the EDW Data for Inward Claims based on the Source being Passed
* Input Parameters:	@strSource, @dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardClaim_Data @strSource = 'Genius',@dtEDWStartDate = '01-Jan-2010',@dtEDWEndDate = '31-Jan-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 04/09/10	Vikram Bade			2.00			Changed to Stored Procedure
* 04/26/10	Vikram Bade			2.01			Updated Inward Profit Center to use MPD.BRANCH_CD for both Genius and IVos Claim  Data
*												Dragon: Updated the Inward Risk Effective Date to use POLICY_EFFECTIVE_DATE From SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER VECM
*												instead of MPD.INCEPT__1
*												Genius: Used the ATT_PLCY table to get the Inception date on the day when the claim was entered
* 04/27/10	Vikram Bade			2.02			For now, the discovery date is being made same as claims made date instead of usign getdate()
* 05/07/10	Vikram Bade			2.03			Added the Inward Risk Form Code (Claims Made or Occurence) in Select Query using the column MPD.PLCY_COV_TYPE_CD
*												For GENIUS, Claims Made Date and Loss Date are SAME, updated the Claims Made Column to ACCIDENT_DATE
*													--When we get the data from Staging, we will have a CASE Statement to send or NOT send Claims Made DAte based on Form Code
* 05/10/10	Vikram Bade			2.04			CAT Code logic for GENIUS has been updated to ingore LVL1 CAT code for General Casuality Policies
* 05/11/10	Vikram Bade			2.50			The Following Updates were made for GENIUS LOGIC:
*													1. There were Claims Rejected because Inward Risks Did not Exist. The Inward Risks were NOT sent as They did not have Premium Records 
*													2. Tom advised to apply the below Logic for such Scenarios: Do Not Send Claims IF
*														A. Policy does not have any premium transactions AND
*															i. Claim Does not have any Loss Transactions but only has a Claim record
*															ii. Claim Does have any Loss Transactions BUT THEY SUM UP TO 0
*													3. This is implemented using two additional Update Statements on the Temp Table #GENIUS_Claims
*													4. First Update Statement checks if the Policy has ANY Premium Records and sets the Flag
*													5. Second Update Statement checks if the Claims have any Loss Transactions and gets the Paid and Reserve Sums
* 06/09/10	Vikram Bade			2.51			As advised by Dominick, if the CAT code is not there or its -9999, send a Blank. This is applicable for both Genius and Dragon.
*												Instead of sending %TBD%, just send TBD
* 06/28/10	Vikram Bade			2.52			IF Required, we need to get another 4 Columns as part of the Bridge. Yet to be confirmed by Carolyn
* 07/07/10	Vikram Bade			2.53			Added Claim Status as part of the Inward Claim Bridge
* 07/20/10	Vikram Bade			2.54			Added Sub Treaty Allocation for DRAGON by using the SRC_DRW_DB table. Will update it to EDW PREPROD table once this column gets added.
* 07/22/10	Vikram Bade			2.55			Added Type of Organiztion for DRAGON by using the ATT_PLCY_EDW table. This will be sent as UDF5
* 07/26/10	Vikram Bade			3.00			IMPORTANT UPDATE:
												GENIUS: After discussing with JIM, we will use the Latest Eff and Exp date from MPD for Genius Risk Bridge. Based on how Batch Calc Runs, this will be re-visited.
* 10/15/10	Vikram Bade			3.01			Added Claimant_ID to the Inward Bridge as per analysis of Outward Bridge
* 10/21/10	Vikram Bade			3.01			Origin_Code WILL GO AS DRAGON OR GENIUS TO IDENTIFY THE SOURCE SYSTEM
* 11/17/10	Vikram Bade			3.02			CR5 - Add Account Executive, use MPD.Assrd_Legal_name to derive the Account Executive.
* 11/18/10	Vikram Bade			3.03			CR6 - As the data is now available in EDW, we can use SUBTREATYALLOC column from ATT_PLCY_EDW
* 11/19/10	Vikram Bade			3.04			CR10 - As the data is now available in EDW, we can use CONSTRUCTION column from ATT_PLCY_EDW
* 12/01/10	Vikram Bade			3.05			CR7 - Add ReInsurance Designation. EDW has Description, if they have Code, we need to pick up the code
* 06/16/11	Vikram Bade			3.10			Added Public/Private Flag as UDF_1_Financial_Type to the Bridge
* 06/22/11	Vikram Bade			3.11			CLM_STATUS_CD has CHAR values, so had to make them CHAR in CASE Statement
* 11/15/11	Vikram Bade			3.12			Updated Origin Code to have MCE.CLAIM_SOURCE similar to Claim Source and made this UPPER CASE.
* 11/30/11	Vikram Bade			3.13			Added Product Line to the Output as this will be used to decide the Account Executive.
* 02/21/12	Vikram Bade			4.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 01/24/13	Vikram Bade			5.00			Removed the Logic on Genius to check for Prem/Loss
* 05/11/13	Vikram Bade			6.00			Added the If Statement for OPENBOX
* 05/01/14  MAS					6.01			Modified Claim Status for OPENBOX
* 09/10/15  MAS					6.02			Exclude ceded procede transactions from check to reduce number of claims loaded
* 11/24/14	MAS					6.03			Remove SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER table from Join
* 04/10/19  MAS									Replaced join to the ATT_Claimant table with MCE values
* 08/10/22  MAS									EBAO
* 19/03/25 MAS									Allowing MMI product dept
* 08/09/25  RMG							DENG-192 Arrow APAC To Launch Genius Product(Marine) - Test Load In Procede. CCB-14197.
*                           Added temp table/union for ebao
* 10/01/25 Punna            CSD-699 Added temp table/union for ebao-NA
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
		IF @strSource = 'ALL'
		BEGIN
			;With CTE as
				(Select 
					--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
					ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
					,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID --Applicable for DRAGON: Combination of D + CLAIM_ID + CLAIMANT_ID
					, 'A' as Action_Code
					,MPD.INSRD_CD Corp_Paper_ID
					,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
					,CASE RTRIM(MPD.POLICY_SOURCE) 
					--OPENBOX  different
					WHEN 'OPENBOX ' THEN Convert(Varchar(6),'Claim') 
					ELSE Convert(Varchar(6),ACT.BE_NAME) END Claim_Type
					,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
					,'000000' Claim_Program_Code -- DUMMY - Has Lookup
					,CASE RTRIM(MPD.POLICY_SOURCE) 
					--OPENBOX  different
					WHEN 'OPENBOX ' THEN Convert(Varchar(50),MCE.LB_NAME)
					ELSE Convert(Varchar(50),IsNull(MCE.CLAIMANT_NAME, 'Uncoded')) END Claimant_Name

					--WHEN 'DRAGON' THEN 'IVOS' ELSE UPPER(InwardBridgeSource_Procede)END ) Origin_Code
					,Convert(varchar(6)
            ,CASE
              WHEN RTRIM(MPD.POLICY_SOURCE) = 'DRAGON' AND MCE.CLAIM_SOURCE = 'EBAO NA' THEN 'EBAONA'
			  WHEN RTRIM(MPD.POLICY_SOURCE) = 'DRAGON' THEN 'IVOS'
              WHEN RTRIM(MPD.POLICY_SOURCE) = 'GENIUS' AND MCE.CLAIM_SOURCE = 'EBAO' THEN 'EBAO'
              ELSE UPPER(InwardBridgeSource_Procede)
          END ) Origin_Code
					,'000000' Coverage_Code -- DUMMY - Has Lookup
					--,Convert(Varchar(50),ALC.LOSS_CAUSE_CD) Peril_Code
					,CASE MPD.POLICY_SOURCE 
					--use lookup for OPENBOX  ONLY
					WHEN 'OPENBOX ' THEN
					 Convert(Varchar(50),OBRiskCode.RiskCode) collate Latin1_General_CI_AI
					ELSE Convert(Varchar(50),ALC.LOSS_CAUSE_CD) END Peril_Code
					,'BAD' Kind_Of_Loss_Code -- DUMMY - May have Lookup
					,Convert(Varchar(15),
						Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
						,112) Discovery_Date --Discovery Date is OPTIONAL
					,Replace(Convert(Varchar(15),
					Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
					,108),':','') Discovery_Time --Discovery Date is OPTIONAL
					
					,Convert(Varchar(80),isNull(MCE.LOSS_AREA_NAME,'N/A') ) Loss_Location
					,Convert(Varchar(100),isNull(MCE.LOSS_CAUSE_NAME,'N/A')) Loss_Description
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Loss_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Loss_Time -- Check the ISNULL
					
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Claims_Made_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Claims_Made_Time -- Check the isNULL
					,CASE RTRIM(MPD.POLICY_SOURCE) 
					--DRAGON ONLY
					WHEN 'DRAGON' THEN Convert(Varchar(255),
						Case
						When Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','') = '' Then '-9999'
						Else Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','')
						End)
					ELSE Convert(Varchar(255),
						Case
						When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
						Case
							When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
							Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
						End
						
						Else
						Case
							When Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','') = '' Then '-9999'
							Else Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','')
						End
					End
					) END
					Catastrophe_Code
					
					, CASE RTRIM(MPD.POLICY_SOURCE )
					--DRAGON ONLY
					WHEN 'DRAGON' THEN 
					Convert(Varchar(5),Case
						When MCE.MASTERCLAIM = 'Y' Then 'CLM'
						When MCE.MasterClaim = 'N' And MCE.MASTER_CLAIM_NUMBER is NOT NULL Then 'CLM'
						Else NULL
						End) 
					ELSE 
					Convert(Varchar(5),NULL) END  Aggregate_Basis
					, CASE MPD.POLICY_SOURCE 
					--DRAGON ONLY
					WHEN 'DRAGON ' THEN 
					Convert(Varchar(20),Case
						When MCE.MasterClaim = 'Y' Then SubString(MCE.CLM_MSTR_REF,1,CharIndex('-',MCE.CLM_MSTR_REF,1)-2)
						When MCE.MasterClaim = 'N' And MCE.MASTER_CLAIM_NUMBER is NOT NULL Then MCE.MASTER_CLAIM_NUMBER
						Else NULL
					End) 
					ELSE Convert(Varchar(20),NULL)  END Group_Name
					,MPD.INSRD_CD Inward_Risk_Corp_Code
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Year(ATP.INCEPT__1) Inward_Risk_Year 
					,Convert(Varchar(15),ATP.INCEPT__1,112) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
					,Convert(Varchar(5),'TBD') 'Feature'
					,'U' 'Disposition'
					,Convert(varchar(10),
					CASE MPD.POLICY_SOURCE 					
					WHEN 'OPENBOX' THEN 'OBOX' ELSE UPPER(MCE.CLAIM_SOURCE)  END ) Claim_Source
					,'NULL' Inward_Coverage_Type -- DUMMY
					,'USA' Ceding_Company_Location -- DUMMY
					,'NULL' Underwriting_Risk_Location -- DUMMY
					,MPD.BRANCH_CD Inward_Profit_Center
					,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
					,MPD.MSTR_PLCY_CD
					,MPD.PLCY_COV_TYPE_CD -- Used to know if this is Claims Made or Occurance Policies
					, CASE MPD.POLICY_SOURCE 
					--OPENBOX  ONLY
					WHEN 'OPENBOX ' THEN 
					CASE
						WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
						ELSE 'OPEN' End 
					ELSE
					CASE 
						  WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
						  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
						  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
						  ELSE 'CLOSE'
					END  END CLAIM_STATUS
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					, CASE MPD.POLICY_SOURCE 
					--DRAGON ONLY
					WHEN 'DRAGON ' THEN 
					Convert(Varchar(5),ATP.DR_TYPEOFORGID) 
					ELSE Convert(Varchar(5),NULL) END UDF_5_TypeOfOrig	
					,CASE MPD.POLICY_SOURCE 
					--OPENBOX  ONLY
						WHEN 'OPENBOX ' THEN 
						Convert(Varchar(10),MCE.LB_CD) 
						ELSE 
						Convert(Varchar(10),IsNull(MCE.CLMT_CODE,'-9999')) END Claimant_ID 	
					,Convert(Varchar(50),lTrim(MPD.ASSRD_LEGAL_NM)) ASSURED_NAME				
					,Convert(Varchar(5),
						Case
							When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
							Else 'No'
						End
						) UDF_12_ConstructionInd
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2
					,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
					,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
				From EDW_Preprod.dbo.MAP_POLICY_DIRECT MPD
						--get only active sources 
							INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
								ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
								AND InwSource.ActiveFlag_Claims =1 AND InwardBridgeSource_EDW<> 'PREMIUM'
							Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
								on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
							Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
								on RDC.CLM_SECT_OID = MCE.BE_ID
							Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
								on ACT.BE_ID = MCE.CLM_TYP
							Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE_EDW ALC -- Get Cause of Loss
								on ALC.BE_ID = MCE.LOSS_CAUSE 
							--Left Outer Join EDW_Preprod.dbo.ATT_CLAIMANT_EDW AC -- Get Claimant Information
							--	on AC.BE_ID = MCE.CLAIMANT
							Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
									 on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
							Left Outer Join EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OBRiskCode
								on OBRiskCode.PolicyNumber = MPD.PLCY_NBR
							Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
								on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD		
							 
							Where ACT.END_DATE = '12/31/9999'
								  And  MCE.CLM_MSTR_REF <> '-9999'
								  And MCE.CLM_SECT <> '$NOOID'
								  And ALC.END_DATE = '12/31/9999'
								 -- And (AC.END_DATE = '12/31/9999' OR  AC.END_DATE IS NULL)
								  And ISNull( RDC.CEDED_MSTR_PLCY_OID, '9033237') ='9033237' --exclude ceded
								  And (
										(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into iVOS
										OR
										(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
									)		

				UNION ALL --PREMIUM claims
  
					SELECT
				--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
					ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
					,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID --Applicable for DRAGON: Combination of D + CLAIM_ID + CLAIMANT_ID
					, 'A' as Action_Code
					,MPD.INSRD_CD Corp_Paper_ID
					,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
					,Convert(Varchar(6),ACT.BE_NAME) Claim_Type
					,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
					,'000000' Claim_Program_Code -- DUMMY - Has Lookup
					,Convert(Varchar(50),IsNull(MCE.CLAIMANT_NAME, 'Uncoded')) Claimant_Name
					,UPPER(CASE MCE.CLAIM_SOURCE WHEN 'eBao' THEN 'ebao' ELSE InwardBridgeSource_Procede END ) Origin_Code
					--,UPPER(InwardBridgeSource_Procede) Origin_Code
					,'000000' Coverage_Code -- DUMMY - Has Lookup
					,Convert(Varchar(50),ALC.LOSS_CAUSE_CD) Peril_Code
					,'BAD' Kind_Of_Loss_Code -- DUMMY - May have Lookup
					,Convert(Varchar(15),
						Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
						,112) Discovery_Date --Discovery Date is OPTIONAL
					,Replace(Convert(Varchar(15),
					Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
					,108),':','') Discovery_Time --Discovery Date is OPTIONAL
					
					,Convert(Varchar(80),isNull(MCE.LOSS_AREA_NAME,'N/A') ) Loss_Location
					,Convert(Varchar(100),isNull(MCE.LOSS_CAUSE_NAME,'N/A')) Loss_Description
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Loss_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Loss_Time -- Check the ISNULL
					
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Claims_Made_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Claims_Made_Time -- Check the isNULL
					, Convert(Varchar(255),
						Case
						When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
						Case
							When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
							Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
						End
						
						Else
						Case
							When Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','') = '' Then '-9999'
							Else Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','')
						End
					End
					) Catastrophe_Code
					
					, Convert(Varchar(5),NULL)   Aggregate_Basis
					,  Convert(Varchar(20),NULL)  Group_Name
					,MPD.INSRD_CD Inward_Risk_Corp_Code
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Year(MPD.INCEPT__1) Inward_Risk_Year 
					,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
					,Convert(Varchar(5),'TBD') 'Feature'
					,'U' 'Disposition'
					,Convert(varchar(10),UPPER(MCE.CLAIM_SOURCE)  ) Claim_Source
					,'NULL' Inward_Coverage_Type -- DUMMY
					,'USA' Ceding_Company_Location -- DUMMY
					,'NULL' Underwriting_Risk_Location -- DUMMY
					,MPD.BRANCH_CD Inward_Profit_Center
					,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
					,MPD.MSTR_PLCY_CD
					,MPD.PLCY_COV_TYPE_CD -- Used to know if this is Claims Made or Occurance Policies
					, CASE 
						  WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
						  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
						  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
						   WHEN MCE.CLM_STATUS_CD = 'Closed' THEN 'CLOSE'
						  ELSE 'CLOSE'
					END   CLAIM_STATUS
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					,Convert(Varchar(5),NULL)  UDF_5_TypeOfOrig	
					,Convert(Varchar(10),IsNull(MCE.CLMT_CODE,'-9999'))  Claimant_ID 	
					,Convert(Varchar(50),lTrim(MPD.ASSRD_LEGAL_NM)) ASSURED_NAME				
					,Convert(Varchar(5),
						Case
							When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
							Else 'No'
						End
						) UDF_12_ConstructionInd
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2
					,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
					,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
				From EDW_Preprod.dbo.MAP_POLICY_DIRECT MPD
  					--get only active sources 
							INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
								ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
									AND InwSource.ActiveFlag_Claims =1 
									AND InwardBridgeSource_EDW= 'PREMIUM'
  							Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
								on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
							Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
								on RDC.CLM_SECT_OID = MCE.BE_ID
							Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
								on ACT.BE_ID = MCE.CLM_TYP
							Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE_EDW ALC -- Get Cause of Loss
								on ALC.BE_ID = MCE.LOSS_CAUSE 
							Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
									 on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
								 
							Where (MPD.INCEPT__1 >= '04/01/2020' ) AND 
							(MPD.PLCY_PROD_DEPT_CD IN ('C8','C8H','CMOT','CWC','CP1','C8FAS','C8L'
							,'PP2','C2','C4PA','CP2','CEAR','P1','PP1','C1','C3','MIP') ) AND
							
							ACT.END_DATE = '12/31/9999'
								  And  MCE.CLM_MSTR_REF <> '-9999'
								  And MCE.CLM_SECT <> '$NOOID'
								  And ALC.END_DATE = '12/31/9999'
								 -- And (AC.END_DATE = '12/31/9999' OR  AC.END_DATE IS NULL)
								  And ISNull( RDC.CEDED_MSTR_PLCY_OID, '9033237') ='9033237' --exclude ceded
								  And (
										(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into iVOS
										OR
										(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
									  )
							)
					
			Select 
				  [RowNumb]
				  ,[Business_Object_ID]
				  ,[Action_Code]
				  ,[Corp_Paper_ID]
				  ,[Claim_ID]
				  ,[Claim_Type]
				  ,[Currency]
				  ,[Claim_Program_Code]
				  ,[Claimant_Name]
				  ,[Origin_Code]
				  ,[Coverage_Code]
				  ,[Peril_Code]
				  ,[Kind_Of_Loss_Code]
				  ,[Discovery_Date]
				  ,[Discovery_Time]
				  ,[Loss_Location]
				  ,[Loss_Description]
				  ,[Loss_Date]
				  ,[Loss_Time]
				  ,[Claims_Made_Date]
				  ,[Claims_Made_Time]
				  ,Convert(Varchar(255),Case
					When [Catastrophe_Code] Like ',%,' Then SUBSTRING(SUBSTRING(Catastrophe_Code,2,len(Catastrophe_Code)),1,len(SUBSTRING(Catastrophe_Code,2,len(Catastrophe_Code)))-1)
						Else Catastrophe_Code
				  End) [Catastrophe_Code]
				  ,[Aggregate_Basis]
				  ,[Group_Name]
				  ,[Inward_Risk_Corp_Code]
				  ,[Inward_Risk_ID]
				  ,[Inward_Risk_Year]
				  ,[Inward_Risk_EffectiveDate]
				  ,[Inward_Risk_EffectiveTime]
				  ,[Feature]
				  ,[Disposition]
				  ,[Claim_Source]
				  ,[Inward_Coverage_Type]
				  ,[Ceding_Company_Location]
				  ,[Underwriting_Risk_Location]
				  ,[Inward_Profit_Center]
				  ,PLCY_COV_TYPE_CD
				  ,1 PREM_FLAG
				  ,0 Loss_Count
				  ,0 RES_AMT
				  ,0 PD_AMT
				  ,CLAIM_STATUS
				  ,EDW_UDF_6_Treaty_Alloc
				  ,UDF_5_TypeOfOrig
				  ,'Direct' DataSrc
				  ,Claimant_ID
				  ,ASSURED_NAME
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2
				  ,UDF_1_Financial_Type
				  ,Product_Line
				From CTE Where RowNumb = 1
				
			END	
		
		ELSE If @strSource = 'PREMIUM'
		--special handling for Premium
			BEGIN
			;WITH CTE AS
			(
						Select
					--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
					ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
					,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID --Applicable for DRAGON: Combination of D + CLAIM_ID + CLAIMANT_ID
					, 'A' as Action_Code
					,MPD.INSRD_CD Corp_Paper_ID
					,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
					,Convert(Varchar(6),ACT.BE_NAME) Claim_Type
					,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
					,'000000' Claim_Program_Code -- DUMMY - Has Lookup
					,Convert(Varchar(50),IsNull(MCE.CLAIMANT_NAME, 'Uncoded')) Claimant_Name
					,UPPER(InwardBridgeSource_Procede) Origin_Code
					,'000000' Coverage_Code -- DUMMY - Has Lookup
					,Convert(Varchar(50),ALC.LOSS_CAUSE_CD) Peril_Code
					,'BAD' Kind_Of_Loss_Code -- DUMMY - May have Lookup
					,Convert(Varchar(15),
						Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
						,112) Discovery_Date --Discovery Date is OPTIONAL
					,Replace(Convert(Varchar(15),
					Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
					,108),':','') Discovery_Time --Discovery Date is OPTIONAL
					
					,Convert(Varchar(80),isNull(MCE.LOSS_AREA_NAME,'N/A') ) Loss_Location
					,Convert(Varchar(100),isNull(MCE.LOSS_CAUSE_NAME,'N/A')) Loss_Description
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Loss_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Loss_Time -- Check the ISNULL
					
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Claims_Made_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Claims_Made_Time -- Check the isNULL
					, Convert(Varchar(255),
						Case
						When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
						Case
							When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
							Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
						End
						
						Else
						Case
							When Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','') = '' Then '-9999'
							Else Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','')
						End
					End
					) Catastrophe_Code
					
					, Convert(Varchar(5),NULL)   Aggregate_Basis
					,  Convert(Varchar(20),NULL)  Group_Name
					,MPD.INSRD_CD Inward_Risk_Corp_Code
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Year(MPD.INCEPT__1) Inward_Risk_Year 
					,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
					,Convert(Varchar(5),'TBD') 'Feature'
					,'U' 'Disposition'
					,Convert(varchar(10),UPPER(MCE.CLAIM_SOURCE)  ) Claim_Source
					,'NULL' Inward_Coverage_Type -- DUMMY
					,'USA' Ceding_Company_Location -- DUMMY
					,'NULL' Underwriting_Risk_Location -- DUMMY
					,MPD.BRANCH_CD Inward_Profit_Center
					,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
					,MPD.MSTR_PLCY_CD
					,MPD.PLCY_COV_TYPE_CD -- Used to know if this is Claims Made or Occurance Policies
					, CASE 
						  WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
						  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
						  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
						  ELSE 'CLOSE'
					END   CLAIM_STATUS
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					,Convert(Varchar(5),NULL)  UDF_5_TypeOfOrig	
					,Convert(Varchar(10),IsNull(MCE.CLMT_CODE,'-9999'))  Claimant_ID 	
					,Convert(Varchar(50),lTrim(MPD.ASSRD_LEGAL_NM)) ASSURED_NAME				
					,Convert(Varchar(5),
						Case
							When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
							Else 'No'
						End
						) UDF_12_ConstructionInd
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2
					,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
					,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
				From EDW_Preprod.dbo.MAP_POLICY_DIRECT MPD
						--get only active sources 
							INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
								ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
									AND InwSource.ActiveFlag_Claims =1 
									AND InwardBridgeSource_EDW= 'PREMIUM'
							Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
								on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
							Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
								on RDC.CLM_SECT_OID = MCE.BE_ID
							Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
								on ACT.BE_ID = MCE.CLM_TYP
							Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE_EDW ALC -- Get Cause of Loss
								on ALC.BE_ID = MCE.LOSS_CAUSE 
							Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
									 on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
							 
							Where (MPD.INCEPT__1 >= '04/01/2020' ) AND 
							(MPD.PLCY_PROD_DEPT_CD IN ('C8','C8H','CMOT','CWC','CP1','C8FAS','C8L','PP2','C2','C4PA','CP2','CEAR','P1') ) AND
							ACT.END_DATE = '12/31/9999'
								  And  MCE.CLM_MSTR_REF <> '-9999'
								  And MCE.CLM_SECT <> '$NOOID'
								  And ALC.END_DATE = '12/31/9999'
								 -- And (AC.END_DATE = '12/31/9999' OR  AC.END_DATE IS NULL)
								  And ISNull( RDC.CEDED_MSTR_PLCY_OID, '9033237') ='9033237' --exclude ceded
								  
                  And (
										(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into iVOS
										OR
										(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
									  )
		

					)
					
			Select 
				  [RowNumb]
				  ,[Business_Object_ID]
				  ,[Action_Code]
				  ,[Corp_Paper_ID]
				  ,[Claim_ID]
				  ,[Claim_Type]
				  ,[Currency]
				  ,[Claim_Program_Code]
				  ,[Claimant_Name]
				  ,[Origin_Code]
				  ,[Coverage_Code]
				  ,[Peril_Code]
				  ,[Kind_Of_Loss_Code]
				  ,[Discovery_Date]
				  ,[Discovery_Time]
				  ,[Loss_Location]
				  ,[Loss_Description]
				  ,[Loss_Date]
				  ,[Loss_Time]
				  ,[Claims_Made_Date]
				  ,[Claims_Made_Time]
				  ,Convert(Varchar(255),Case
					When [Catastrophe_Code] Like ',%,' Then SUBSTRING(SUBSTRING(Catastrophe_Code,2,len(Catastrophe_Code)),1,len(SUBSTRING(Catastrophe_Code,2,len(Catastrophe_Code)))-1)
						Else Catastrophe_Code
				  End) [Catastrophe_Code]
				  ,[Aggregate_Basis]
				  ,[Group_Name]
				  ,[Inward_Risk_Corp_Code]
				  ,[Inward_Risk_ID]
				  ,[Inward_Risk_Year]
				  ,[Inward_Risk_EffectiveDate]
				  ,[Inward_Risk_EffectiveTime]
				  ,[Feature]
				  ,[Disposition]
				  ,[Claim_Source]
				  ,[Inward_Coverage_Type]
				  ,[Ceding_Company_Location]
				  ,[Underwriting_Risk_Location]
				  ,[Inward_Profit_Center]
				  ,PLCY_COV_TYPE_CD
				  ,1 PREM_FLAG
				  ,0 Loss_Count
				  ,0 RES_AMT
				  ,0 PD_AMT
				  ,CLAIM_STATUS
				  ,EDW_UDF_6_Treaty_Alloc
				  ,UDF_5_TypeOfOrig
				  ,'Direct' DataSrc
				  ,Claimant_ID
				  ,ASSURED_NAME
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2
				  ,UDF_1_Financial_Type
				  ,Product_Line
				From CTE Where RowNumb = 1
		END
		ELSE

			BEGIN

			;With CTE as
				(Select
					--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
					ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
					,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID --Applicable for DRAGON: Combination of D + CLAIM_ID + CLAIMANT_ID
					, 'A' as Action_Code
					,MPD.INSRD_CD Corp_Paper_ID
					,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
					,CASE MPD.POLICY_SOURCE 
					--OPENBOX  ONLY
					WHEN 'OPENBOX ' THEN Convert(Varchar(6),'Claim') 
					ELSE Convert(Varchar(6),ACT.BE_NAME) END Claim_Type
					,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
					,'000000' Claim_Program_Code -- DUMMY - Has Lookup
					,CASE MPD.POLICY_SOURCE 
					--OPENBOX  ONLY
					WHEN 'OPENBOX ' THEN Convert(Varchar(50),MCE.LB_NAME)
					ELSE Convert(Varchar(50),IsNull(MCE.CLAIMANT_NAME,'Uncoded')) END Claimant_Name
					,Convert(varchar(6),CASE RTRIM(MPD.POLICY_SOURCE) 
					WHEN 'DRAGON' THEN IIF(MCE.CLAIM_SOURCE = 'EBAO NA','EBAONA','IVOS') ELSE UPPER(InwardBridgeSource_Procede)END ) Origin_Code
					,'000000' Coverage_Code -- DUMMY - Has Lookup
					--,Convert(Varchar(50),ALC.LOSS_CAUSE_CD) Peril_Code
					,CASE MPD.POLICY_SOURCE 
					--use lookup for OPENBOX  ONLY
					WHEN 'OPENBOX ' THEN
					Convert(Varchar(50),OBRiskCode.RiskCode) collate Latin1_General_CI_AI
					ELSE Convert(Varchar(50),ALC.LOSS_CAUSE_CD) END Peril_Code --- OB logic
					,'BAD' Kind_Of_Loss_Code -- DUMMY - May have Lookup
					,Convert(Varchar(15),
						Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
						,112) Discovery_Date --Discovery Date is OPTIONAL
					,Replace(Convert(Varchar(15),
					Case  
							When MCE.ADVSD_DT is NULL Then MCE.ACCIDENT_DATE
							Else MCE.ADVSD_DT
						End
					,108),':','') Discovery_Time --Discovery Date is OPTIONAL
					
					,Convert(Varchar(80),MCE.LOSS_AREA_NAME) Loss_Location
					,Convert(Varchar(100),MCE.LOSS_CAUSE_NAME) Loss_Description
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Loss_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Loss_Time -- Check the ISNULL
					
					,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Claims_Made_Date -- Check the ISNULL
					,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Claims_Made_Time -- Check the isNULL
					,CASE MPD.POLICY_SOURCE 
					--DRAGON ONLY
					WHEN 'DRAGON ' THEN Convert(Varchar(255),
						Case
						When Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
						Else Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','')
						End)
					ELSE Convert(Varchar(255),
						Case
						When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
						Case
							When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
							Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
						End
						
						Else
						Case
							When Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','') = '' Then '-9999'
							Else Replace(Replace(isNull(MCE.LVL1_CAT_CD, '-9999') + ',' + isNull(MCE.LVL2_CAT_CD, '-9999') + ',' + isNull(MCE.LVL3_CAT_CD, '-9999'),'-9999',''),',,','')
						End
					End
					) END
					Catastrophe_Code
					
					, CASE MPD.POLICY_SOURCE 
					--DRAGON ONLY
					WHEN 'DRAGON ' THEN 
					Convert(Varchar(5),Case
						When MCE.MASTERCLAIM = 'Y' Then 'CLM'
						When MCE.MasterClaim = 'N' And MCE.MASTER_CLAIM_NUMBER is NOT NULL Then 'CLM'
						Else NULL
						End) 
					ELSE 
					Convert(Varchar(5),NULL) END  Aggregate_Basis
					, CASE MPD.POLICY_SOURCE 
					--DRAGON ONLY
					WHEN 'DRAGON ' THEN 
					Convert(Varchar(20),Case
						When MCE.MasterClaim = 'Y' Then SubString(MCE.CLM_MSTR_REF,1,CharIndex('-',MCE.CLM_MSTR_REF,1)-2)
						When MCE.MasterClaim = 'N' And MCE.MASTER_CLAIM_NUMBER is NOT NULL Then MCE.MASTER_CLAIM_NUMBER
						Else NULL
					End) 
					ELSE Convert(Varchar(20),NULL)  END Group_Name
					,MPD.INSRD_CD Inward_Risk_Corp_Code
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Year(MPD.INCEPT__1) Inward_Risk_Year 
					,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
					,Convert(Varchar(5),'TBD') 'Feature'
					,'U' 'Disposition'
					,Convert(varchar(10),
					CASE MPD.POLICY_SOURCE 					
					WHEN 'OPENBOX' THEN 'OBOX' ELSE UPPER(MCE.CLAIM_SOURCE)  END ) Claim_Source
					,'NULL' Inward_Coverage_Type -- DUMMY
					,'USA' Ceding_Company_Location -- DUMMY
					,'NULL' Underwriting_Risk_Location -- DUMMY
					,MPD.BRANCH_CD Inward_Profit_Center
					,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
					,MPD.MSTR_PLCY_CD
					,MPD.PLCY_COV_TYPE_CD -- Used to know if this is Claims Made or Occurance Policies
					, CASE MPD.POLICY_SOURCE 
					--OPENBOX  ONLY
					WHEN 'OPENBOX ' THEN 
					CASE
						WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
						ELSE 'OPEN' End 
					ELSE
					CASE 
						  WHEN MCE.CLM_STATUS_CD = '1' THEN 'OPEN'
						  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
						  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
					END  END CLAIM_STATUS
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					, CASE MPD.POLICY_SOURCE 
					--DRAGON ONLY
					WHEN 'DRAGON ' THEN 
					Convert(Varchar(5),ATP.DR_TYPEOFORGID) 
					ELSE Convert(Varchar(5),NULL) END UDF_5_TypeOfOrig	
					,CASE MPD.POLICY_SOURCE 
						WHEN 'OPENBOX ' THEN 
						Convert(Varchar(10),MCE.LB_CD) --OPENBOX  ONLY
						ELSE 
						Convert(Varchar(10),IsNull(MCE.CLMT_CODE,'-9999')) END Claimant_ID 	
					,Convert(Varchar(50),lTrim(MPD.ASSRD_LEGAL_NM)) ASSURED_NAME				
					,Convert(Varchar(5),
						Case
							When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
							Else 'No'
						End
						) UDF_12_ConstructionInd
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
					,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2
					,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
					,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
				From EDW_Preprod.dbo.MAP_POLICY_DIRECT MPD
				--get only active sources 
				INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
					ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
					AND InwSource.ActiveFlag_Claims =1 AND InwardBridgeSource_EDW<> 'PREMIUM'
				Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
					on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
				Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
					on RDC.CLM_SECT_OID = MCE.BE_ID
				Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
					on ACT.BE_ID = MCE.CLM_TYP
				Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
					on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
				Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE_EDW ALC -- Get Cause of Loss
					on ALC.BE_ID = MCE.LOSS_CAUSE 
				--Left Outer Join EDW_Preprod.dbo.ATT_CLAIMANT_EDW AC -- Get Claimant Information
				--	on AC.BE_ID = MCE.CLAIMANT
				Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
							on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
				Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
					ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
				Left Outer Join EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OBRiskCode
					on OBRiskCode.PolicyNumber = MPD.PLCY_NBR
				Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
					on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD		
							 
				Where MPD.POLICY_SOURCE= UPPER(@strSource) 
						AND ACT.END_DATE = '12/31/9999'
						And  MCE.CLM_MSTR_REF <> '-9999'
						And MCE.CLM_SECT <> '$NOOID'
						And ALC.END_DATE = '12/31/9999'
					--	And (AC.END_DATE = '12/31/9999' OR  AC.END_DATE IS NULL)
						--And MCE.CLAIM_SOURCE ='iVos'
						And ISNull( RDC.CEDED_MSTR_PLCY_OID, '9033237') ='9033237' --exclude ceded
						And (
							(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into iVOS
							OR
							(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
							)
		)
					
		Select 
			  [RowNumb]
			  ,[Business_Object_ID]
			  ,[Action_Code]
			  ,[Corp_Paper_ID]
			  ,[Claim_ID]
			  ,[Claim_Type]
			  ,[Currency]
			  ,[Claim_Program_Code]
			  ,[Claimant_Name]
			  ,[Origin_Code]
			  ,[Coverage_Code]
			  ,[Peril_Code]
			  ,[Kind_Of_Loss_Code]
			  ,[Discovery_Date]
			  ,[Discovery_Time]
			  ,[Loss_Location]
			  ,[Loss_Description]
			  ,[Loss_Date]
			  ,[Loss_Time]
			  ,[Claims_Made_Date]
			  ,[Claims_Made_Time]
			  ,Convert(Varchar(255),Case
				When [Catastrophe_Code] Like ',%,' Then SUBSTRING(SUBSTRING(Catastrophe_Code,2,len(Catastrophe_Code)),1,len(SUBSTRING(Catastrophe_Code,2,len(Catastrophe_Code)))-1)
					Else Catastrophe_Code
			  End) [Catastrophe_Code]
			  ,[Aggregate_Basis]
			  ,[Group_Name]
			  ,[Inward_Risk_Corp_Code]
			  ,[Inward_Risk_ID]
			  ,[Inward_Risk_Year]
			  ,[Inward_Risk_EffectiveDate]
			  ,[Inward_Risk_EffectiveTime]
			  ,[Feature]
			  ,[Disposition]
			  ,[Claim_Source]
			  ,[Inward_Coverage_Type]
			  ,[Ceding_Company_Location]
			  ,[Underwriting_Risk_Location]
			  ,[Inward_Profit_Center]
			  ,PLCY_COV_TYPE_CD
			  ,1 PREM_FLAG
			  ,0 Loss_Count
			  ,0 RES_AMT
			  ,0 PD_AMT
			  ,CLAIM_STATUS
			  ,EDW_UDF_6_Treaty_Alloc
			  ,UDF_5_TypeOfOrig
			  ,'Direct' DataSrc
			  ,Claimant_ID
			  ,ASSURED_NAME
			  ,UDF_12_ConstructionInd
			  ,EDW_ReInsuranceDesig
			  ,EDW_ReInsuranceDesig2
			  ,UDF_1_Financial_Type
			  ,Product_Line
			From CTE Where RowNumb = 1
				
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


