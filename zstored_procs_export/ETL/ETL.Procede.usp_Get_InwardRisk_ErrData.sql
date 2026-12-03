-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardRisk_ErrData


CREATE Procedure Procede.usp_Get_InwardRisk_ErrData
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
* Procedure Name: Procede.usp_Get_InwardRisk_Data
* Description: Gets the EDW Data for Inward Risks
* Input Parameters:	@strSource,@dtEDWStartDate,@dtEDWEndDate,@dtErrDataset
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardRisk_Data 'DRAGON','01-Mar-2010','05-Mar-2010',@dtErrDataset
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/12/10	Vikram Bade			1.00			Initial Script from usp_Get_InwardRisk_Data
												Added @dtErrDataset as Parameter and added in Where condition.
* 09/03/10	Vikram Bade			3.50			The Inclusion of the Where condition to get all inward Risks where they have a Premium transaction during the month is causing a
												performance issue. I have commented it out. Now, we only get the Inward Risks which were updated during the time period we are getting												
												REVERTED THIS BACK: This will not work as any update made to the claim before the inward Risk was sent to Procede and changed the date to
												future date will SKIP the Inward Risk. We need to have the date of Premium Transaction.												
* 09/16/10	Vikram Bade			3.51			As LLYODS data is coming into EDW also, LLOYDS data starts with L. Added the below condition to GENIUS Query												
												And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'				
* 10/21/10	Vikram Bade			3.52			Origin_Code WILL GO AS DRAGON OR GENIUS TO IDENTIFY THE SOURCE SYSTEM	
* 11/22/10	Vikram Bade			3.53			Updated to get Sub Treaty Allocation from ATT_PLCY_EDW		
*												CR9, Added Policy Limit PSD.OCC_LIMIT  Underlying_Primary_Limit																		
* 04/01/11	Vikram Bade			4.00			Removed the Date Filter so that we can run all error records of past anytime in the future
* 02/21/12	Vikram Bade			5.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 05/04/12	Vikram Bade			5.01			Changed the Where Condition for Coverage to fix performance issue along with new indexes, stats
* 05/11/13	Vikram Bade			5.00			Added the If Statement for OPENBOX
* 05/30/13	Vikram Bade			6.00			Added AWW Logic for Risk Type and Former IR Number
* 10/15/14  MAS					7.00			Modified AWW logic for Former IR Number for Affiliates
* 12/22/14  Masha Shtaveman     7.05            AWW - Stand Alone Affiliate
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


			If @strSource = 'Dragon'
			Begin
			--Create a CTE with Date Filters Appropriately
			With CTE as
			(
					Select 
							ROW_NUMBER() OVER (PARTITION BY STG_TRAN.CARRIER_ABBREV Collate Latin1_General_CI_AI,MPD.PLCY_NBR,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) ORDER BY STG_TRAN.DARWIN_TRX_ID Desc,MPD.LAST_UPDT_DT Desc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb
							,Convert(Varchar(50),STG_TRAN.CARRIER_ABBREV Collate Latin1_General_CI_AI + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Business_Object_ID
							,Convert(Varchar(30),STG_TRAN.CARRIER_ABBREV) Collate Latin1_General_CI_AI Inward_Risk_Corp_Code 
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
							,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
							,Convert(Varchar(30),STG_TRAN.CARRIER_ABBREV) Collate Latin1_General_CI_AI Company_Code_Underwriting_Source_Code
							,MPD.BRANCH_CD Profit_Center_Code -- Updated to MPD.BRANCH_CD on 04/22/2010 as advised by Carolyn
							,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(STG_TRAN.POLICY_EXP_DATE) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112))
							End) Inward_Risk_ExpDate					
							,Convert(Varchar(6),Replace(Convert(Varchar(8),STG_TRAN.POLICY_EXP_DATE,108),':','')) Inward_Risk_ExpTime
							--,MPD.ASSMD_DIRECT_CD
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
							,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
							,'Y' Cede_Treaty_Flag
							,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
							,MPD.BRANCH_CD Source_Code_CD_BR
							,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
							,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
							,'DRAGON' Inward_Risk_Origin_Code
							--,MPD.MSTR_PLCY_CD
							,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
							,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							,Convert(Varchar(5),ATP.DR_TYPEOFORGID) UDF_5_TypeOfOrig
							,Convert(Varchar(10),'DRAGON') Risk_Source
							,Convert(Varchar(22),STG_TRAN.DARWIN_TRX_ID) DARWIN_TRX_ID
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
								Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
									on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
								Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Map to get Treaty Allocation and Type of Orig
									ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
								--Left Outer Join EDW_PREPROD.DBO.MAP_TIME MT -- Get Accounting Dates
								--	on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
								lEFT OUTER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
									on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
								Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Get Entry Date
									ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
								Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Dates
									on STG_TRAN.DARWIN_TRX_ID = RDU.TRANS_REF2 Collate Latin1_General_CI_AI
								Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occcurance Limit
									on PSD.BE_ID = MPD.PLCY_SECT_DET
							--AWW Logic Tables
								Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
									on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI																		
						Where
							 STG_TRAN.DARWIN_TRX_ID is NOT NULL
							 And Convert(Varchar(50),STG_TRAN.CARRIER_ABBREV Collate Latin1_General_CI_AI + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112))
								in (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
							 AND RDU.DIRECT_MSTR_PLCY_OID LIKE 'D%'
							 And isNull(RDU.PREMIUMUSD,0) = STG_TRAN.PREMAMT
							 And Replace(RDU.COVERAGE,'&','') = REPLACE(STG_TRAN.COVERAGE,'&','') Collate SQL_Latin1_General_CP1_CI_AS
							 --And Convert(Varchar(50),ETL.[dbo].[fn_Remove_Numbers] (SubString(RDU.TRANSACTION_REFERENCE,3,Len(RDU.TRANSACTION_REFERENCE)))) = REPLACE(STG_TRAN.COVERAGE,'&','')
							 
			)		

			--Select the records from CTE where the RowNum = 1.
			--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
			Select
				Business_Object_ID
				,Inward_Risk_Corp_Code
				,Inward_Risk_ID
				,Inward_Risk_UW_Year
				,Inward_Risk_EffectiveDate
				,Inward_Risk_EffectiveTime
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
				,'Error' DataSrc
				,Former_InwardRisk_ID
			From CTE Where RowNumb = 1
			
		END
			ELSE If @strSource = 'Genius'
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Risks') AND Type = 'U') 
				BEGIN
					DROP TABLE #GENIUS_Risks
				END
				
					--Load the Temporary table #GENIUS_Risks with Date Filters Appropriately
					Select 
							ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb				
							,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
							,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate -- Commented on 4/19/10
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
							,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
							,MPD.BRANCH_CD Profit_Center_Code -- Updated to MPD.BRANCH_CD on 04/22/2010 as advised by Carolyn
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
							--,MPD.ASSMD_DIRECT_CD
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
							,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
							,'Y' Cede_Treaty_Flag
							,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
							,MPD.BRANCH_CD Source_Code_CD_BR
							,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
							,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
							,'GENIUS' Inward_Risk_Origin_Code
							--,MPD.MSTR_PLCY_CD
							,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
							,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							,Convert(Varchar(5),NULL) UDF_5_TypeOfOrig
							,Convert(Varchar(10),'GENIUS') Risk_Source
							,Convert(Varchar(22),NULL) DARWIN_TRX_ID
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
						INTO #GENIUS_Risks
						From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
								Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
									on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
								--Left Outer Join EDW_PREPROD.DBO.MAP_TIME MT -- Get Accounting Dates
								--	on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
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
							 RDU.DIRECT_MSTR_PLCY_OID NOT LIKE 'D%'And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'		
							 And Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112))
								in (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
								
				--Select the records from Temporary Table where the RowNum = 1.
				--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
				Select 
					Business_Object_ID
					,Inward_Risk_Corp_Code
					,Inward_Risk_ID
					,Inward_Risk_UW_Year
					,Inward_Risk_EffectiveDate
					,Inward_Risk_EffectiveTime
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
					,'Error' DataSrc
					,Former_InwardRisk_ID
				From #GENIUS_Risks Where RowNumb = 1

			End							  
ELSE If @strSource = 'OPENBOX'
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Risks') AND Type = 'U') 
				BEGIN
					DROP TABLE #GENIUS_Risks
				END
				
					--Load the Temporary table #OPENBOX_Risks with Date Filters Appropriately
					Select 
							ROW_NUMBER() OVER (PARTITION BY MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc,isNull(MT_TD.K2PERIOD_OF_TIME,'1/1/1900') Desc) as RowNumb				
							,Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112)) Business_Object_ID
							,Convert(Varchar(30),MPD.INSRD_CD) Inward_Risk_Corp_Code
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate -- Commented on 4/19/10
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
							,Convert(Varchar(30),MPD.INSRD_CD) Company_Code_Underwriting_Source_Code
							,MPD.BRANCH_CD Profit_Center_Code -- Updated to MPD.BRANCH_CD on 04/22/2010 as advised by Carolyn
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
							--,MPD.ASSMD_DIRECT_CD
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
							,Convert(Varchar(100),isNull(MPD.ASSRD_LEGAL_NM,ASSRD_NAME)) Insured_Name
							,'Y' Cede_Treaty_Flag
							,isNull(ORGCUR.ORIG_CURR_CD,'USD') Currency_Code
							,MPD.BRANCH_CD Source_Code_CD_BR
							,'NA' Market_Division -- MPD.INSRD_REG Branck Group or may be State
							,MPD.PLCY_COV_TYPE_CD Inward_Risk_Form_Code
							,'OBOX' Inward_Risk_Origin_Code
							--,MPD.MSTR_PLCY_CD
							,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
							,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							,Convert(Varchar(5),NULL) UDF_5_TypeOfOrig
							,Convert(Varchar(10),'OBOX') Risk_Source
							,Convert(Varchar(22),NULL) DARWIN_TRX_ID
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
						INTO #OPENBOX_Risks
						From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
								Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Send Risks which have a Premium attached
									on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
								--Left Outer Join EDW_PREPROD.DBO.MAP_TIME MT -- Get Accounting Dates
								--	on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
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
							 RDU.DIRECT_MSTR_PLCY_OID Like 'L%'		
							 And Convert(Varchar(50),MPD.INSRD_CD + '-' + MPD.PLCY_NBR + '-' + Convert(Varchar(15),MPD.INCEPT__1,112))
								in (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
								
				--Select the records from Temporary Table where the RowNum = 1.
				--We are getting multiple records for a policy for multiple currency OR for updated policy with multiple premium transactions from before
				Select 
					Business_Object_ID
					,Inward_Risk_Corp_Code
					,Inward_Risk_ID
					,Inward_Risk_UW_Year
					,Inward_Risk_EffectiveDate
					,Inward_Risk_EffectiveTime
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
					,'Error' DataSrc
					,Former_InwardRisk_ID
				From #OPENBOX_Risks Where RowNumb = 1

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
