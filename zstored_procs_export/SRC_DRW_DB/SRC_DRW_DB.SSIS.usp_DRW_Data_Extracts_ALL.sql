-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Data_Extracts_ALL


CREATE PROCEDURE ssis.usp_DRW_Data_Extracts_ALL
AS 

/**********************************************************************************************************
* SP Name: SRC_DRW_DB.[ssis].[usp_DRW_Data_Extracts_ALL]
* Parameters: 
*			
*  
* Purpose:	Conversion SP for d:\Darwin\00_DATA_EXTRACTS_ALL.sql
*              
* 
*			
* Created By: deholland
* Created On: 1/30/2010
* Modified by: Tom Pickrell 09/20/2012 Add truncation and updating of CDC tables from the full extract tables
*              Tom Pickrell 10/10/2012 Insert data into cdc tables from cdc_c5 tables
*              Tom Pickrell 11/27/2012 Update proc for subid >= 1000000
*              Tom Pickrell 12/13/2012 Translate state code for Scotland as UKSCO
*              Tom Pickrell 01/14/2013 Translate state code for Isle of Wight as UKIW
*              Tom Pickrell 02/06/2013 Add puc code and subenrollees to submission tables
*              Tom Pickrell 04/15/2013 Add EXP_DATE_GEN_WARRANTIES to submission tables
*              Tom Pickrell 09/11/2013 Import V_MASTER_AFFILIATE table from dragon
*              Tom Pickrell 02/18/2014 Add sharp account, quota share, auditable flag, rpg account flag, orig curr code and exchange rate to submision table
*              Tom Pickrell 03/10/2014 Add new_business_runoff to submission table. Add trx reason, comments and processor to transaction table.
*              Tom Pickrell 03/11/2014 Add statusid, underwriterid & subcancellationdate to submission table
*              Tom Pickrell 05/05/2014 Add CATEGORY_ONTARIO, INDUSTRY_CLASS_ONTARIO, INDUSTRY_CLASS_CODE_ONTARIO, INDUSTRY_STD_EXP_TYPE_ONTARIO & EXPOSURE_UNITS_ONTARIO to submission table
*              Tom Pickrell 10/08/2014 Update prod dept code to C6 for policy 0309-1722-P/1320745
*              Edwin Ignaci 12/18/2014 Add STACKED, STACKED_OVER_SUBID, MIN_EARN, MIN_EARN_PCT
*              Edwin Ignaci 12/30/2014 Commented out OpenQuery Inserts & drop table scripts
*              Tom Pickrell 02/17/2015 Convert carrier AWSLIC to DSI
*              Tom Pickrell 03/11/2015 Add EARN_FULLY_AT_INCEPTION
*              Edwin Ignaci 03/19/2015 Add POLICY_PRODUCT_ID
*              Edwin Ignaci 04/27/2015 Add 73 NEW COLUMNS to Submission Talbe (SUBLIMITS 45-89, SUBDED 21-48) - IssueId: 1392
*              Edwin Ignaci 04/28/2015 Add NON_RENEWABLE_INDICATOR flag
*              Edwin Ignaci 06/06/2015 Added new column: STOP_LOSS_INDICATOR  to SUBMISSION Tables
*              Tom Pickrell 07/17/2015 Convert carrier AWSIC to DNA
*              Edwin Ignaci Aug-12-2015 4 New Columns added to V_EDW_TRANSACTIONS Table Inserts (REINSDESIGNATIONCODE1, REINSURANCE_DESIGNATION, REINSDESIGNATIONCODE2, REINSURANCE_DESIGNATION_2)
*              Edwin Ignaci Sep-28-2015 2 New Columns ORIGINALPOLADMINFEECURRENCY, POLICYADMINFEESAMT added to V_EDW_TRANSACTIONS Table Inserts 
*              Edwin Ignaci May 13-2016, 2 new columns added  to Submission Table Select & Inserts (CEDENT_CARRIER, SUBCREATEDBY)
*              Tom Pickrell 07/14/2016 Convert aslob 052 to 52 in V_EDW_TRANSACTIONS_FULL_WITH_CDC table
*              Tom Pickrell 09/21/2016 Remove updates of account, producer and producer contact cdc tables
*              Edwin Ignaci Aug-18-2016 - DR_SUBRETRODATE column added to Submission Tables
*              Edwin Ignaci 19-Sep-2016	SUBPRIORPOLICYNO column added to Submission Tables
*			   Edwin Ignaci 07-Dec-2016	CANCELLATION_METHOD column added to Submission Tables
*			   Edwin Ignaci 14-Dec-2016	WORKPLACE_HOTLINE, FULL_SRVC_OR_CONTENT_ONLY columns added to Submission Tables
*			   Tom Pickrell 01-May-2017	ACC_(NAME,REGION,BRANCH_OFFICE,UNDERWRITER,STATUS,ULTIMATE_DISPOSITION) columns added to Submission Tables
*			   Carlos Gonca 09-Aug-2017 Update the MANAGER in V_EDW_PRODUCER_FULL_WITH_CDC_C5 from V_EDW_PRODUCER_ALL
*			   Carlos Gonca 10-Aug-2017 New columns added to the V_EDW_TRANSACTIONS
*			   Tom Pickrell 30-Jan-2019	SUBDED49 thru SUBDED60 and TRIA_ACCEPTED columns added to Submission Table
*			   Tom Pickrell 30-Jan-2019	PREM_W_TRIA_ORIG and PREM_W_TRIA_USD columns added to Transaction Table
*              CDA 	04-Sept-2019 	add dereg indicator from dragon to submission
*              CDA 	16-Sept-2019 	add SIC from dragon to submission
*	       CDA	24-Sept-2019	add audit cols for submission
*       SekharMandava 08/18/2020 adding FFWW related columns
*              Tom Pickrell 30-Nov-2020	Update L codes for AWW policy 0312-5667 SK Hynix America Inc.
*              Tom Pickrell 15-Aug-2022	Update L codes for AWW policy 0312-5667 subid 3413544 SK Hynix America Inc. - Sept 2022 policy
*              Tom Pickrell 25-Oct-2023	Update L codes for AWW policy 0312-5667 subid 3679277 SK Hynix America Inc. - Sept 2023 policy
*              Tom Pickrell 21-Nov-2024	Update L codes for AWW policy 0312-5667 subid 3953120 SK Hynix America Inc. - Sept 2024 policy, update aslob 90 to 91 for all transactions
*              Tom Pickrell 22-Oct-2025	Update L codes for AWW policy 0312-5667 subid 4218209 SK Hynix America Inc. - Sept 2025 policy
*****************************************************************************************************************/


    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

			-- Update the MANAGER in V_EDW_PRODUCER_FULL_WITH_CDC_C5 from V_EDW_PRODUCER_ALL
			UPDATE	pcdc
			SET		pcdc.MANAGER = pall.MANAGER
			FROM	SRC_DRW_DB.dbo.V_EDW_PRODUCER_FULL_WITH_CDC pcdc, SRC_DRW_DB.dbo.V_EDW_PRODUCER_ALL pall
			WHERE	pcdc.PRODID = pall.PRODID

			-- SUBMISSION

			TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC

			INSERT INTO SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
					   ([SUBID]
					   ,[SUBACCID]
					   ,[SUBPRODID]
					   ,[SUBPRODCONID]
					   ,[SUBSTATUS]
					   ,[SUBSTATUSREASON]
					   ,[SUBSTATUSCOMMENTS]
					   ,[SUBPOLICYNO]
					   ,[SUBEFFDATE]
					   ,[SUBEXPDATE]
					   ,[PRODUCTCODE]
					   ,[SUBPRODUCT]
					   ,[SUBPRIMARYEXCESS]
					   ,[CARRIER_ABBREV]
					   ,[SUBCARRIER]
					   ,[SUBPUBLIC]
					   ,[SUBINDLIMIT]
					   ,[SUBAGGLIMIT]
					   ,[SUBDED]
					   ,[SUBATTACHPOINT]
					   ,[SUBEXCESS_PRIMARYRETENTION]
					   ,[SUBPARTOFLIMIT]
					   ,[SUBPREMIUM]
					   ,[SUBCOMMRATE]
					   ,[SUBREINSURANCEONLY]
					   ,[SUBRENEWALINDICATOR]
					   ,[SUBDEFENSEIVO]
					   ,[SUBTREATYALLOC]
					   ,[SUBUNDFIRSTNAME]
					   ,[SUBUNDLASTNAME]
					   ,[SOURCE]
					   ,[SUBPROGRAM]
					   ,[TYPE_OF_ORG]
					   ,[TYPE_OF_ORG_ID]
					   ,[A_SIDE_DIC]
					   ,[SUBADMITTED]
					   ,[ASPN]
					   ,[SUBCORECRAFT]
					   ,[SUBGOALGROUP]
					   ,[SUBPLANGROUP]
					   ,[SUBLINEOFBUSINESS]
					   ,[SUBLEADGROUP]
					   ,[SUBBUSINESSTYPE]
					   ,[POLICYCOVERAGETYPECODE]
					   ,[BRANCHDESC]
					   ,[SUBAWLOB]
					   ,[SUBAWLOBCODE]
					   ,[SUBAWPRODUCTLINE]
					   ,[SUBAWT2CODE]
					   ,[SUBEDWLOB]
					   ,[SUBENTERDATE]
					   ,[LASTUPDATEDATE]
					   ,[SUBBOUNDDATE]
					   ,[NTEE_DESC]
					   ,[GENIUSEXPIRINGPOLICYNUM]
					   ,[HAZARDGROUP]
					   ,[INDUSTRYCLASS]
					   ,[POLICYFORM]
					   ,[SUBMARKETCAP]
					   ,[SUBTOTALASSETS]
					   ,[SUBTOTALREVENUE]
					   ,[POLICY_HAS_SUBJECTIVITIES]
					   ,[SUBJECTIVITIES_FOLLOWUP_DATE]
					   ,[SUBNYFTZCLASS]
					   ,[SUBNYFTZCODE]
					   ,[SURPLUS_LINES_CONTACT_NAME]
					   ,[SURPLUS_LINES_AGENCY_NAME]
					   ,[SURPLUS_LINES_ADDRESS_1]
					   ,[SURPLUS_LINES_ADDRESS_2]
					   ,[SURPLUS_LINES_CITY]
					   ,[SURPLUS_LINES_STATE]
					   ,[SURPLUS_LINES_ZIP_CODE]
					   ,[SURPLUS_LINES_LICENSE_NUMBER]
					   ,[SURPLUS_LINES_NJ_TRX_NUMBER]
					   ,[SURPLUS_LINES_NH_EMP_ID_NUMBER]
			         
					  ,SUBPREMOPSATTACH 
					  ,SUBPREMOPSPRIMARYLIMIT  
					  ,SUBPRODUCTSATTACH 
					  ,SUBPRODUCTSPRIMARYLIMIT 
					  ,SUBAUTOATTACH 
					  ,SUBAUTOPRIMARYLIMIT 
					  ,PERIL_FLOOD 
					  ,PERIL_QUAKE 
					  ,PERIL_TERRORISM 
					  ,PERIL_MB 
					  ,CONSTRUCTION
					  ,SUBPOLLUTIONATTACH
					  ,SUBPOLLUTIONPRIMARYLIMIT
					  ,SUBLIMIT37
					  ,SUBLIMIT38
					  ,SUBLIMIT39
					  ,SUBLIMIT40
					  ,SUBLIMIT41
					  ,SUBLIMIT42
					  ,SUBLIMIT43
					  ,SUBLIMIT44
					  ,SUBDED18
					  ,SUBDED19
					  ,SUBDED20
					  ,FACULTATIVE_REINSURANCE
					  ,FACULTATIVE_REINSURANCE2
					  ,SUBPRODUCTIONSEGMENTID
					  ,SUBPRODUCTIONSEGMENTDESC
						-- new by tq 2011-11-25
					  ,[REINSDESIGNATIONCODE1]
					  ,[REINSDESIGNATIONCODE2]
					  ,[SUBLIMIT1]
					  ,[SUBLIMIT2]
					  ,[SUBLIMIT3]
					  ,[SUBLIMIT4]
					  ,[SUBLIMIT5]
					  ,[SUBLIMIT6]
					  ,[SUBLIMIT7]
					  ,[SUBLIMIT8]
					  ,[SUBLIMIT9]
					  ,[SUBLIMIT10]
					  ,[SUBLIMIT11]
					  ,[SUBLIMIT12]
					  ,[SUBLIMIT13]
					  ,[SUBLIMIT14]
					  ,[SUBLIMIT15]
					  ,[SUBLIMIT16]
					  ,[SUBLIMIT17]
					  ,[SUBLIMIT18]
					  ,[SUBLIMIT19]
					  ,[SUBLIMIT20]
					  ,[SUBLIMIT21]
					  ,[SUBLIMIT22]
					  ,[SUBLIMIT23]
					  ,[SUBLIMIT24]
					  ,[SUBLIMIT25]
					  ,[SUBLIMIT26]
					  ,[SUBLIMIT27]
					  ,[SUBLIMIT28]
					  ,[SUBLIMIT29]
					  ,[SUBLIMIT30]
					  ,[SUBLIMIT31]
					  ,[SUBLIMIT32]
					  ,[SUBLIMIT33]
					  ,[SUBLIMIT34]
					  ,[SUBLIMIT35]
					  ,[SUBLIMIT36]
					  ,[SUBDED1]
					  ,[SUBDED2]
					  ,[SUBDED3]
					  ,[SUBDED4]
					  ,[SUBDED5]
					  ,[SUBDED6]
					  ,[SUBDED7]
					  ,[SUBDED8]
					  ,[SUBDED9]
					  ,[SUBDED10]
					  ,[SUBDED11]
					  ,[SUBDED12]
					  ,[SUBDED13]
					  ,[SUBDED14]
					  ,[SUBDED15]
					  ,[SUBDED16]
					  ,[SUBDED17]
					  ,MIN_QUOTED_PREMIUM
					  ,PROOF_ISSUANCE_DATE
					  ,ISSUANCE_DATE
					  ,MIDTERM_ISSUANCE_DATE
					  ,ISSUE_COMMENT
					  ,SUBJECTIVITY_ALL_COMPLETE
					  ,EMAIL_DATE_BROKER
					  ,NOTES_DUE_DATE
					  ,NOTES_COMPLETED_SENT_DATE
					  ,ACCOUNTCOORDINATOR
					  ,PUC_CODE
					  ,PUC_DESC
					  ,SUBENROLLEESNO
					  ,EXP_DATE_GEN_WARRANTIES
					  ,SHARP_ACCOUNT
					  ,SUBQUOTASHARE
					  ,SUBLAYERPCT
					  ,AUDITABLE_POLICY
					  ,RPG_ACCOUNT
					  ,ORIGINAL_CURRENCY_CODE
					  ,EXCHANGE_RATE
					  ,NEW_BUSINESS_RUNOFF 
					  ,STATUSID
					  ,SUBUNDERWRITERID
					  ,SUBCANCELLATIONDATE
					  ,CATEGORY_ONTARIO
					  ,INDUSTRY_CLASS_ONTARIO
					  ,INDUSTRY_CLASS_CODE_ONTARIO
					  ,INDUSTRY_STD_EXP_TYPE_ONTARIO
					  ,EXPOSURE_UNITS_ONTARIO
					  ,STACKED
					  ,STACKED_OVER_SUBID
					  ,MIN_EARN
					  ,MIN_EARN_PCT
					  ,EARN_FULLY_AT_INCEPTION

						-- 73 NEW COLUMNS ADDED (04/27/2015)
					  ,[SUBLIMIT45]
					  ,[SUBLIMIT46]
					  ,[SUBLIMIT47]
					  ,[SUBLIMIT48]
					  ,[SUBLIMIT49]
					  ,[SUBLIMIT50]
					  ,[SUBLIMIT51]
					  ,[SUBLIMIT52]
					  ,[SUBLIMIT53]
					  ,[SUBLIMIT54]
					  ,[SUBLIMIT55]
					  ,[SUBLIMIT56]
					  ,[SUBLIMIT57]
					  ,[SUBLIMIT58]
					  ,[SUBLIMIT59]
					  ,[SUBLIMIT60]
					  ,[SUBLIMIT61]
					  ,[SUBLIMIT62]
					  ,[SUBLIMIT63]
					  ,[SUBLIMIT64]
					  ,[SUBLIMIT65]
					  ,[SUBLIMIT66]
					  ,[SUBLIMIT67]
					  ,[SUBLIMIT68]
					  ,[SUBLIMIT69]
					  ,[SUBLIMIT70]
					  ,[SUBLIMIT71]
					  ,[SUBLIMIT72]
					  ,[SUBLIMIT73]
					  ,[SUBLIMIT74]
					  ,[SUBLIMIT75]
					  ,[SUBLIMIT76]
					  ,[SUBLIMIT77]
					  ,[SUBLIMIT78]
					  ,[SUBLIMIT79]
					  ,[SUBLIMIT80]
					  ,[SUBLIMIT81]
					  ,[SUBLIMIT82]
					  ,[SUBLIMIT83]
					  ,[SUBLIMIT84]
					  ,[SUBLIMIT85]
					  ,[SUBLIMIT86]
					  ,[SUBLIMIT87]
					  ,[SUBLIMIT88]
					  ,[SUBLIMIT89]
					  ,[SUBDED21]
					  ,[SUBDED22]
					  ,[SUBDED23]
					  ,[SUBDED24]
					  ,[SUBDED25]
					  ,[SUBDED26]
					  ,[SUBDED27]
					  ,[SUBDED28]
					  ,[SUBDED29]
					  ,[SUBDED30]
					  ,[SUBDED31]
					  ,[SUBDED32]
					  ,[SUBDED33]
					  ,[SUBDED34]
					  ,[SUBDED35]
					  ,[SUBDED36]
					  ,[SUBDED37]
					  ,[SUBDED38]
					  ,[SUBDED39]
					  ,[SUBDED40]
					  ,[SUBDED41]
					  ,[SUBDED42]
					  ,[SUBDED43]
					  ,[SUBDED44]
					  ,[SUBDED45]
					  ,[SUBDED46]
					  ,[SUBDED47]
					  ,[SUBDED48]
					  ,NON_RENEWABLE_INDICATOR
					  , STOP_LOSS_INDICATOR -- New column added 06-Jun-2015

					  , CEDENT_CARRIER -- New Columns added on 13-May-2016, Edwin I.
				      , SUBCREATEDBY
					  , DR_SUBRETRODATE
					  , SUBPRIORPOLICYNO
					  , CANCELLATION_METHOD
					  , WORKPLACE_HOTLINE
					  , FULL_SRVC_OR_CONTENT_ONLY
					  , ACC_NAME
					  , ACC_REGION
					  , ACC_BRANCH_OFFICE
					  , ACC_UNDERWRITER
					  , ACC_STATUS
					  , ACC_ULTIMATE_DISPOSITION
					  ,[SUBDED49]
					  ,[SUBDED50]
					  ,[SUBDED51]
					  ,[SUBDED52]
					  ,[SUBDED53]
					  ,[SUBDED54]
					  ,[SUBDED55]
					  ,[SUBDED56]
					  ,[SUBDED57]
					  ,[SUBDED58]
					  ,[SUBDED59]
					  ,[SUBDED60]
					  , TRIA_ACCEPTED
					  , DEREG
					  , SUBSIC
					  ,[SUBAUDITFREQUENCY] 
					  ,[SUBPREMAUDITAPPDATE]
					  ,[SUBPREMAUDITBROKERDATE]
			 )
				 select 
						[SUBID]
					   ,[SUBACCID]
					   ,[SUBPRODID]
					   ,[SUBPRODCONID]
					   ,[SUBSTATUS]
					   ,[SUBSTATUSREASON]
					   ,[SUBSTATUSCOMMENTS]
					   ,REPLACE(SUBPOLICYNO,' ','')
					   ,[SUBEFFDATE]
					   ,[SUBEXPDATE]
					   ,[PRODUCTCODE]
					   ,[SUBPRODUCT]
					   ,[SUBPRIMARYEXCESS]
					   ,[CARRIER_ABBREV]
					   ,[SUBCARRIER]
					   ,[SUBPUBLIC]
					   ,[SUBINDLIMIT]
					   ,[SUBAGGLIMIT]
					   ,[SUBDED]
					   ,[SUBATTACHPOINT]
					   ,[SUBEXCESS_PRIMARYRETENTION]
					   ,[SUBPARTOFLIMIT]
					   ,[SUBPREMIUM]
					   ,[SUBCOMMRATE]
					   ,[SUBREINSURANCEONLY]
					   ,[SUBRENEWALINDICATOR]
					   ,[SUBDEFENSEIVO]
					   ,[SUBTREATYALLOC]
					   ,[SUBUNDFIRSTNAME]
					   ,[SUBUNDLASTNAME]
					   ,[SOURCE]
					   ,[SUBPROGRAM]
					   ,[TYPE_OF_ORG]
					   ,[TYPE_OF_ORG_ID]
					   ,[A_SIDE_DIC]
					   ,[SUBADMITTED]
					   ,[ASPN]
					   ,[SUBCORECRAFT]
					   ,[SUBGOALGROUP]
					   ,[SUBPLANGROUP]
					   ,[SUBLINEOFBUSINESS]
					   ,[SUBLEADGROUP]
					   ,[SUBBUSINESSTYPE]
					   ,[POLICYCOVERAGETYPECODE]
					   ,[BRANCHDESC]
					   ,[SUBAWLOB]
					   ,[SUBAWLOBCODE]
					   ,[SUBAWPRODUCTLINE]
					   ,[SUBAWT2CODE]
					   ,[SUBEDWLOB]
					   ,[SUBENTERDATE]
					   ,[LASTUPDATEDATE]
					   ,[SUBBOUNDDATE]
					   ,[NTEE_DESC]
					   ,[GENIUSEXPIRINGPOLICYNUM]
					   ,[HAZARDGROUP]
					   ,[INDUSTRYCLASS]
					   ,[POLICYFORM]
					   ,[SUBMARKETCAP]
					   ,[SUBTOTALASSETS]
					   ,[SUBTOTALREVENUE]
					   ,[POLICY_HAS_SUBJECTIVITIES]
					   ,[SUBJECTIVITIES_FOLLOWUP_DATE]
					   ,[SUBNYFTZCLASS]
					   ,[SUBNYFTZCODE]
					   ,[SURPLUS_LINES_CONTACT_NAME]
					   ,[SURPLUS_LINES_AGENCY_NAME]
					   ,[SURPLUS_LINES_ADDRESS_1]
					   ,[SURPLUS_LINES_ADDRESS_2]
					   ,[SURPLUS_LINES_CITY]
					   ,[SURPLUS_LINES_STATE]
					   ,[SURPLUS_LINES_ZIP_CODE]
					   ,[SURPLUS_LINES_LICENSE_NUMBER]
					   ,[SURPLUS_LINES_NJ_TRX_NUMBER]
					   ,[SURPLUS_LINES_NH_EMP_ID_NUMBER] 
					  ,SUBPREMOPSATTACH 
					  ,SUBPREMOPSPRIMARYLIMIT  
					  ,SUBPRODUCTSATTACH 
					  ,SUBPRODUCTSPRIMARYLIMIT 
					  ,SUBAUTOATTACH 
					  ,SUBAUTOPRIMARYLIMIT 
					  ,PERIL_FLOOD 
					  ,PERIL_QUAKE 
					  ,PERIL_TERRORISM 
					  ,PERIL_MB   
					  ,CONSTRUCTION
					  ,SUBPOLLUTIONATTACH
					  ,SUBPOLLUTIONPRIMARYLIMIT
					  ,SUBLIMIT37
					  ,SUBLIMIT38
					  ,SUBLIMIT39
					  ,SUBLIMIT40
					  ,SUBLIMIT41
					  ,SUBLIMIT42
					  ,SUBLIMIT43
					  ,SUBLIMIT44
					  ,SUBDED18
					  ,SUBDED19
					  ,SUBDED20
					  ,FACULTATIVE_REINSURANCE
					  ,FACULTATIVE_REINSURANCE2
					  ,SUBPRODUCTIONSEGMENTID
					  ,SUBPRODUCTIONSEGMENTDESC
						-- new by tq 2011-11-25
					  ,[REINSDESIGNATIONCODE1]
					  ,[REINSDESIGNATIONCODE2]
					  ,[SUBLIMIT1]
					  ,[SUBLIMIT2]
					  ,[SUBLIMIT3]
					  ,[SUBLIMIT4]
					  ,[SUBLIMIT5]
					  ,[SUBLIMIT6]
					  ,[SUBLIMIT7]
					  ,[SUBLIMIT8]
					  ,[SUBLIMIT9]
					  ,[SUBLIMIT10]
					  ,[SUBLIMIT11]
					  ,[SUBLIMIT12]
					  ,[SUBLIMIT13]
					  ,[SUBLIMIT14]
					  ,[SUBLIMIT15]
					  ,[SUBLIMIT16]
					  ,[SUBLIMIT17]
					  ,[SUBLIMIT18]
					  ,[SUBLIMIT19]
					  ,[SUBLIMIT20]
					  ,[SUBLIMIT21]
					  ,[SUBLIMIT22]
					  ,[SUBLIMIT23]
					  ,[SUBLIMIT24]
					  ,[SUBLIMIT25]
					  ,[SUBLIMIT26]
					  ,[SUBLIMIT27]
					  ,[SUBLIMIT28]
					  ,[SUBLIMIT29]
					  ,[SUBLIMIT30]
					  ,[SUBLIMIT31]
					  ,[SUBLIMIT32]
					  ,[SUBLIMIT33]
					  ,[SUBLIMIT34]
					  ,[SUBLIMIT35]
					  ,[SUBLIMIT36]
					  ,[SUBDED1]
					  ,[SUBDED2]
					  ,[SUBDED3]
					  ,[SUBDED4]
					  ,[SUBDED5]
					  ,[SUBDED6]
					  ,[SUBDED7]
					  ,[SUBDED8]
					  ,[SUBDED9]
					  ,[SUBDED10]
					  ,[SUBDED11]
					  ,[SUBDED12]
					  ,[SUBDED13]
					  ,[SUBDED14]
					  ,[SUBDED15]
					  ,[SUBDED16]
					  ,[SUBDED17]
					  ,MIN_QUOTED_PREMIUM
					  ,PROOF_ISSUANCE_DATE
					  ,ISSUANCE_DATE
					  ,MIDTERM_ISSUANCE_DATE
					  ,ISSUE_COMMENT
					  ,SUBJECTIVITY_ALL_COMPLETE
					  ,EMAIL_DATE_BROKER
					  ,NOTES_DUE_DATE
					  ,NOTES_COMPLETED_SENT_DATE
					  ,ACCOUNTCOORDINATOR
					  ,PUC_CODE
					  ,PUC_DESC
					  ,SUBENROLLEESNO
					  ,EXP_DATE_GEN_WARRANTIES
					  ,SHARP_ACCOUNT
					  ,SUBQUOTASHARE
					  ,SUBLAYERPCT
					  ,AUDITABLE_POLICY
					  ,RPG_ACCOUNT
					  ,ORIGINAL_CURRENCY_CODE
					  ,EXCHANGE_RATE
					  ,NEW_BUSINESS_RUNOFF
					  ,STATUSID
					  ,SUBUNDERWRITERID
					  ,SUBCANCELLATIONDATE
					  ,CATEGORY_ONTARIO
					  ,INDUSTRY_CLASS_ONTARIO
					  ,INDUSTRY_CLASS_CODE_ONTARIO
					  ,INDUSTRY_STD_EXP_TYPE_ONTARIO
					  ,EXPOSURE_UNITS_ONTARIO
					  ,STACKED
					  ,STACKED_OVER_SUBID
					  ,MIN_EARN
					  ,MIN_EARN_PCT
					  ,EARN_FULLY_AT_INCEPTION

						-- 73 NEW COLUMNS ADDED (04/27/2015)
					  ,[SUBLIMIT45]
					  ,[SUBLIMIT46]
					  ,[SUBLIMIT47]
					  ,[SUBLIMIT48]
					  ,[SUBLIMIT49]
					  ,[SUBLIMIT50]
					  ,[SUBLIMIT51]
					  ,[SUBLIMIT52]
					  ,[SUBLIMIT53]
					  ,[SUBLIMIT54]
					  ,[SUBLIMIT55]
					  ,[SUBLIMIT56]
					  ,[SUBLIMIT57]
					  ,[SUBLIMIT58]
					  ,[SUBLIMIT59]
					  ,[SUBLIMIT60]
					  ,[SUBLIMIT61]
					  ,[SUBLIMIT62]
					  ,[SUBLIMIT63]
					  ,[SUBLIMIT64]
					  ,[SUBLIMIT65]
					  ,[SUBLIMIT66]
					  ,[SUBLIMIT67]
					  ,[SUBLIMIT68]
					  ,[SUBLIMIT69]
					  ,[SUBLIMIT70]
					  ,[SUBLIMIT71]
					  ,[SUBLIMIT72]
					  ,[SUBLIMIT73]
					  ,[SUBLIMIT74]
					  ,[SUBLIMIT75]
					  ,[SUBLIMIT76]
					  ,[SUBLIMIT77]
					  ,[SUBLIMIT78]
					  ,[SUBLIMIT79]
					  ,[SUBLIMIT80]
					  ,[SUBLIMIT81]
					  ,[SUBLIMIT82]
					  ,[SUBLIMIT83]
					  ,[SUBLIMIT84]
					  ,[SUBLIMIT85]
					  ,[SUBLIMIT86]
					  ,[SUBLIMIT87]
					  ,[SUBLIMIT88]
					  ,[SUBLIMIT89]
					  ,[SUBDED21]
					  ,[SUBDED22]
					  ,[SUBDED23]
					  ,[SUBDED24]
					  ,[SUBDED25]
					  ,[SUBDED26]
					  ,[SUBDED27]
					  ,[SUBDED28]
					  ,[SUBDED29]
					  ,[SUBDED30]
					  ,[SUBDED31]
					  ,[SUBDED32]
					  ,[SUBDED33]
					  ,[SUBDED34]
					  ,[SUBDED35]
					  ,[SUBDED36]
					  ,[SUBDED37]
					  ,[SUBDED38]
					  ,[SUBDED39]
					  ,[SUBDED40]
					  ,[SUBDED41]
					  ,[SUBDED42]
					  ,[SUBDED43]
					  ,[SUBDED44]
					  ,[SUBDED45]
					  ,[SUBDED46]
					  ,[SUBDED47]
					  ,[SUBDED48]
					  ,NON_RENEWABLE_INDICATOR
					  ,STOP_LOSS_INDICATOR

					  ,CEDENT_CARRIER -- New Columns added on 13-May-2016, Edwin I.
				      ,SUBCREATEDBY
					  ,DR_SUBRETRODATE
					  , SUBPRIORPOLICYNO
					  , CANCELLATION_METHOD
					  , WORKPLACE_HOTLINE
					  , FULL_SRVC_OR_CONTENT_ONLY
					  , ACC_NAME
					  , ACC_REGION
					  , ACC_BRANCH_OFFICE
					  , ACC_UNDERWRITER
					  , ACC_STATUS
					  , ACC_ULTIMATE_DISPOSITION
					  ,[SUBDED49]
					  ,[SUBDED50]
					  ,[SUBDED51]
					  ,[SUBDED52]
					  ,[SUBDED53]
					  ,[SUBDED54]
					  ,[SUBDED55]
					  ,[SUBDED56]
					  ,[SUBDED57]
					  ,[SUBDED58]
					  ,[SUBDED59]
					  ,[SUBDED60]
					  , TRIA_ACCEPTED
					  , DEREG
					  , SUBSIC
					  ,[SUBAUDITFREQUENCY] 
					  ,[SUBPREMAUDITAPPDATE]
					  ,[SUBPREMAUDITBROKERDATE]

			FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_ALL;

			INSERT INTO SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
			select * from SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC_C5;


			UPDATE SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
				set CARRIER_ABBREV = 'DSI',SUBCARRIER = 'Darwin Select Insurance Company'
				where CARRIER_ABBREV = 'AWSLIC'

			UPDATE SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
				set CARRIER_ABBREV = 'DNA',SUBCARRIER = 'Darwin National Assurance Company'
				where CARRIER_ABBREV = 'AWSIC'

			-- TRANSACTIONS

			TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC

			INSERT INTO SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
					  ( [DARWIN_TRX_ID]
					   ,[PRODUCTCODE]
					   ,[COVERAGE]
					   ,[FINANCIAL_PRODUCT_GRP]
					   ,[PREMAMT]
					   ,[SURCHARGEAMT]
					   ,[COMMAMT]
					   ,[MISCFEEAMT]
					   ,[TAXAMT]
					   ,[PATIENTCOMPAMT]
					   ,[HANDLINGFEEAMT]
					   ,[POLICY_TRX_EFF_DATE]
					   ,[POLICY_TRX_TYPE]
					   ,[POLICY_EFF_DATE]
					   ,[POLICY_EXP_DATE]
					   ,[POLICY_TRX_PROCESS_DATE]
					   ,[POLICY_PRODUCT]
					   ,[CARRIER_ABBREV]
					   ,[POLICY_CARRIER]
					   ,[BRANCHDESC]
					   ,[POLICY_NUMBER]
					   ,[POLICY_ACCOUNT_NUMBER]
					   ,[POLICY_ACCOUNT_STATE]
					   ,[POLICY_PRODUCER_NUMBER]
					   ,[POLICY_SUBID]
					   ,[POLICY_TRX_BOOKING_DATE]
					   ,[POLICY_EARNINGS_END_DATE]
					   ,[EARNEDPREMAMT]
					   ,[EARNEDCOMMAMT]
					   ,[EARNEDPREMENDLASTMO]
					   ,[EARNEDCOMMENDLASTMO]
					   ,[ASLOB]
					   ,[AWLOBCODE]
					   ,[EDWLOBCODE]
					   ,[RESERVEMAPPINGKEY]
					   ,[RESERVEGROUP]
					   ,PLAN_GROUP
					   ,GOAL_PRODUCT_GRP
					   ,LINE_OF_BUSINESS
					   ,ASSUMEDBUSINESS
					   ,v_type_of_org_id
					   ,TRXBRANCHBUCODE
					   ,UND_COMM_RATE
					   ,ORIGINAL_CURRENCY_CODE
					   ,EXCHANGERATE
					   ,CONVERSIONDATE
					   ,ORIGINALPREMCURRENCY
					   ,ORIGINALCOMMCURRENCY
					   ,ACCOUNTING_CURRENCY_CODE
					   ,BUSINESSTYPECODE
					   ,ORIGINALSURCHARGECURRENCY
					   ,ORIGINALMISCFEECURRENCY
					   ,ORIGINALTAXCURRENCY
					   ,POLICY_TRX_REASON
					   ,POLICY_TRX_COMMENTS
					   ,POLICY_TRX_PROCESSOR
					   ,POLICY_PRODUCT_ID
					   ,REINSDESIGNATIONCODE1
					   ,REINSURANCE_DESIGNATION
					   ,REINSDESIGNATIONCODE2
					   ,REINSURANCE_DESIGNATION_2
					   ,POLICYADMINFEESAMT
					   ,ORIGINALPOLADMINFEECURRENCY
					   ,AORTA_TRX_ID
					   ,PREM_W_TRIA_ORIG
					   ,PREM_W_TRIA_USD
					   ,POLICY_ACCOUNT_ZIP
						,FAIRFAX_WORLDWIDE
						,FAIRFAXWORLDWIDERET
						,FAIRFAX_WORLDWIDE_ADJ_RET
						,ORIGINALFAIRWORLDRETCURRENCY
						,FAIRFAXWORLDWIDECOMM
						,ORIGINALFAIRWORLDCOMCURRENCY
					   )
			select      [DARWIN_TRX_ID]
					   ,[PRODUCTCODE]
					   ,[COVERAGE]
					   ,[FINANCIAL_PRODUCT_GRP]
					   ,[PREMAMT]
					   ,[SURCHARGEAMT]
					   ,[COMMAMT]
					   ,[MISCFEEAMT]
					   ,[TAXAMT]
					   ,[PATIENTCOMPAMT]
					   ,[HANDLINGFEEAMT]
					   ,[POLICY_TRX_EFF_DATE]
					   ,[POLICY_TRX_TYPE]
					   ,[POLICY_EFF_DATE]
					   ,[POLICY_EXP_DATE]
					   ,[POLICY_TRX_PROCESS_DATE]
					   ,[POLICY_PRODUCT]
					   ,[CARRIER_ABBREV]
					   ,[POLICY_CARRIER]
					   ,[BRANCHDESC]
					   ,[POLICY_NUMBER]
					   ,[POLICY_ACCOUNT_NUMBER]
					   ,[POLICY_ACCOUNT_STATE]
					   ,[POLICY_PRODUCER_NUMBER]
					   ,[POLICY_SUBID]
					   ,[POLICY_TRX_BOOKING_DATE]
					   ,[POLICY_EARNINGS_END_DATE]
					   ,[EARNEDPREMAMT]
					   ,[EARNEDCOMMAMT]
					   ,[EARNEDPREMENDLASTMO]
					   ,[EARNEDCOMMENDLASTMO]
					   ,[ASLOB]
					   ,[AWLOBCODE]
					   ,[EDWLOBCODE]
					   ,[RESERVEMAPPINGKEY]
					   ,[RESERVEGROUP]
					   ,PLAN_GROUP
					   ,GOAL_PRODUCT_GRP
					   ,LINE_OF_BUSINESS
					   ,ASSUMEDBUSINESS
					   ,v_type_of_org_id
					   ,TRXBRANCHBUCODE
					   ,UND_COMM_RATE	
					   ,ORIGINAL_CURRENCY_CODE
					   ,EXCHANGERATE
					   ,CONVERSIONDATE
					   ,ORIGINALPREMCURRENCY
					   ,ORIGINALCOMMCURRENCY
					   ,ACCOUNTING_CURRENCY_CODE
					   ,BUSINESSTYPECODE
					   ,ORIGINALSURCHARGECURRENCY
					   ,ORIGINALMISCFEECURRENCY
					   ,ORIGINALTAXCURRENCY
					   ,POLICY_TRX_REASON
					   ,POLICY_TRX_COMMENTS
					   ,POLICY_TRX_PROCESSOR
					   ,POLICY_PRODUCT_ID
					   ,REINSDESIGNATIONCODE1
					   ,REINSURANCE_DESIGNATION
					   ,REINSDESIGNATIONCODE2
					   ,REINSURANCE_DESIGNATION_2
					   ,POLICYADMINFEESAMT
					   ,ORIGINALPOLADMINFEECURRENCY
					   ,AORTA_TRX_ID
					   ,PREM_W_TRIA_ORIG
					   ,PREM_W_TRIA_USD
					   ,POLICY_ACCOUNT_ZIP
                       ,FAIRFAX_WORLDWIDE
						,FAIRFAXWORLDWIDERET
						,FAIRFAX_WORLDWIDE_ADJ_RET
						,ORIGINALFAIRWORLDRETCURRENCY
						,FAIRFAXWORLDWIDECOMM
						,ORIGINALFAIRWORLDCOMCURRENCY
			 from SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_ALL

			INSERT INTO SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			select * from SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC_C5

			update SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			set policy_subid = replicate('0',6-len(policy_subid)) + policy_subid
			where len(policy_subid) < 6

			-- TRANSACTION ASLOB CODING ISSUE
			update SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC 
			set	ASLOB=case 
						when ASLOB = '010' then '10' 
						when ASLOB = '020' then '20' 
						when ASLOB = '051' then '51' 
						when ASLOB = '052' THEN '52'
						when ASLOB = '080' then '80' 
						when ASLOB = '090' then '91' 
						end
			where ASLOB in ('010','020','051','052','080','090')

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
            SET     ASLOB = '91'
            WHERE   ASLOB = '90' 

			-- Change product dept code for policy 0309-1722-P/1320745 from P1 to C6 for all transactions except darwin trx id 779309 & 783991. These transactions are 2014/09 and 2014/10 and offset.

			UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET     AWLOBCODE = 'C6'
			WHERE   POLICY_SUBID = '1320745'
			AND		DARWIN_TRX_ID not in ('779309','783991')

			-- TEMP FIX FOR ENGLAND SME POLICY TO BE REMOVED ONCE DRAGON STATE CODES ARE FIXED
			update SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			set	POLICY_ACCOUNT_STATE=case 
						when POLICY_ACCOUNT_STATE='England' then 'UKENG' 
						when POLICY_ACCOUNT_STATE='Guernsey' then 'UKGU' 
						when POLICY_ACCOUNT_STATE='Isle of Man' then 'UKIM' 
						when POLICY_ACCOUNT_STATE='Isle of Wight' then 'UKIW' 
						when POLICY_ACCOUNT_STATE='Jersey' then 'UKJE' 
						when POLICY_ACCOUNT_STATE='Northern Ireland' then 'UKNI' 
						when POLICY_ACCOUNT_STATE='Scotland' then 'UKSCO' 
						when POLICY_ACCOUNT_STATE='Wales' then 'UKWA' 
						end
			where POLICY_ACCOUNT_STATE in ('England','Guernsey','Isle of Man','Isle of Wight','Jersey','Northern Ireland','Scotland','Wales')

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET		CARRIER_ABBREV = 'DSI',
					POLICY_CARRIER = 'Darwin Select Insurance Company'
			WHERE	CARRIER_ABBREV = 'AWSLIC'

            UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET		CARRIER_ABBREV = 'DNA',
					POLICY_CARRIER = 'Darwin National Assurance Company'
			WHERE	CARRIER_ABBREV = 'AWSIC'

			update [SRC_DRW_DB].[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC]
			set PRODUCTCODE = 'MSTP'
			   ,SUBPRODUCT = 'Stock Throughput'
			   ,POLICYCOVERAGETYPECODE = 'OCC'
			   ,SUBAWLOB = 'Stock Throughput'
			   ,SUBAWLOBCODE = 'C8'
			   ,SUBAWPRODUCTLINE = 'C8'
			   ,SUBAWT2CODE = 'Marine Cargo'
			   ,SUBEDWLOB = 'MSTP'
			where subid in (2948491,3120230,3413544,3679277,3953120,4218209)

			update [SRC_DRW_DB].[dbo].[V_EDW_TRANSACTIONS_FULL_WITH_CDC]
			set [PRODUCTCODE] = 'MSTP'
			   ,[POLICY_PRODUCT] = 'Stock Throughput'
			   ,[ASLOB] = '80'
			   ,[AWLOBCODE] = 'C8'
			   ,[EDWLOBCODE] = 'MSTP'
			where policy_subid in (2948491,3120230,3413544,3679277,3953120,4218209)

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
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

