-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardRisk_Data


CREATE Procedure Procede.usp_Get_InwardRisk_Data
	(
		@strSource Varchar(10),		
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardRisk_Data
* Description: Gets the EDW Data for Inward Risks
* Input Parameters:	@strSource,@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardRisk_Data 'DRAGON','01-Mar-2010','05-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 02/02/10	Vikram Bade			1.01			Changed the Business Object ID to MPD.BE_ID as the previous Case Statement was generating duplicates
*												as fields being picked up are from RDU
* 04/05/10	Vikram Bade			2.00			Changed to Stored Procedure and Changed the Date Filter as follows:
* 	   		 		 								1. If there is a Recent Premium transaction for this policy, pick if Premium USD != 0
* 	   				 								2. If any part of the policy information has changed but does not have any transaction associated, pick it up too
* 04/06/10	Vikram Bade			2.01			Updated the Where condition to include policies which were Changed during a period but SHOULD have any premium trans ever
* 04/14/10	Vikram Bade			2.02			If Assured Legal Name is NULL, pick ASSRD_NAME as this column being null causes the Bridge to Fail
* 04/15/10	Vikram Bade			2.03			As discussed in today's meeting, if the Inward Risk Expiry Date Year is > 2099, replace the database year with 2099 and pass to Procede.
* 04/19/10	Vikram Bade			2.04			Added a new parameter for Source and updated the Query.
* 04/21/10	Vikram Bade			2.05			Dragon Query Updated to join to [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC to get correct Inception Date
*												Genius Query updated to use AP.INCEPT__1 for Inception Date columns
*												In Genius Query, if the INCEPT__1 is NULL, use MPD.INCEPT__1 for Inward_Risk_EffectiveDate
*												Policy Number 'H0000001/001' does not have a record in ATT_PLCY
* 04/22/10	Vikram Bade			2.05			Updated Profit Center to use MPD.BRANCH_CD as advised bo Carolyn to send Branch Code as Profit Center
*												Updated the Inward Risk Expiry Date to use AP.EXP__1 instead of MPD.EXP__1 as few policies were getting rejected by Procede
*													as the Expiry Date was less than Effective Date. This is due to Eff date from AP and Exp Date from MPD.
*													For Dragon, used STG_TRAN.POLICY_EXP_DATE from the view for same reason.
* 05/21/10	Vikram Bade			2.06			Added MPD.INSRD_CD in the Row Number Partition as the Inward Risk U003261846/001 had two Insured with same Policy Numbers.
*												There were premiums attached with both Crop Codes and one of them was getting rejected.
*												Also added MPD.INSRD_CD + '-' + to Busienss Object ID
* 06/28/10	Vikram Bade			2.07			IF Required, we need to get another 4 Columns as part of the Bridge. Yet to be confirmed by Carolyn
* 07/16/10	Vikram Bade			2.08			Added an update statement for GENIUS to get the Risk Eff Date and Exp date from ATT_PLCY like what we are doing for Premiums
* 07/20/10	Vikram Bade			2.09			Added Sub Treaty Allocation for DRAGON by using the SRC_DRW_DB table. Will update it to EDW PREPROD table once this column gets added. This will be sent as UDF6
* 07/22/10	Vikram Bade			2.10			Added Type of Organiztion for DRAGON by using the ATT_PLCY_EDW table. This will be sent as UDF5
												Came across a scenario where the Expiration Date has been changed instead of Effective Date. As this also becomes a Unique Key, added
												Policy Expiration DAte as part of Row Number Function and also Business Object ID. This will create more inward Risks NOW.
* 07/26/10	Vikram Bade			3.00			IMPORTANT UPDATE:
												GENIUS: After discussing with JIM, we will use the Latest Eff and Exp date from MPD for Genius Risk Bridge. Based on how Batch Calc Runs, this will be re-visited.
												DRAGON: After discussing with Tom P, we will SORT the Dragon data using TRX ID so that the latest policy with the Expiry Date will come up the 2nd in our list
* 07/28/10	Vikram Bade			3.01			DRAGON: Updated Corp Code to use STG_TRAN.CARRIER_ABBREV instead of MPD.INSRD_CD as in Dragon, the Transactions can have
													different Corp Code than Policy and Procede is rejecting such transactions
* 08/11/10	Vikram Bade			3.02			Following updates made to get the procedure ready for PROD:
													a. Final Select statement updated to ONLY use the columns required. 
													b. Added Direct Entry Date to the Select Statement
													c. Added 'Direct' as DataSrc to identify if this is from ERROR or DIRECT from EDW
* 09/03/10	Vikram Bade			3.50			The Inclusion of the Where condition to get all inward Risks where they have a Premium transaction during the month is causing a
												performance issue. I have commented it out. Now, we only get the Inward Risks which were updated during the time period we are getting
												REVERTED THIS BACK: This will not work as any update made to the claim before the inward Risk was sent to Procede and changed the date to
												future date will SKIP the Inward Risk. We need to have the date of Premium Transaction.
* 09/16/10	Vikram Bade			3.51			As LLYODS data is coming into EDW also, LLOYDS data starts with L. Added the below condition to GENIUS Query												
												And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'												
* 10/21/10	Vikram Bade			3.52			Origin_Code WILL GO AS DRAGON OR GENIUS TO IDENTIFY THE SOURCE SYSTEM												
* 11/22/10	Vikram Bade			3.53			Updated to get Sub Treaty Allocation from ATT_PLCY_EDW
*												CR9, Added Policy Limit PSD.OCC_LIMIT  Underlying_Primary_Limit
* 02/21/12	Vikram Bade			4.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 04/04/12	Vikram Bade			4.01			Added "SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED" to the Procedre
* 05/04/12	Vikram Bade			4.01			Changed the Where Condition for Coverage to fix performance issue along with new indexes, stats
* 05/11/13	Vikram Bade			5.00			Added the If Statement for OPENBOX
* 05/30/13	Vikram Bade			6.00			Added AWW Logic for Risk Type and Former IR Number
* 03/18/14  MAS					7.00			Removed etl_controller update
* 10/15/14  MAS					8.00			Modified AWW logic for Former IR Number for Affiliates
* 12/22/14  Masha Shtaveman     9.00            AWW - Stand Alone Affiliate
* 11/23/15	MAS					10.00			Use EDW tables for DRAGON
* 04/07/2016 MAS				11.00			For Genius extract replace -- RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
												With ATP.POLICY_SOURCE='GENIUS'

* 02/09/207 MAS					12.00			Added 'ALL' as source. 
												Modified separate cases for sources to use single query with MPD.POLICY_SOURCE= UPPER(@strSource) 
* 06/08/2020 MAS								June Premium renewals
* 08/12/2020 MAS								Removed MPD.INCEPT__1 for PREMIUM
* 10/08/2020 MAS				12.01			FFWW changes
* 19/03/2025 MAS				12.02			Allowing MMI product dept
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

	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

BEGIN TRY
	BEGIN TRANSACTION 

	If @strSource = 'ALL'
		Begin

			WITH CTE AS (			
				--Load the Temporary table #GENIUS_Risks with Date Filters Appropriately
				Select 
						ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD ,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) ORDER BY RDU.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
						,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
						,Convert(Numeric(4,0),Year(ATP.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),ATP.INCEPT__1,112)) Inward_Risk_EffectiveDate	
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),ATP.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
						,MPD.BRANCH_CD Profit_Center_Code 
						,Convert(Varchar(8),Case
							When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
							When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
							Else
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End 
						End) Inward_Risk_ExpDate	
						,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
					,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y' Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then 'MAS'
										When ATP.MasterAffiliateFlag = 'A' Then 'AFF'
										When ATP.MasterAffiliateFlag = 'S' Then 'SAA'
									End
							Else
								CASE ISNULL(FairFax_Worldwide,'0')
								WHEN '0' 
								--Not AWW Policy, continue to send Assumed/Direct Flag
								--Not FairFax_Worldwide policy
								THEN MPD.ASSMD_DIRECT_CD
								ELSE LEFT(FairFax_Worldwide,1)
								END
							END) as ASSMD_DIRECT_CD						
						,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
						,Convert(Varchar(100),isNull(REPLACE(MPD.ASSRD_LEGAL_NM,CHAR(10),','),REPLACE(ASSRD_NAME,CHAR(10),','))) Insured_Name
						,'Y' Cede_Treaty_Flag
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
						,MPD.BRANCH_CD Source_Code_CD_BR
						,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
						,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
						,InwardBridgeSource_Procede Inward_Risk_Origin_Code
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5), CASE MPD.POLICY_SOURCE WHEN 'DRAGON' THEN ATP.DR_TYPEOFORGID ELSE NULL END ) UDF_5_TypeOfOrig
						,Convert(Varchar(10),InwardBridgeSource_Procede) Risk_Source
						,Convert(Varchar(22),CASE MPD.POLICY_SOURCE WHEN 'DRAGON' THEN RDU.DARWIN_TRX_ID ELSE NULL END ) DARWIN_TRX_ID
						,PSD.OCC_LIMIT  Underlying_Primary_Limit
						,Convert(Varchar(24),
							Case
								When ATP.AwwFlag = 'Y' Then 
								Case 
									When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
									When ATP.MasterAffiliateFlag = 'A' Then APAE.MSTR_PLCY_NBR
									When ATP.MasterAffiliateFlag = 'S' Then APAE.MSTR_PLCY_NBR
								End
						End) Former_InwardRisk_ID
					From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
					--get all active sources 
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
						AND InwSource.[ActiveFlag] =1 AND InwardBridgeSource_EDW<> 'PREMIUM'
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID AND CEDED_MSTR_PLCY_OID ='9033237'
							lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET
							--AWW Logic Tables
								Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
									on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI	
																
					Where  
						(   --Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
							--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
							--Premium transaction associated with it at anytime.
							(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
							OR
							(-- Date when a new Dollar Transaction has come into iVos or Genius for a Claim
							isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
							)
						 )
				--PREMIUM Policies
			UNION ALL
				Select 
						ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD ,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) ORDER BY RDU.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
						,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate	
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
						,MPD.BRANCH_CD Profit_Center_Code 
						,Convert(Varchar(8),
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
										End) Inward_Risk_ExpDate	
						,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
						,Convert(Varchar(30),
								--Not AWW Policy, continue to send Assumed/Direct Flag
								MPD.ASSMD_DIRECT_CD		) as ASSMD_DIRECT_CD						
						,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
						,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
						,'Y' Cede_Treaty_Flag
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
						,MPD.BRANCH_CD Source_Code_CD_BR
						,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
						,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
						,InwardBridgeSource_Procede Inward_Risk_Origin_Code
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5), CASE MPD.POLICY_SOURCE WHEN 'DRAGON' THEN ATP.DR_TYPEOFORGID ELSE NULL END ) UDF_5_TypeOfOrig
						,Convert(Varchar(10),InwardBridgeSource_Procede) Risk_Source
						,Convert(Varchar(22),CASE MPD.POLICY_SOURCE WHEN 'DRAGON' THEN RDU.DARWIN_TRX_ID ELSE NULL END ) DARWIN_TRX_ID
						,PSD.OCC_LIMIT  Underlying_Primary_Limit
						,Convert(Varchar(24),
							Case
								When ATP.AwwFlag = 'Y' Then 
								Case 
									When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
								End
						End) Former_InwardRisk_ID
					From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
					--PREMIUM Only
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
							AND InwSource.[ActiveFlag] =1 
							AND InwardBridgeSource_EDW= 'PREMIUM'
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID AND CEDED_MSTR_PLCY_OID ='9033237'
							lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET
							--AWW Logic Tables - no need for Premium
							--	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
							--		on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI	
																
					Where 	--(MPD.INCEPT__1 >= '04/01/2020' ) AND 
					(MPD.PLCY_PROD_DEPT_CD IN ('C8','C8H','CMOT','CWC','CP1','C8FAS','C8L',
												'PP2','C2','C4PA','CP2','CEAR','P1','PP1', 'C1','C3','MIP') ) AND
					(   --Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
							--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
							--Premium transaction associated with it at anytime.
							(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
							OR
							(-- Date when a new Dollar Transaction has come into iVos or Genius for a Claim
							isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
							)
						 )
						 
			)
			--Select the records from Temporary Table where the RowNum = 1.
			--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
			Select 
				Business_Object_ID
				,Inward_Risk_Corp_Code
				,Inward_Risk_ID
				,Inward_Risk_UW_Year
				,Inward_Risk_EffectiveDate
				,0 Inward_Risk_EffectiveTime
				,Company_Code_Underwriting_Source_Code
				,Profit_Center_Code
				,Inward_Risk_ExpDate
				,Inward_Risk_ExpTime
				,ASSMD_DIRECT_CD
				,Insured_Company_Code
				,Insured_Name
				,Cede_Treaty_Flag
				,Currency_Code
				,Source_Code_CD_BR
				,Market_Division
				,Inward_Risk_Form_Code
				,Inward_Risk_Origin_Code
				,EDW_UDF_6_Treaty_Alloc
				,UDF_5_TypeOfOrig
				,Risk_Source
				,DARWIN_TRX_ID 
				,DirectEntryDate
				,Underlying_Primary_Limit
				,'Direct' DataSrc
				,Former_InwardRisk_ID
			From CTE Where RowNumb = 1

		END

		ELSE If @strSource = 'PREMIUM'
		--special handling for Premium
		BEGIN
		--Create a CTE with Date Filters Appropriately
		With CTE as
		(
								Select 
						ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD ,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) ORDER BY RDU.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
						,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate	
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
						,MPD.BRANCH_CD Profit_Center_Code 
						,Convert(Varchar(8),
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
										End) Inward_Risk_ExpDate	
						,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
						,Convert(Varchar(30),
								--Not AWW Policy, continue to send Assumed/Direct Flag
								MPD.ASSMD_DIRECT_CD		) as ASSMD_DIRECT_CD						
						,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
						,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
						,'Y' Cede_Treaty_Flag
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
						,MPD.BRANCH_CD Source_Code_CD_BR
						,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
						,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
						,InwardBridgeSource_Procede Inward_Risk_Origin_Code
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5), CASE MPD.POLICY_SOURCE WHEN 'DRAGON' THEN ATP.DR_TYPEOFORGID ELSE NULL END ) UDF_5_TypeOfOrig
						,Convert(Varchar(10),InwardBridgeSource_Procede) Risk_Source
						,Convert(Varchar(22),CASE MPD.POLICY_SOURCE WHEN 'DRAGON' THEN RDU.DARWIN_TRX_ID ELSE NULL END ) DARWIN_TRX_ID
						,PSD.OCC_LIMIT  Underlying_Primary_Limit
						,Convert(Varchar(24),
							Case
								When ATP.AwwFlag = 'Y' Then 
								Case 
									When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
								End
						End) Former_InwardRisk_ID
					From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
					--PREMIUM Only
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
							AND InwSource.[ActiveFlag] =1 
							AND InwardBridgeSource_EDW= 'PREMIUM'
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID AND CEDED_MSTR_PLCY_OID ='9033237'
							lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET
							--AWW Logic Tables - no need for Premium
							--	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
							--		on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI	
																
					Where 	--(MPD.INCEPT__1 >= '04/01/2020' ) AND 
					(MPD.PLCY_PROD_DEPT_CD IN ('C8','C8H','CMOT','CWC','CP1','C8FAS','C8L',
												'PP2','C2','C4PA','CP2','CEAR','P1','PP1') ) AND
					(
							-- Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
							--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
							--Premium transaction associated with it at anytime.
							(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
							OR
							(-- Date when a new Dollar Transaction has come into iVos or Genius for a Claim
							isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
							)
						 )
						 
			)		
						
		--Select the records from CTE where the RowNum = 1.
		--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
		Select
				Business_Object_ID
				,Inward_Risk_Corp_Code
				,Inward_Risk_ID
				,Inward_Risk_UW_Year
				,Inward_Risk_EffectiveDate
				,0 Inward_Risk_EffectiveTime
				,Company_Code_Underwriting_Source_Code
				,Profit_Center_Code
				,Inward_Risk_ExpDate
				,Inward_Risk_ExpTime
				,ASSMD_DIRECT_CD
				,Insured_Company_Code
				,Insured_Name
				,Cede_Treaty_Flag
				,Currency_Code
				,Source_Code_CD_BR
				,Market_Division
				,Inward_Risk_Form_Code
				,Inward_Risk_Origin_Code
				,EDW_UDF_6_Treaty_Alloc
				,UDF_5_TypeOfOrig
				,Risk_Source
				,DARWIN_TRX_ID 
				,DirectEntryDate
				,Underlying_Primary_Limit
				,'Direct' DataSrc
				,Former_InwardRisk_ID
			From CTE Where RowNumb = 1
		END

		ELSE -- all other sources
		--pick sources from InwardBridgeSource table
		BEGIN
		--Create a CTE with Date Filters Appropriately
		With CTE as
		(
				Select 
						ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD ,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) ORDER BY RDU.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
						,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
						,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
						,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate	
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
						,MPD.BRANCH_CD Profit_Center_Code 
						,Convert(Varchar(8),Case
							When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
							When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
							Else
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End 
						End) Inward_Risk_ExpDate	
						,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
						,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y' Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then 'MAS'
										When ATP.MasterAffiliateFlag = 'A' Then 'AFF'
										When ATP.MasterAffiliateFlag = 'S' Then 'SAA'
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								MPD.ASSMD_DIRECT_CD
							END) as ASSMD_DIRECT_CD						
						,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
						,Convert(Varchar(100),isNull(REPLACE(MPD.ASSRD_LEGAL_NM,CHAR(10),','),REPLACE(ASSRD_NAME,CHAR(10),','))) Insured_Name
						,'Y' Cede_Treaty_Flag
						,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
						,MPD.BRANCH_CD Source_Code_CD_BR
						,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
						,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
						,InwardBridgeSource_Procede  Inward_Risk_Origin_Code
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5), CASE UPPER(@strSource) WHEN 'DRAGON' THEN ATP.DR_TYPEOFORGID ELSE NULL END ) UDF_5_TypeOfOrig
						,Convert(Varchar(10),InwardBridgeSource_Procede) Risk_Source
						,Convert(Varchar(22),CASE UPPER(@strSource) WHEN 'DRAGON' THEN RDU.DARWIN_TRX_ID ELSE NULL END ) DARWIN_TRX_ID
						,PSD.OCC_LIMIT  Underlying_Primary_Limit
						,Convert(Varchar(24),
							Case
								When ATP.AwwFlag = 'Y' Then 
								Case 
									When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
									When ATP.MasterAffiliateFlag = 'A' Then APAE.MSTR_PLCY_NBR
									When ATP.MasterAffiliateFlag = 'S' Then APAE.MSTR_PLCY_NBR
								End
						End) Former_InwardRisk_ID
				From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
					INNER JOIN ETL.Procede.InwardBridgeSource InwSource ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW 
					AND InwSource.[ActiveFlag] =1 AND InwardBridgeSource_EDW<> 'PREMIUM'
					Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID AND CEDED_MSTR_PLCY_OID ='9033237'
					Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
					lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET
					--AWW Logic Tables
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
				Where  MPD.POLICY_SOURCE= UPPER(@strSource) AND
						(
							-- Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
							--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
							--Premium transaction associated with it at anytime.
							(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
							OR
							(-- Date when a new Dollar Transaction has come into iVos or Genius for a Claim
							isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
							)
						 )
						 
			)		
						
		--Select the records from CTE where the RowNum = 1.
		--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
		Select
				Business_Object_ID
				,Inward_Risk_Corp_Code
				,Inward_Risk_ID
				,Inward_Risk_UW_Year
				,Inward_Risk_EffectiveDate
				,0 Inward_Risk_EffectiveTime
				,Company_Code_Underwriting_Source_Code
				,Profit_Center_Code
				,Inward_Risk_ExpDate
				,Inward_Risk_ExpTime
				,ASSMD_DIRECT_CD
				,Insured_Company_Code
				,Insured_Name
				,Cede_Treaty_Flag
				,Currency_Code
				,Source_Code_CD_BR
				,Market_Division
				,Inward_Risk_Form_Code
				,Inward_Risk_Origin_Code
				,EDW_UDF_6_Treaty_Alloc
				,UDF_5_TypeOfOrig
				,Risk_Source
				,DARWIN_TRX_ID 
				,DirectEntryDate
				,Underlying_Primary_Limit
				,'Direct' DataSrc
				,Former_InwardRisk_ID
			From CTE Where RowNumb = 1
		END

		--ELSE If @strSource = 'Dragon'
		--Begin
		----Create a CTE with Date Filters Appropriately
		--With CTE as
		--(
		--		Select 
		--				--ROW_NUMBER() OVER (PARTITION BY STG_TRAN.CARRIER_ABBREV Collate Latin1_General_CI_AI,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) ORDER BY STG_TRAN.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
		--				ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD ,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) ORDER BY RDU.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
		--				--,Convert(Varchar(50),STG_TRAN.CARRIER_ABBREV Collate Latin1_General_CI_AI + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Business_Object_ID
		--				,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
		--				--,Convert(Varchar(30),STG_TRAN.CARRIER_ABBREV) Collate Latin1_General_CI_AI Inward_Risk_Corp_Code 
		--				,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
		--				,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
		--				,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
		--				--,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate
		--				,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate	
		--				--,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime			
		--				,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
		--				--,Convert(Varchar(30),STG_TRAN.CARRIER_ABBREV) Collate Latin1_General_CI_AI Company_Code_Underwriting_Source_Code
		--				,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
		--				,MPD.BRANCH_CD Profit_Center_Code -- Updated to MPD.BRANCH_CD on 04/22/2010 as advised by Carolyn
		--				--,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
		--				--	When Year(STG_TRAN.POLICY_EXP_DATE) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112),5,4))
		--				--	Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112))
		--				--End) Inward_Risk_ExpDate					
		--				,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
		--					When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
		--					Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
		--				End) Inward_Risk_ExpDate	
		--				--,Convert(Varchar(6),Replace(Convert(Varchar(8),STG_TRAN.POLICY_EXP_DATE,108),':','')) Inward_Risk_ExpTime				
		--				,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
		--				,Convert(Varchar(30),
		--					Case
		--						When ATP.AwwFlag = 'Y' Then
		--						--AWW Policy
		--							Case 
		--								When ATP.MasterAffiliateFlag = 'M' Then 'MAS'
		--								When ATP.MasterAffiliateFlag = 'A' Then 'AFF'
		--								When ATP.MasterAffiliateFlag = 'S' Then 'SAA'
		--							End
		--					Else
		--						--Not AWW Policy, continue to send Assumed/Direct Flag
		--						MPD.ASSMD_DIRECT_CD
		--					END) as ASSMD_DIRECT_CD						
		--				,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
		--				,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
		--				,'Y' Cede_Treaty_Flag
		--				,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
		--				,MPD.BRANCH_CD Source_Code_CD_BR
		--				,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
		--				,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
		--				,'DRAGON' Inward_Risk_Origin_Code
		--				--,MPD.MSTR_PLCY_CD
		--				,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
		--				,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
		--				,Convert(Varchar(5),ATP.DR_TYPEOFORGID) UDF_5_TypeOfOrig
		--				,Convert(Varchar(10),'DRAGON') Risk_Source
		--				--,Convert(Varchar(22),STG_TRAN.DARWIN_TRX_ID) DARWIN_TRX_ID
		--				,Convert(Varchar(22),RDU.DARWIN_TRX_ID) DARWIN_TRX_ID
		--				,PSD.OCC_LIMIT  Underlying_Primary_Limit
		--				,Convert(Varchar(24),
		--					Case
		--						When ATP.AwwFlag = 'Y' Then 
		--						Case 
		--							When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
		--							When ATP.MasterAffiliateFlag = 'A' Then APAE.MSTR_PLCY_NBR
		--							When ATP.MasterAffiliateFlag = 'S' Then APAE.MSTR_PLCY_NBR
		--						End
		--				End) Former_InwardRisk_ID
		--				From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
		--					Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
		--						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
		--					Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
		--						ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
		--					--Left Outer Join EDW_PREPROD.DBO.MAP_TIME MT -- Get Accounting Dates
		--					--	on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
		--					lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
		--						on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
		--					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
		--						ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
		--					--Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Dates
		--					--	on STG_TRAN.DARWIN_TRX_ID = RDU.TRANS_REF2 Collate Latin1_General_CI_AI
		--					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
		--						on PSD.BE_ID = MPD.PLCY_SECT_DET
		--					--AWW Logic Tables
		--						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		--							on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI														
		--			Where
		--				(
		--					-- Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
		--					--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
		--					--Premium transaction associated with it at anytime.
		--					(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
		--					OR
		--					(
		--						-- Date when a new Dollar Transaction has come into iVos or Genius for a Claim
		--						isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
		--					)
		--				 )
		--				 And RDU.DARWIN_TRX_ID is NOT NULL
		--				 AND RDU.DIRECT_MSTR_PLCY_OID LIKE 'D%'
		--				-- And isNull(RDU.PREMIUMUSD,0) = STG_TRAN.PREMAMT
		--				 --And Replace(RDU.COVERAGE,'&','') = REPLACE(STG_TRAN.COVERAGE,'&','') Collate SQL_Latin1_General_CP1_CI_AS
		--				 --And Convert(Varchar(50),ETL.[dbo].[fn_Remove_Numbers] (SubString(RDU.TRANSACTION_REFERENCE,3,Len(RDU.TRANSACTION_REFERENCE)))) = REPLACE(STG_TRAN.COVERAGE,'&','')
		--)		

		----Select the records from CTE where the RowNum = 1.
		----We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
		--Select
		--		Business_Object_ID
		--		,Inward_Risk_Corp_Code
		--		,Inward_Risk_ID
		--		,Inward_Risk_UW_Year
		--		,Inward_Risk_EffectiveDate
		--		,Inward_Risk_EffectiveTime
		--		,Company_Code_Underwriting_Source_Code
		--		,Profit_Center_Code
		--		,Inward_Risk_ExpDate
		--		,Inward_Risk_ExpTime
		--		,ASSMD_DIRECT_CD
		--		,Insured_Company_Code
		--		,Insured_Name
		--		,Cede_Treaty_Flag
		--		,Currency_Code
		--		,Source_Code_CD_BR
		--		,Market_Division
		--		,Inward_Risk_Form_Code
		--		,Inward_Risk_Origin_Code
		--		,EDW_UDF_6_Treaty_Alloc
		--		,UDF_5_TypeOfOrig
		--		,Risk_Source
		--		,DARWIN_TRX_ID 
		--		,DirectEntryDate
		--		,Underlying_Primary_Limit
		--		,'Direct' DataSrc
		--		,Former_InwardRisk_ID
		--	From CTE Where RowNumb = 1
		--END
		--ELSE If @strSource = 'Genius'
		--Begin

		--	--Drop the Temporary Table if it already exists.
		--	IF  EXISTS 
		--		(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Risks') AND Type = 'U') 
		--	BEGIN
		--		DROP TABLE #GENIUS_Risks
		--	END
			
		--		--Load the Temporary table #GENIUS_Risks with Date Filters Appropriately
		--		Select 
		--				ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb				
		--				,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
		--				,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
		--				,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
		--				,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
		--				,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate -- Commented on 4/19/10
		--				,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
		--				,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
		--				,MPD.BRANCH_CD Profit_Center_Code -- Updated to MPD.BRANCH_CD on 04/22/2010 as advised by Carolyn
		--				,Convert(Varchar(8),Case
		--					When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
		--					When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
		--					Else
		--						Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
		--							When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
		--							Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
		--						End 
		--				End) Inward_Risk_ExpDate					
		--				,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
		--				,Convert(Varchar(30),
		--					Case
		--						When ATP.AwwFlag = 'Y' Then
		--						--AWW Policy
		--							Case 
		--								When ATP.MasterAffiliateFlag = 'M' Then 'MAS'
		--								When ATP.MasterAffiliateFlag = 'A' Then 'AFF'
		--								When ATP.MasterAffiliateFlag = 'S' Then 'SAA'
		--							End
		--					Else
		--						--Not AWW Policy, continue to send Assumed/Direct Flag
		--						MPD.ASSMD_DIRECT_CD
		--					END) as ASSMD_DIRECT_CD
		--				,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
		--				,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
		--				,'Y' Cede_Treaty_Flag
		--				,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
		--				,MPD.BRANCH_CD Source_Code_CD_BR
		--				,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
		--				,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
		--				,'GENIUS' Inward_Risk_Origin_Code
		--				--,MPD.MSTR_PLCY_CD
		--				,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
		--				,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
		--				,Convert(Varchar(5),NULL) UDF_5_TypeOfOrig
		--				,Convert(Varchar(10),'GENIUS') Risk_Source
		--				,Convert(Varchar(22),NULL) DARWIN_TRX_ID
		--				,PSD.OCC_LIMIT  Underlying_Primary_Limit
		--				,Convert(Varchar(24),
		--					Case
		--						When ATP.AwwFlag = 'Y' Then 
		--						Case 
		--							When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
		--							When ATP.MasterAffiliateFlag = 'A' Then APAE.MSTR_PLCY_NBR
		--							When ATP.MasterAffiliateFlag = 'S' Then APAE.MSTR_PLCY_NBR
		--						End
		--				End) Former_InwardRisk_ID						
		--			INTO #GENIUS_Risks
		--			From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
		--					Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
		--						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
		--					--Left Outer Join EDW_PREPROD.DBO.MAP_TIME MT -- Get Accounting Dates -- Get Accounting Dates
		--					--	on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
		--					lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
		--						on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
		--					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
		--						ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
		--					Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
		--						ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
		--					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
		--						on PSD.BE_ID = MPD.PLCY_SECT_DET
		--					--AWW Logic Tables
		--						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		--							on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI	
																
		--			Where
		--				(
		--					-- Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
		--					--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
		--					--Premium transaction associated with it at anytime.
		--					(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
		--					OR
		--					(
		--						-- Date when a new Dollar Transaction has come into iVos or Genius
		--						isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
		--					)
		--				 )
		--				 AND ATP.POLICY_SOURCE='GENIUS'
		--				-- RDU.DIRECT_MSTR_PLCY_OID NOT LIKE 'D%'And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'			
			
		--	--Select the records from Temporary Table where the RowNum = 1.
		--	--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
		--	Select 
		--		Business_Object_ID
		--		,Inward_Risk_Corp_Code
		--		,Inward_Risk_ID
		--		,Inward_Risk_UW_Year
		--		,Inward_Risk_EffectiveDate
		--		,Inward_Risk_EffectiveTime
		--		,Company_Code_Underwriting_Source_Code
		--		,Profit_Center_Code
		--		,Inward_Risk_ExpDate
		--		,Inward_Risk_ExpTime
		--		,ASSMD_DIRECT_CD
		--		,Insured_Company_Code
		--		,Insured_Name
		--		,Cede_Treaty_Flag
		--		,Currency_Code
		--		,Source_Code_CD_BR
		--		,Market_Division
		--		,Inward_Risk_Form_Code
		--		,Inward_Risk_Origin_Code
		--		,EDW_UDF_6_Treaty_Alloc
		--		,UDF_5_TypeOfOrig
		--		,Risk_Source
		--		,DARWIN_TRX_ID 
		--		,DirectEntryDate
		--		,Underlying_Primary_Limit
		--		,'Direct' DataSrc
		--		,Former_InwardRisk_ID
		--	From #GENIUS_Risks Where RowNumb = 1
		--End
		--ELSE If @strSource = 'OPENBOX'
		--Begin

		--	--Drop the Temporary Table if it already exists.
		--	IF  EXISTS 
		--		(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Risks') AND Type = 'U') 
		--	BEGIN
		--		DROP TABLE #OPENBOX_Risks
		--	END
			
		--		--Load the Temporary table #OPENBOX_Risks with Date Filters Appropriately
		--		Select 
		--				ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb				
		--				,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
		--				,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
		--				,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
		--				,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
		--				,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate -- Commented on 4/19/10
		--				,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
		--				,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
		--				,MPD.BRANCH_CD Profit_Center_Code -- Updated to MPD.BRANCH_CD on 04/22/2010 as advised by Carolyn
		--				,Convert(Varchar(8),Case
		--					When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
		--					When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
		--					Else
		--						Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
		--							When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
		--							Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
		--						End 
		--				End) Inward_Risk_ExpDate					
		--				,Convert(Varchar(6),Replace(Convert(Varchar(8),MPD.Exp__1,108),':','')) Inward_Risk_ExpTime
		--				--,MPD.ASSMD_DIRECT_CD
		--				,Convert(Varchar(30),
		--					Case
		--						When ATP.AwwFlag = 'Y' Then
		--						--AWW Policy
		--							Case 
		--								When ATP.MasterAffiliateFlag = 'M' Then 'MAS'
		--								When ATP.MasterAffiliateFlag = 'A' Then 'AFF'
		--								When ATP.MasterAffiliateFlag = 'S' Then 'SAA'
		--							End
		--					Else
		--						--Not AWW Policy, continue to send Assumed/Direct Flag
		--						MPD.ASSMD_DIRECT_CD
		--					END) as ASSMD_DIRECT_CD						
		--				,Convert(Varchar(20),MPD.ASSRD_CD) Insured_Company_Code
		--				,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
		--				,'Y' Cede_Treaty_Flag
		--				,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
		--				,MPD.BRANCH_CD Source_Code_CD_BR
		--				,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
		--				,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
		--				,'OBOX' Inward_Risk_Origin_Code
		--				--,MPD.MSTR_PLCY_CD
		--				,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
		--				,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
		--				,Convert(Varchar(5),NULL) UDF_5_TypeOfOrig
		--				,Convert(Varchar(10),'OBOX') Risk_Source
		--				,Convert(Varchar(22),NULL) DARWIN_TRX_ID
		--				,PSD.OCC_LIMIT  Underlying_Primary_Limit
		--				,Convert(Varchar(24),
		--					Case
		--						When ATP.AwwFlag = 'Y' Then
		--						Case 
		--							When ATP.MasterAffiliateFlag = 'M' Then ATP.PLCY_NBR
		--							When ATP.MasterAffiliateFlag = 'A' Then APAE.MSTR_PLCY_NBR
		--							When ATP.MasterAffiliateFlag = 'S' Then APAE.MSTR_PLCY_NBR
		--						End
		--				End) Former_InwardRisk_ID						
		--			INTO #OPENBOX_Risks
		--			From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
		--					Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
		--						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
		--					--Left Outer Join EDW_PREPROD.DBO.MAP_TIME MT -- Get Accounting Dates -- Get Accounting Dates
		--					--	on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
		--					lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
		--						on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
		--					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
		--						ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
		--					Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
		--						ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
		--					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
		--						on PSD.BE_ID = MPD.PLCY_SECT_DET
		--					--AWW Logic Tables
		--						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		--							on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI													
		--			Where
		--				(
		--					-- Date when any of the policy information has changed. The Change need not have a Premium Transaction Associated with it
		--					--To avoid getting those policies which are not bound yet, we check if the policy which was updated has any 
		--					--Premium transaction associated with it at anytime.
		--					(MPD.LAST_UPDT_DT >= @dtEDWStartDate And MPD.LAST_UPDT_DT <= @dtEDWEndDate And MT_TD.K2PERIOD_OF_TIME is Not NULL) 
		--					OR
		--					(
		--						-- Date when a new Dollar Transaction has come into iVos or Genius
		--						isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') >=@dtEDWStartDate And isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') <= @dtEDWEndDate
		--					)
		--				 )
		--				 AND
		--				 RDU.DIRECT_MSTR_PLCY_OID Like 'L%'			
			
		--	--Select the records from Temporary Table where the RowNum = 1.
		--	--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
		--	Select 
		--		Business_Object_ID
		--		,Inward_Risk_Corp_Code
		--		,Inward_Risk_ID
		--		,Inward_Risk_UW_Year
		--		,Inward_Risk_EffectiveDate
		--		,Inward_Risk_EffectiveTime
		--		,Company_Code_Underwriting_Source_Code
		--		,Profit_Center_Code
		--		,Inward_Risk_ExpDate
		--		,Inward_Risk_ExpTime
		--		,ASSMD_DIRECT_CD
		--		,Insured_Company_Code
		--		,Insured_Name
		--		,Cede_Treaty_Flag
		--		,Currency_Code
		--		,Source_Code_CD_BR
		--		,Market_Division
		--		,Inward_Risk_Form_Code
		--		,Inward_Risk_Origin_Code
		--		,EDW_UDF_6_Treaty_Alloc
		--		,UDF_5_TypeOfOrig
		--		,Risk_Source
		--		,DARWIN_TRX_ID 
		--		,DirectEntryDate
		--		,Underlying_Primary_Limit
		--		,'Direct' DataSrc
		--		,Former_InwardRisk_ID
		--	From #OPENBOX_Risks Where RowNumb = 1
		--End							  
		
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
