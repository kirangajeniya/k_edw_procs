-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardClaim_ErrData


CREATE Procedure Procede.usp_Get_InwardClaim_ErrData
	(
		@strSource Varchar(10),
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime,
		@dtErrBusinessObjectIDS as Varchar(8000)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardClaim_ErrData
* Description: Gets the EDW Data for Inward Claims based on the Source being Passed
* Input Parameters:	@strSource, @dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardClaim_ErrData @strSource = 'Genius',@dtEDWStartDate = '01-Jan-2010',@dtEDWEndDate = '31-Jan-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/20/10	Vikram Bade			1.00			Initial Script Development derived from Procede.usp_Get_InwardClaim_ErrData
* 10/15/10	Vikram Bade			3.01			Added Claimant_ID to the Inward Bridge as per analysis of Outward Bridge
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

			If @strSource = 'iVos'
			Begin

			With CTE as
					(Select
						--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
						ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID --Applicable for DRAGON: Combination of D + CLAIM_ID + CLAIMANT_ID
						, 'A' as Action_Code
						,MPD.INSRD_CD Corp_Paper_ID
						,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
						,Convert(Varchar(6),ACT.BE_NAME) Claim_Type
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
						,'000000' Claim_Program_Code -- DUMMY - Has Lookup
						,Convert(Varchar(50),AC.BE_NAME) Claimant_Name
						,Convert(varchar(6),UPPER(MCE.CLAIM_SOURCE)) Origin_Code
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
						
						,Convert(Varchar(80),MCE.LOSS_AREA_NAME) Loss_Location
						,Convert(Varchar(100),MCE.LOSS_CAUSE_NAME) Loss_Description
						,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Loss_Date -- Check the ISNULL
						,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Loss_Time -- Check the ISNULL
						
						,Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),112) Claims_Made_Date -- Check the ISNULL
						,Replace(Convert(Varchar(15),isNull(MCE.ACCIDENT_DATE,'1/1/1999'),108),':','') Claims_Made_Time -- Check the isNULL
						,Convert(Varchar(255),Case
							When Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
							Else Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','')
						End)
						Catastrophe_Code
						,Convert(Varchar(5),Case
							When MCE.MASTERCLAIM = 'Y' Then 'CLM'
							When MCE.MasterClaim = 'N' And MCE.MASTER_CLAIM_NUMBER is NOT NULL Then 'CLM'
							Else NULL
						End)  Aggregate_Basis
						,Convert(Varchar(20),Case
							When MCE.MasterClaim = 'Y' Then SubString(MCE.CLM_MSTR_REF,1,CharIndex('-',MCE.CLM_MSTR_REF,1)-2)
							When MCE.MasterClaim = 'N' And MCE.MASTER_CLAIM_NUMBER is NOT NULL Then MCE.MASTER_CLAIM_NUMBER
							Else NULL
						End) Group_Name
						,MPD.INSRD_CD Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Year(VECM.POLICY_EFFECTIVE_DATE) Inward_Risk_Year -- Updated on 04/26/2010 to use this date.
						,Convert(Varchar(15),VECM.POLICY_EFFECTIVE_DATE,112) Inward_Risk_EffectiveDate
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(5),'TBD') 'Feature'
						,'U' 'Disposition'
						,Convert(varchar(10),UPPER(MCE.CLAIM_SOURCE)) Claim_Source
						,'NULL' Inward_Coverage_Type -- DUMMY
						,'USA' Ceding_Company_Location -- DUMMY
						,'NULL' Underwriting_Risk_Location -- DUMMY
						,MPD.BRANCH_CD Inward_Profit_Center
						,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
						,MPD.MSTR_PLCY_CD
						,MPD.PLCY_COV_TYPE_CD -- Used to know if this is Claims Made or Occurance Policies
						,CASE 
							  WHEN CLM_STATUS_CD = '1' THEN 'OPEN'
							  WHEN CLM_STATUS_CD = '2' THEN 'REOPEN'
							  WHEN CLM_STATUS_CD = '4' THEN 'CLOSE'
						END CLAIM_STATUS
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),ATP.DR_TYPEOFORGID) UDF_5_TypeOfOrig	
						,Convert(Varchar(10),AC.CLMT_CODE) Claimant_ID		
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
								Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
									on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
								Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
									on RDC.CLM_SECT_OID = MCE.BE_ID
								Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
									on ACT.BE_ID = MCE.CLM_TYP
								Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
									on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
								Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE ALC -- Get Cause of Loss
									on ALC.BE_ID = MCE.LOSS_CAUSE 
								Left Outer Join EDW_Preprod.dbo.ATT_CLAIMANT AC -- Get Claimant Information
									on AC.BE_ID = MCE.CLAIMANT
								Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
										 on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
								Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
									ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD							 
								Left Outer Join SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER VECM  -- Get transaction level effective dates
	 								on VECM.CLAIMNO = MCE.CLM_MSTR_REF collate SQL_Latin1_General_CP1_CI_AS
									  Where 
									  ACT.END_DATE = '12/31/9999'
									  And  MCE.CLM_MSTR_REF <> '-9999'
									  And MCE.CLM_SECT <> '$NOOID'
									  And ALC.END_DATE = '12/31/9999'
									  And AC.END_DATE = '12/31/9999'
									  And MCE.CLAIM_SOURCE ='iVos'
									  And (
											(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into iVOS
											OR
											(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
										  )
									  And
									  MCE.BE_ID in (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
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
				  ,Claimant_ID	
				  ,ASSURED_NAME
				  ,'Error' DataSrc
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2     
				  ,UDF_1_Financial_Type 
				  ,Product_Line
				From CTE Where RowNumb = 1
						
			End							  
			Else If @strSource = 'Genius'
			Begin
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Claims') AND Type = 'U') 
				BEGIN
					DROP TABLE #GENIUS_Claims
				END
				
			;With CTE as
					(Select 
						--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
						ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID 
						, 'A' as Action_Code
						,MPD.INSRD_CD Corp_Paper_ID
						,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
						,Convert(Varchar(6),ACT.BE_NAME) Claim_Type
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
						,'000000' Claim_Program_Code -- DUMMY - Has Lookup
						,Convert(Varchar(50),AC.BE_NAME) Claimant_Name
						,Convert(varchar(6),UPPER(MCE.CLAIM_SOURCE)) Origin_Code
						,'000000' Coverage_Code -- DUMMY - Has Lookup
						,Convert(Varchar(50),ALC.LOSS_CAUSE_CD) Peril_Code
						,'BAD' Kind_Of_Loss_Code -- DUMMY - May have Lookup
						,Convert(Varchar(15),MCE.ADVSD_DT,112) Discovery_Date
						,Replace(Convert(Varchar(15),MCE.ADVSD_DT,108),':','') Discovery_Time
						,Convert(Varchar(80),MCE.LOSS_AREA_NAME) Loss_Location
						,Convert(Varchar(100),MCE.LOSS_CAUSE_NAME) Loss_Description
						,Convert(Varchar(15),MCE.ACCIDENT_DATE,112) Loss_Date
						,Replace(Convert(Varchar(15),MCE.ACCIDENT_DATE,108),':','') Loss_Time
						,Convert(Varchar(15),MCE.ACCIDENT_DATE,112) Claims_Made_Date -- Both Accident Date and Claims Made Date are SAME in Genius
						,Replace(Convert(Varchar(15),MCE.ACCIDENT_DATE,108),':','') Claims_Made_Time -- Both Accident Date and Claims Made Date are SAME in Genius
						,Convert(Varchar(255),
						Case
							When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
							Case
								--When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
								When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
								Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
							End
							
						Else
							Case
								When Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
								Else Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','')
							End
						End
						)
						Catastrophe_Code
						,Convert(Varchar(5),NULL) as Aggregate_Basis -- Only Applicable for DRAGON
						,Convert(Varchar(20),NULL) as Group_Name -- Only Applicable for DRAGON
						,MPD.INSRD_CD Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Year(MPD.INCEPT__1) Inward_Risk_Year
						,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(5),'TBD') 'Feature'
						,'U' 'Disposition'
						,Convert(varchar(10),UPPER(MCE.CLAIM_SOURCE)) Claim_Source
						,'NULL' Inward_Coverage_Type -- DUMMY
						,'USA' Ceding_Company_Location -- DUMMY
						,'NULL' Underwriting_Risk_Location -- DUMMY
						,MPD.BRANCH_CD Inward_Profit_Center
						,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
						,MPD.MSTR_PLCY_CD
						,MPD.PLCY_COV_TYPE_CD
						,MPD.BE_ID MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
						,CASE 
						  WHEN CLM_STATUS_CD = '1' OR CLM_STATUS_CD = '0' THEN 'OPEN'
						  WHEN CLM_STATUS_CD = '2' THEN 'REOPEN'
						  WHEN CLM_STATUS_CD = '4' THEN 'CLOSE'
						END CLAIM_STATUS
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),NULL) UDF_5_TypeOfOrig
						,Convert(Varchar(10),AC.CLMT_CODE) Claimant_ID	
						,Convert(Varchar(50),lTrim(MPD.ASSRD_LEGAL_NM)) ASSURED_NAME
						,Convert(Varchar(5),
							Case
								When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
								Else 'No'
							End
							) UDF_12_ConstructionInd		
						,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
						,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2	
					,Convert(Varchar(5),
					CASE
						When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
						Else ATP.DR_PUBLICFLAG
					END
					) UDF_1_Financial_Type	
					,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query										
					From EDW_Preprod.dbo.MAP_POLICY_DIRECT MPD
								Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
									on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
								Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
									on RDC.CLM_SECT_OID = MCE.BE_ID
								Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
									on ACT.BE_ID = MCE.CLM_TYP
								Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
									on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
								Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE ALC -- Get Cause of Loss
									on ALC.BE_ID = MCE.LOSS_CAUSE 
								Left Outer Join EDW_Preprod.dbo.ATT_CLAIMANT AC -- Get Claimant Information
									on AC.BE_ID = MCE.CLAIMANT
								Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
										 on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID	
								Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
									ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD			 	
									  Where 
									  ACT.END_DATE = '12/31/9999'
									  And  MCE.CLM_MSTR_REF <> '-9999'
									  And MCE.CLM_SECT <> '$NOOID'
									  And ALC.END_DATE = '12/31/9999'
									  And AC.END_DATE = '12/31/9999'
									  And MCE.CLAIM_SOURCE ='GENIUS'
									  And (
											(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into Genius
											OR
											(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
										  )
									  And
										MCE.BE_ID in (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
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
				  ,Claim_Attch_Entry_Date
				  ,MSTR_PLCY_CD
				  ,PLCY_COV_TYPE_CD
				  ,MPD_BE_ID
				  ,0 PREM_FLAG
				  ,0 Loss_Count
				  ,0 RES_AMT
				  ,0 PD_AMT
				  ,CLAIM_STATUS
				  ,EDW_UDF_6_Treaty_Alloc
				  ,UDF_5_TypeOfOrig
				  ,Claimant_ID	
				  ,ASSURED_NAME
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2     
				  ,UDF_1_Financial_Type 
				  ,Product_Line
				  INTO #GENIUS_Claims
				From CTE Where RowNumb = 1								  
				
				--Check if the Inward Risk has ANY Premium Transactions and Enable the PREM_FLAG: Implemented On 11-May-2010
				/*Update #GENIUS_Claims
						Set PREM_FLAG = 
							Case
								When SQ.PLCY_NBR IS NOT NULL Then 1
								Else 0
							End		
					From #GENIUS_Claims GC
					Left Outer Join (Select MPD.PLCY_NBR From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
								Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
									on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID Where isNull(RDU.PREMIUMUSD,0) != 0 And RDU.DIRECT_MSTR_PLCY_OID NOT LIKE 'D%'
									And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'	
								) SQ
								ON	SQ.PLCY_NBR = GC.Inward_Risk_ID

				--Check if the Claim has any Loss Transaction and Update the Loss Count,SUM RES AMT and SUM PD AMT: Implemented On 11-May-2010
				Update #GENIUS_Claims
						Set Loss_Count = isNull(SQ.LOSS_COUNT,0),RES_AMT = isNull(SQ.RESAMT,0),PD_AMT = isNull(SQ.PDAMT,0)
					From #GENIUS_Claims GC
					Left Outer Join
						(Select CLM_SECT_OID,COUNT(*) LOSS_COUNT,SUM(isNull(RDC.CLM_PD_USD,0)) PDAMT,SUM(isNull(RDC.CLM_RES_USD,0)) RESAMT
							From EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC Where (isNull(RDC.CLM_PD_USD,0) <> 0 OR isNull(RDC.CLM_RES_USD,0) <> 0) 
							Group by CLM_SECT_OID) SQ
						on SQ.CLM_SECT_OID =  GC.Business_Object_ID
				Where PREM_FLAG = 0
				*/
									
				--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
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
				  ,[Catastrophe_Code]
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
				  ,PREM_FLAG
				  ,Loss_Count
				  ,RES_AMT
				  ,PD_AMT
				  ,CLAIM_STATUS
				  ,EDW_UDF_6_Treaty_Alloc
				  ,UDF_5_TypeOfOrig
				  ,Claimant_ID	
				  ,ASSURED_NAME
				  ,'Error' DataSrc
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2      
				  ,UDF_1_Financial_Type
				  ,Product_Line
				From #GENIUS_Claims
				
				
			End
Else If @strSource = 'OPENBOX'
			Begin
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Claims') AND Type = 'U') 
				BEGIN
					DROP TABLE #OPENBOX_Claims
				END
				
			;With CTE as
					(Select 
						--THE BELOW NEEDS TO BE ENABLED AS WE ARE GETTING DUPLICATE CLAIM RECORDS FOR CURRENCY IF THE LOSS TRANSACTIONS ARE HAVING MULTIPLE CURRENCIES
						ROW_NUMBER() OVER (PARTITION BY MCE.CLM_MSTR_REF ORDER BY MCE.ATTCH_DT Desc,isNull(MTT.K2PERIOD_oF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MCE.BE_ID) as Business_Object_ID 
						, 'A' as Action_Code
						,MPD.INSRD_CD Corp_Paper_ID
						,Convert(Varchar(24),MCE.CLM_MSTR_REF) Claim_ID
						--,Convert(Varchar(6),ACT.BE_NAME) Claim_Type
						,Convert(Varchar(6),'Claim') Claim_Type
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency
						,'000000' Claim_Program_Code -- DUMMY - Has Lookup
						,Convert(Varchar(50),AC.BE_NAME) Claimant_Name
						--,Convert(varchar(6),UPPER(MCE.CLAIM_SOURCE)) Origin_Code
						,Convert(varchar(6),UPPER('OBOX')) Origin_Code
						,'000000' Coverage_Code -- DUMMY - Has Lookup
						,Convert(Varchar(50),ALC.LOSS_CAUSE_CD) Peril_Code
						,'BAD' Kind_Of_Loss_Code -- DUMMY - May have Lookup
						,Convert(Varchar(15),MCE.ADVSD_DT,112) Discovery_Date
						,Replace(Convert(Varchar(15),MCE.ADVSD_DT,108),':','') Discovery_Time
						,Convert(Varchar(80),MCE.LOSS_AREA_NAME) Loss_Location
						,Convert(Varchar(100),MCE.LOSS_CAUSE_NAME) Loss_Description
						,Convert(Varchar(15),MCE.ACCIDENT_DATE,112) Loss_Date
						,Replace(Convert(Varchar(15),MCE.ACCIDENT_DATE,108),':','') Loss_Time
						,Convert(Varchar(15),MCE.ACCIDENT_DATE,112) Claims_Made_Date -- Both Accident Date and Claims Made Date are SAME in Genius
						,Replace(Convert(Varchar(15),MCE.ACCIDENT_DATE,108),':','') Claims_Made_Time -- Both Accident Date and Claims Made Date are SAME in Genius
						,Convert(Varchar(255),
						Case
							When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
							Case
								--When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
								When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
								Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
							End
							
						Else
							Case
								When Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
								Else Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','')
							End
						End
						)
						Catastrophe_Code
						,Convert(Varchar(5),NULL) as Aggregate_Basis -- Only Applicable for DRAGON
						,Convert(Varchar(20),NULL) as Group_Name -- Only Applicable for DRAGON
						,MPD.INSRD_CD Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Year(MPD.INCEPT__1) Inward_Risk_Year
						,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(5),'TBD') 'Feature'
						,'U' 'Disposition'
						,Convert(varchar(10),UPPER('OBOX')) Claim_Source
						--,Convert(varchar(10),UPPER(MCE.CLAIM_SOURCE)) Claim_Source
						,'NULL' Inward_Coverage_Type -- DUMMY
						,'USA' Ceding_Company_Location -- DUMMY
						,'NULL' Underwriting_Risk_Location -- DUMMY
						,MPD.BRANCH_CD Inward_Profit_Center
						,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
						,MPD.MSTR_PLCY_CD
						,MPD.PLCY_COV_TYPE_CD
						,MPD.BE_ID MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
						,CASE
							WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
							ELSE 'OPEN' End CLAIM_STATUS
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),NULL) UDF_5_TypeOfOrig
						,Convert(Varchar(10),AC.CLMT_CODE) Claimant_ID	
						,Convert(Varchar(50),lTrim(MPD.ASSRD_LEGAL_NM)) ASSURED_NAME
						,Convert(Varchar(5),
							Case
								When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
								Else 'No'
							End
							) UDF_12_ConstructionInd		
						,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
						,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2	
					,Convert(Varchar(5),
					CASE
						When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
						Else ATP.DR_PUBLICFLAG
					END
					) UDF_1_Financial_Type	
					,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query										
					From EDW_Preprod.dbo.MAP_POLICY_DIRECT MPD
								Inner Join EDW_Preprod.dbo.MAP_CLM_EDW MCE -- Get Claim Information
									on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
								Left Outer Join EDW_Preprod.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to check if we have Loss Transactions
									on RDC.CLM_SECT_OID = MCE.BE_ID
								Left Outer Join EDW_Preprod.dbo.ATT_CLM_TYP ACT -- Get Claim Type
									on ACT.BE_ID = MCE.CLM_TYP
								Left Outer Join EDW_Preprod.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
									on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
								Left Outer Join EDW_Preprod.dbo.ATT_LOSS_CAUSE ALC -- Get Cause of Loss
									on ALC.BE_ID = MCE.LOSS_CAUSE 
								Left Outer Join EDW_Preprod.dbo.ATT_CLAIMANT AC -- Get Claimant Information
									on AC.BE_ID = MCE.CLAIMANT
								Left Outer Join EDW_Preprod.dbo.MAP_TIME MTT -- Get Transaction Date
										 on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID	
								Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
									ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
								Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
									on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD												 	
									  Where 
									  ACT.END_DATE = '12/31/9999'
									  And  MCE.CLM_MSTR_REF <> '-9999'
									  And MCE.CLM_SECT <> '$NOOID'
									  And ALC.END_DATE = '12/31/9999'
									  And AC.END_DATE = '12/31/9999'
									  And MCE.CLAIM_SOURCE ='OPENBOX'
									  And (
											(MCE.ATTCH_DT >= @dtEDWStartDate And MCE.ATTCH_DT <= @dtEDWEndDate) -- Date when the Claim was entered into Genius
											OR
											(MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
										  )
									  And
										MCE.BE_ID in (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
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
				  ,Claim_Attch_Entry_Date
				  ,MSTR_PLCY_CD
				  ,PLCY_COV_TYPE_CD
				  ,MPD_BE_ID
				  ,0 PREM_FLAG
				  ,0 Loss_Count
				  ,0 RES_AMT
				  ,0 PD_AMT
				  ,CLAIM_STATUS
				  ,EDW_UDF_6_Treaty_Alloc
				  ,UDF_5_TypeOfOrig
				  ,Claimant_ID	
				  ,ASSURED_NAME
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2     
				  ,UDF_1_Financial_Type 
				  ,Product_Line
				  INTO #OPENBOX_Claims
				From CTE Where RowNumb = 1								  
				
				
				--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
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
				  ,[Catastrophe_Code]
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
				  ,PREM_FLAG
				  ,Loss_Count
				  ,RES_AMT
				  ,PD_AMT
				  ,CLAIM_STATUS
				  ,EDW_UDF_6_Treaty_Alloc
				  ,UDF_5_TypeOfOrig
				  ,Claimant_ID	
				  ,ASSURED_NAME
				  ,'Error' DataSrc
				  ,UDF_12_ConstructionInd
				  ,EDW_ReInsuranceDesig
				  ,EDW_ReInsuranceDesig2      
				  ,UDF_1_Financial_Type
				  ,Product_Line
				From #OPENBOX_Claims
				
				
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