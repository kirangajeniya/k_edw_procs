-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Att_Plcy_Drw_Map_Policy_DRW



CREATE PROCEDURE [SSIS].[usp_DRW_Att_Plcy_Drw_Map_Policy_DRW]
AS


/*****************************************************************************
* Purpose:    Conversion SP for d:\Darwin\14_ATT_PLCY_DRW_MAP_POLICY_DRW.sql

-- Name: SRC_DRW_DB.SSIS.usp_DRW_Att_Plcy_Drw_Map_Policy_DRW 

* Original comments: EXEC SRC_DRW_DB.SSIS.usp_DRW_Att_Plcy_Drw_Map_Policy_DRW

-- *** Builds ATT_PLCY_DRW and MAP_POLICY_DRW tables for Darwin



--Modifictations By:
rmotiani: 09/11/2009: Added dynamic sql to preserve collation in EDW_PREPROD


*              
* 
*                    
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by: 10/13/2009: added OR IS NULL condition to date updates

	5/9/12 - rmm - changed ATT_PLCY_EDW a truncate and insert into, changed to proc template
	6/21/12 - GE - changed actuarial lob update for Genius/Openbox to use branch code and insurer code instead of branch name only (re: AWSW Bermuda branch)
	2012-10-12 tom pickrell add select distint to section detail build for EDW_PREPROD.dbo.MAP_POLICY_DRW
	2012-10-17 tom pickrell add code for branch group so not hard coded to USA for EDW_PREPROD.dbo.MAP_POLICY_DRW
	10/19/12 - GE added subjectivities_followup_date for Crystal Blass
	11/27/12 - RMM added statistics
	12/10/12 - TAP performance tune
	1/17/13	rmm		added stat to EDW_PREPROD.dbo.ATT_PLCY_DRW - be_id
	1/30/13	tap		performance tune
	2/6/13	tap		add puc code and SUBENROLLEESNO
	4/15/13	tap		add EXP_DATE_GEN_WARRANTIES for Dragon policies
	4/22/13	tap		add EXP_DATE_GEN_WARRANTIES for Genius policies
	9/13/13	tap		update for columns added to att_ply_edw for allied worldwide
	12/2/13	tap		fix actuariallob mapping to join using pol.PLCY_PROD_SECT_NAME=act_lob.SectionName
	12/20/2103 GE	Fix first actuarial lob mapping to exclude AWW policies
	2/18/14	tap		Add sharp account, quota share, auditable flag, rpg account flag, orig curr code and exchange rate
	3/10/14	tap		Add new business runoff flag
	4/22/14	tap		Set nyftz = Uncoded in map_policy_direct if null
	5/5/14	tap		Add subcancellationdate, CATEGORY_ONTARIO, INDUSTRY_CLASS_ONTARIO, INDUSTRY_CLASS_CODE_ONTARIO, INDUSTRY_STD_EXP_TYPE_ONTARIO & EXPOSURE_UNITS_ONTARIO
	9/11/14	tq		Update EXP_DATE_GEN_WARRANTIES logic for Genius CEAR policies
	10/8/14	tap		Update EXP_DATE_GEN_WARRANTIES logic for Genius CEAR policies to query coverage CONT instead of DATA

	12/24/2014		Edwin Ignaci Add STACKED, STACKED_OVER_SUBID, MIN_EARN, MIN_EARN_PCT
	01/14/2015		Edwin Ignaci Added 1TOM fileds and HazardGroup, IndustryClass to code
	01/26/2015		Gray Eastaugh add additional specific mapping for actuarial lob AWW and risklocation Canada
	3/11/15	tap		Add EARN_FULLY_AT_INCEPTION flag
	03/30/2015      	Edwin Ignaci - DEREG_Flag Column added
	04/27/2015 		Edwin Ignaci - Add 73 NEW COLUMNS to Submission Talbe (SUBLIMITS 45-89, SUBDED 21-48) - IssueId: 1392
	04/28/2015		Edwin Ignaci Add NON_RENEWABLE_INDICATOR flag
	05/11/2015		Edwin Ignaci - Add [dbo].[LOOKUP_DRAGON_POLICY_DOPUB], [dbo].[LOOKUP_DRAGON_POLICY_LPL] Lookup Table Inserts from Dragon
	05/13/2015		Edwin Ignaci - Update columns IPO_INDICATOR, NumLawyers  from Lookup tables.
	06/30/2015		Neil - Change index rebuilds to offline
	07/15/2015		Edwin Ignaci - Add STOP_LOSS_INDICATOR Column added to ATT_PLCY_DRW  & ATT_PLCY_ERW table Inserts

	09/21/2015		Added [dbo].[LOOKUP_DRAGON_POLICY_CASUALTY] table Truncate and Insert code  
	**				Updated  column [LARGE_DEDUCTIBLE_PROGRAM]  of [EDW_PREPROD].[dbo].[ATT_PLCY_EDW]  with [dbo].[LOOKUP_DRAGON_POLICY_CASUALTY]  

	** 10/13/15		Edwin Ignaci - Merge Operation added to table insert: 
	** 11/9/15		Tom P - add update statement for Policy_subproduct that it joins by lob_code to fix Aviation issue where it randomly becomes Other instead of Aviation
	** 11/18/15		Tom P - Update to make mpd delta for dragon policies

	01/15/2016		Edwin Ignaci - Add GPL_INDICATOR column to Lookup table [dbo].[LOOKUP_DRAGON_POLICY_DOPUB]  
	01/15/2016		Edwin Ignaci - add update statement for GPL_INDICATOR that joins ATT_PLCY_EDW

	02/16/2016		Edwin Ignaci - Added Update statement for column SIR_DEDUCTIBLE_GUARANTEEDCOST from [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_CASUALTY]
	05/13/2016	    Edwin Ignaci - 2 new columns added  to Submission Table Select & Inserts (CEDENT_CARRIER, SUBCREATEDBY)
	06/2/2016	    Tom Pickell - Update coverage and section detail inserts into MAP_POLICY_DRW for dragon foreign casualty product
	07/13/2016	    Tom Pickell - Update coverage and section detail inserts into MAP_POLICY_DRW for foreign casualty product coded to country UK
	08/09/2016		Edwin Ignaci - New column: DR_PLCY_NBR -  added for table dbo.ATT_PLCY_EDW
	08/12/2016		Added 4 lookup table load: IMBR, IMCOP, IMPKG2, IMWLL procedure executions and update scripts added

	08/19/2016		Edwin Ignaci - DR_SUBRETRODATE column selection added to EDW_PREPROD.ATT_PLCY_DRW & ATT_PLCY_EDW & EDW_STAGING.dbo.STG_CBE_POLICY_DRW Tables

	19-Sep-2016		Edwin Ignaci 	SUBPRIORPOLICYNO column added to EDW_PREPROD.ATT_PLCY_DRW & ATT_PLCY_EDW & EDW_STAGING.dbo.STG_CBE_POLICY_DRW Tables

	12/07/2016		RMG			Moved the EDW_PREPROD.dbo.ATT_PLCY_EDW NYFTZ UPDATE here from usp_DRW_Post_Build_Updates.
			                      AR#3103, INC0333162, CCB #: 7897.
	
	07-Dec-2016		Edwin Ignaci 	CANCELLATION_METHOD column added to EDW_PREPROD.ATT_PLCY_DRW & ATT_PLCY_EDW & EDW_STAGING.dbo.STG_CBE_POLICY_DRW Tables
	14-Dec-2016		Edwin Ignaci 	WORKPLACE_HOTLINE, FULL_SRVC_OR_CONTENT_ONLY columns added to EDW_PREPROD.ATT_PLCY_DRW & ATT_PLCY_EDW & EDW_STAGING.dbo.STG_CBE_POLICY_DRW Tables
	22-12-2016		Edwin Ignaci	9 new columns added to [dbo].[LOOKUP_DRAGON_POLICY_LPL] selects and inserts
	04-12-2017		Tom Pickrell	Update proc to not delete dragon and premium policies from att_plcy_edw, use merge statement to update dragon policies
	04-14-2017		Tom Pickrell	move genius mpd updates from proc usp_DRW_Map_Policy_Direct_Update into this proc before att_plcy_edw genius updates
	05-02-2017		Tom Pickrell	ACC_(NAME,REGION,BRANCH_OFFICE,UNDERWRITER,STATUS,ULTIMATE_DISPOSITION) columns added to Submission Tables
	05-09-2017		Tom Pickrell	Add attorney_count to LOOKUP_DRAGON_POLICY_LPL table
	11-06-2017		Robert Mc Gonigle  Added WEBSURE records to the list of ATT_PLCY_EDW records not to be deleted.
	02-07-2018		Tom Pickrell	Add wage and hour data from dragon
	03-14-2018		Tom Pickrell	Add ALA & ALA_ACCOUNT_TYPE to LOOKUP_DRAGON_POLICY_LPL table
	01-30-2019		Tom Pickrell	SUBDED49 thru SUBDED60 and TRIA_ACCEPTED columns added to Submission Table
	12-04-2018		Punna Gangasani	Add 2 new takaful Fund codes to EDW_STAGING.dbo.MAP_POLICY_SIF_OIF
	09-03-2019		CDA		Modify DEREG_FLAG logic to include dragon submission table
	16-Sept-2019 		CDA		add SIC from dragon to submission
	24-Sept-2019		CDA		add audit cols for submission
	02-08-2021		SM		EDW2 Genius migration https://alliedworld.atlassian.net/browse/EDW2-348
	2021-07-28		GE		Add specific policy rule for actuarial lob on large PG&E premium policy
	2022-05-10		Sonal Pathak	SD-178311 1. Commenting out updates for NumLawyers and EXP_DATE_GEN_WARRANTIES columns in Genius since those will go through kalido view now
											  2. Including code to populate EDW_STAGING.dbo.MAP_POLICY_RenewalNotMatchExpiry table prior to final update
	2022-06-02		Sonal Pathak	SD-178311 Reimplenting update to EXP_DATE_GEN_WARRANTIES columns in Genius
	2022-07-13		Robert Chamberlain SD-189923 Update Actuarial lob for plcy_nbr in ('C063769/001','C070425/001','C070425/002') from newly created lookup table instead of hardcoded updates
	2022-08-09		Masha Shtaveman Broker UMR modification to include all policies
	2023-02-02		Masha Shtaveman Additional condition for Broker UMR
    16-10-2013		Robert Mc Gonigle  Changes made for OpenBox EDW2 integration:
	                                   Added OPENBOX to the list of ATT_PLCY_EDW records not to be deleted.
	                                   Moved MPD BRANCH UPDATE from Insight SSIS solution to this proc to ensure OB MPD records have the update applied.
	2023-11-29		Subodh K		SD-249673  set MaintenancePeriod
    2023-12-19	    Robert McGonigle    Moved SD-249673 'Set Maintenance Period' change to EDW_Staging.Genius.usp_load_Policy to ensure EDW2 will populate this field.
	2024-04-29      Subodh K		 SF-129 Adding 'CASRP','CASH'  for UMR Policies 
  2025-11-11	    Robert McGonigle    Added Dubai branch to SIF_OIF (Onshore/Offshore flag) CCB-14499.
	**********************************************************************************************************************************************************************/


      SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100)
      , @vn_last_processed_event_id BIGINT
      , @vn_max_event_id BIGINT
      , @vdt_process_start_datetime DATETIME
      , @vdt_process_end_datetime DATETIME
      , @vn_rows_processed BIGINT
      , @vdt_data_datetime DATETIME
      , @vs_user_message VARCHAR(8000)
      , @vn_error INT
      , @vn_error_severity INT
      , @vn_error_state INT
      , @vs_object_name VARCHAR(50)
      , @vs_nyftz_uncoded VARCHAR(10)
      , @vs_state_misc VARCHAR(10)
      , @vs_country_uk VARCHAR(10)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			--delete all rows form att_plcy_edw except for edw2 sources
			--Change made for OpenBox EDW2 integration: don't delete OB data
			DELETE FROM EDW_PREPROD.dbo.ATT_PLCY_EDW WHERE POLICY_SOURCE in ('PROCEDE')

	-- insert genius policies from att_plcy into att_plcy_edw

			--INSERT EDW_PREPROD.dbo.ATT_PLCY_EDW (
			--	BE_ID
			--  , START_DATE
			--  , END_DATE
			--  , BE_NAME
			--  , PLCY_CD
			--  , MSTR_PLCY_CD
			--  , PLCY_ENDRSMNT_NUM
			--  , PLCY_NBR
			--  , PLCY_RENEW_OF
			--  , LAST_UPDT_DT
			--  , AWAC_PCT_SHARE
			--  , COMM_P_1
			--  , INCEPT__1
			--  , EXP__1
			--  , WRTTN_DT
			--  , PLCY_ADMITTED_FLAG
			--  , RECVD_DT
			--  , BOUND_DT
			--  , QUOTE_DT
			--  , PENDLIT_DT
			--  , ICP
			--  , ICP_FLAG
			--  , US_BUSINESS_TYPE
			--  , US_BUSINESS_TYPE_FLAG
			--  , UW__1
			--  , ADR_LEVEL
			--  , PGM_POL_REVENUE
			--  , PGM_
			--  , PGM_SECONDARY_CODE
			--  , POL_COUNT_TYPE
			--  , POL_COUNT_NUMBER
			--  , POLICY_SOURCE
			--  , POLICY_SUBPRODUCT
			--  , PGM_PROGRAM_MANAGER
			--  , DR
			--  , DR_PUBLICFLAG
			--  , DR_REINSURANCEONLY
			--  , DR_SUBDEFENSEIVO
			--  , DR_SOURCE
			--  , DR_SUBPROGRAM
			--  , DR_TYPEOFORG
			--  , DR_TYPEOFORGID
			--  , DR_SIDEADIC
			--  , DR_ASPN
			--  , DR_CORECRAFT
			--  , DR_GOALGROUP
			--  , DR_PLANGROUP
			--  , DR_LINEOFBUSINESS
			--  , DR_LEADGROUP
			--  , DR_STATUSCOMMENTS
			--  , DR_SUBMISSIONID
			--  , IS_ORIG_BRK
			--  , SIF_OIF
			--  , BrokerUMR)

			--select  BE_ID ,
			--		START_DATE ,
			--		END_DATE ,
			--		BE_NAME ,
			--		PLCY_CD ,
			--		MSTR_PLCY_CD ,
			--		PLCY_ENDRSMNT_NUM ,
			--		PLCY_NBR ,
			--		PLCY_RENEW_OF ,
			--		LAST_UPDT_DT ,
			--		AWAC_PCT_SHARE ,
			--		COMM_P_1 ,
			--		INCEPT__1 ,
			--		EXP__1 ,
			--		WRTTN_DT ,
			--		PLCY_ADMITTED_FLAG ,
			--		RECVD_DT ,
			--		BOUND_DT ,
			--		QUOTE_DT ,
			--		PENDLIT_DT ,
			--		ISNULL(ICP,'Uncoded') as ICP,
			--		ICP_FLAG ,
			--		US_BUSINESS_TYPE ,
			--		US_BUSINESS_TYPE_FLAG ,
			--		UW__1 ,
			--		ADR_LEVEL ,
			--		PGM_POL_REVENUE ,
			--		PGM_ ,
			--		PGM_SECONDARY_CODE ,
			--		POL_COUNT_TYPE ,
			--		POL_COUNT_NUMBER ,
			--		ISNULL(POLICY_SOURCE,'GENIUS') as POLICY_SOURCE,
			--		POLICY_SUBPRODUCT ,
			--		PGM_PROGRAM_MANAGER ,
			--		DR ,
			--		DR_PUBLICFLAG ,
			--		DR_REINSURANCEONLY ,
			--		DR_SUBDEFENSEIVO ,
			--		DR_SOURCE ,
			--		DR_SUBPROGRAM ,
			--		DR_TYPEOFORG ,
			--		DR_TYPEOFORGID ,
			--		DR_SIDEADIC ,
			--		DR_ASPN ,
			--		DR_CORECRAFT ,
			--		DR_GOALGROUP ,
			--		DR_PLANGROUP ,
			--		DR_LINEOFBUSINESS ,
			--		DR_LEADGROUP ,
			--		DR_STATUSCOMMENTS ,
			--		DR_SUBMISSIONID,
			--		'Uncoded' as IS_ORIG_BRK ,
			--		'Uncoded' as SIF_OIF ,
			--		'Uncoded' as BrokerUMR
			--from EDW_PREPROD.dbo.ATT_PLCY
			--where end_date = '12/31/9999'

		-- genius mpd updates

	-- 2009-10-01
	-- property policy issue
        UPDATE  edw_preprod.dbo.map_policy_direct
        SET     masterclass1_cd = 'P1' ,
                masterclass1_name = 'Property' ,
                PROD_DEPT = '7085506' ,
                PROD_DEPT_NAME = 'Property' ,
                PROD_DEPT_CD = 'P1' ,
                PLCY_PROD_DEPT = '7056656' ,
                PLCY_PROD_DEPT_NAME = 'Property' ,
                PLCY_PROD_DEPT_CD = 'P1'
        WHERE   plcy_nbr = 'P000681/008'

	-- C1PY specific pols
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_DEPT = '107624564' ,
                PLCY_PROD_DEPT_CD = 'C1PY' ,
                PLCY_PROD_DEPT_NAME = 'Defense Base Act'
        WHERE   PLCY_NBR IN ( 'C012994/001', 'C013050/001', 'C013084/001',
                              'C013011/001', 'C013043/001', 'C012629/001',
                              'C012629/001', 'C013075/001', 'C013114/001' )

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSMD_DIRECT_CD = 'D' ,
                ASSMD_DIRECT_NAME = 'Direct'
        WHERE   PLCY_NBR = 'P010802/001'

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28486269' ,
                RISK_LOC_ST_CD = 'FL' ,
                RISK_LOC_ST_NAME = 'FLORIDA'
        WHERE   PLCY_NBR IN ( 'P013257/001' ) 
	 
	---Added by tquinn 01/16/2010
	-- Updated Jan 31 with 2 additional policies
	-- updated 1-Feb-2010 with 10 additional dragon pols
	-- revised 19-Dec-2011 to remove LOB update and two genius policies
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_LOB = '112134940' ,
                PLCY_LOB_CD = 'C1PYGL' ,
                PLCY_LOB_NAME = 'Primary General Liability' ,
                LOB = '112134085' ,
                LOB_CD = 'C1PYGL' ,
                LOB_NAME = 'Primary General Liability' ,
                PLCY_PROD_DEPT = '107624564' ,
                PLCY_PROD_DEPT_CD = 'C1PY' ,
                PLCY_PROD_DEPT_NAME = 'Defense Base Act'
        WHERE   PLCY_NBR IN ( 'C013236/001', 'C013225/001' )

	-- omega/idex issue 26-May-2010 TQ
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_NBR = 'U003252555/001'
        WHERE   PLCY_CD = '522294001'


	-- conversion pol fixes as per Dick Jodoin 26-May-2010 TQ
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     EXP__1 = '06/30/2003 00:00:00.000'
        WHERE   PLCY_NBR IN ( 'U003108710/001', 'U007472951/001' )

	-- fix risk loc for canada policy as per Murzena
        UPDATE  EDW_PREPROD.dbo.map_policy_direct
        SET     RISK_LOC_ST = '151981735' ,
                RISK_LOC_ST_CD = 'CN' ,
                RISK_LOC_ST_NAME = 'CANADA' ,
                RISK_LOC_CTRY = '7060286' ,
                RISK_LOC_CTRY_CD = 'CANAD' ,
                RISK_LOC_CTRY_NAME = 'CANADA'
        WHERE   PLCY_NBR IN ( 'c007958/001' )
                AND RISK_LOC_ST <> '$NOOID'

		-- old data fixes
        UPDATE  mpd
        SET     PLCY_PROD_GRP = fff.NEW_PLCY_PROD_GRP ,
                PLCY_PROD_GRP_NAME = fff.NEW_PLCY_PROD_GRP_NAME ,
                PLCY_PROD_GRP_CD = fff.NEW_PLCY_PROD_GRP_CD ,
                PLCY_PROD_DEPT = fff.NEW_PLCY_PROD_DEPT ,
                PLCY_PROD_DEPT_NAME = fff.NEW_PLCY_PROD_DEPT_NAME ,
                PLCY_PROD_DEPT_CD = fff.NEW_PLCY_PROD_DEPT_CD
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN EDW_STAGING.dbo.MAP_POLICY_HISTORICAL_DEPT_FIXES fff ON fff.PLCY_NBR = mpd.PLCY_NBR COLLATE database_default
        WHERE   mpd.policy_source = 'GENIUS'

		-- MGM runoff policy coded incorrectly with a  5m claim coming in.
        UPDATE  EDW_PREPROD.dbo.map_policy_direct
        SET     PLCY_PROD_DEPT = '31154449' ,
                PLCY_PROD_DEPT_CD = 'C2LX' ,
                PLCY_PROD_DEPT_NAME = 'Lexington MGA' ,
                PLCY_LOB = '7056414' ,
                PLCY_LOB_CD = 'C2O' ,
                PLCY_LOB_NAME = 'E&O Miscellaneous'
        WHERE   PLCY_NBR = 'U003758459/001'

		-- Statutory Miscodes Tom Quinn map Policy Direct
        UPDATE  mpd
        SET     RISK_LOC_ST = xx.BE_ID ,
                RISK_LOC_ST_CD = xx.RISK_LOC_ST_CD ,
                RISK_LOC_ST_NAME = xx.BE_NAME
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN ( SELECT TOP 1
                                    BE_ID ,
                                    BE_NAME ,
                                    RISK_LOC_ST_CD
                             FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                             WHERE  END_DATE = '12/31/9999'
                                    AND RISK_LOC_ST_CD = 'FL'
                           ) xx ON 1 = 1
        WHERE   mpd.PLCY_NBR = 'U003259052/001'

        UPDATE  mpd
        SET     RISK_LOC_ST = xx.BE_ID ,
                RISK_LOC_ST_CD = xx.RISK_LOC_ST_CD ,
                RISK_LOC_ST_NAME = xx.BE_NAME
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN ( SELECT TOP 1
                                    BE_ID ,
                                    BE_NAME ,
                                    RISK_LOC_ST_CD
                             FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                             WHERE  END_DATE = '12/31/9999'
                                    AND RISK_LOC_ST_CD = 'CA'
                           ) xx ON 1 = 1
        WHERE   mpd.PLCY_NBR = 'C008743/001'
                AND RISK_LOC_ST_NAME = 'COLORADO'

	 
	-- C000476 updates from Dublin to BERMUDA
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     INSRD_CD = 'AWAC' ,
                INSRD_NAME = 'Allied World Assurance Co' ,
                INSRD = ( SELECT    BE_ID
                          FROM      EDW_PREPROD.dbo.ATT_INSRD
                          WHERE     END_DATE = '9999-12-31'
                                    AND INSRD_CD = 'AWAC'
                        ) ,
                BRANCH = ( SELECT   BE_ID
                           FROM     EDW_PREPROD.dbo.ATT_BRANCH
                           WHERE    END_DATE = '9999-12-31'
                                    AND BRANCH_CD = 'BERMUDA'
                         ) ,
                BRANCH_CD = 'BERMUDA' ,
                BRANCH_NAME = 'AWAC Bermuda Branch' ,
                BRCH_GRP = ( SELECT BE_ID
                             FROM   EDW_PREPROD.dbo.ATT_BRCH_GRP
                             WHERE  END_DATE = '9999-12-31'
                                    AND BRCHGRP_CD = 'Bermuda'
                           ) ,
                BRCH_GRP_NAME = 'Bermuda' ,
                BRCHGRP_CD = 'Bermuda'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        WHERE   PLCY_NBR = 'C000476'

        UPDATE EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET PLCY_PROD_DEPT_CD ='C8H'
           ,PROD_DEPT_CD='C8H'
           ,PROD_DEPT_NAME='Marine Hull'
           ,PLCY_PROD_DEPT_NAME='Marine Hull'
        WHERE policy_source = 'GENIUS'
		  AND plcy_NBR  IN ('P026429/001','P031035/001','P031735/001')
          AND PLCY_PROD_DEPT_CD = 'C8L'

		-- Fix for US Business Type: resolve incorrect values for international business

			UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
			SET     US_BUSINESS_TYPE = 'International'
				  , US_BUSINESS_TYPE_FLAG = 'I'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW T1
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT T2 ON T1.MSTR_PLCY_CD = T2.MSTR_PLCY_CD
			WHERE   T2.policy_source = 'GENIUS' and T2.BRCH_GRP_NAME <> 'USA' AND T1.US_BUSINESS_TYPE_FLAG <> 'I'
	      
	-- End fix for US Business Type international business

	-- Fix for US Business Type USA business Runoff and incorrect coding for BOSTON banch
	-- Fix CHUB runoff policy
			UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
			SET     US_BUSINESS_TYPE = 'Runoff'
				  , US_BUSINESS_TYPE_FLAG = 'X'
			WHERE   PLCY_NBR in ('U000221025/002','U000221017/001','U004015538/001')

	-- Fix Boston Brokerage Property policies 
	-- they should be Specialty as BOSTON/B/GEN isn't a valid combination
			UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
			SET     US_BUSINESS_TYPE = 'Specialty'
				  , US_BUSINESS_TYPE_FLAG = 'S'
			WHERE   PLCY_NBR IN ( 'U001179894/001' , 'U001180927/001' ,
								  'U001179895/001A' , 'U001179958/001A' ,
								  'U001179971/001' , 'U004162504/001' ,
								  'U004162532/001' , 'U001180892/001' ,
								  'U001180926/001' , 'U001180957/001' ,
								  'U001181198/001' , 'U001181219/001' ,
								  'U007567230/001N' , 'U001179978/001' ,
								  'U001181183/001' , 'U001181217/001' ,
								  'U004162509/001' , 'U001179896/001N' ,
								  'U001179979/001' , 'U001180431/001' ,
								  'U001181233/001A' , 'U004162642/001A' ,
								  'P010276/001' , 'U001180894/001' ,
								  'U004162502/001A' , 'U001179748/001A' ,
								  'U001179897/001' , 'U001180886/001' ,
								  'U001181184/001' , 'U001179747/001' ,
								  'U001179748/001N' , 'U001179972/001' ,
								  'U001180430/001' , 'U007567167/001N' ,
								  'U001179895/001N' , 'U001179916/001' ,
								  'U001179958/001N' , 'U004162457/001' ,
								  'U004162535/001A' , 'U004162649/001N' ,
								  'U007567211/001' , 'U007567213/001' ,
								  'U001179956/001' , 'U001179976/001' ,
								  'U004162502/001N' , 'U004162649/001A' ,
								  'U004162794/001' , 'U007567212/001' ,
								  'P007178/001' , 'U001180287/001' ,
								  'U001181216/001' , 'U001181218/001' ,
								  'U004162535/001N' , 'U001179915/001' ,
								  'U001179970/001' , 'U001180428/001' ,
								  'U001181182/001' , 'U001181190/001N' ,
								  'U001181233/001N' , 'U004162452/001N' ,
								  'U004162792/001' , 'U007567192/001' ,
								  'U001179918/001' , 'U001180288/001' ,
								  'U001181190/001A' , 'U004162452/001A' ,
								  'U004162618/001' , 'U001179764/001' ,
								  'U001181234/001' , 'U004162615/001' ,
								  'U004162642/001N' , 'U007567167/001A' ,
								  'U001179896/001A' , 'U001179920/001' ,
								  'U001181196/001' )
	-- end Fix for US Business Type USA business Runoff and incorrect coding for BOSTON banch

		/* ------------------
		issue with brokerage specialty flag
		fixed by tq on 14-nov-2010

		*/
			UPDATE  attp
			SET     US_BUSINESS_TYPE = bs.USBusinessType ,
					US_BUSINESS_TYPE_FLAG = bs.USBusinessFlag
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
					INNER JOIN EDW_Staging.dbo._US_Brokerage_Specialty bs ON bs.PolicyNumber = attp.PLCY_NBR COLLATE database_default
			WHERE   ( bs.insurer NOT IN ( 'awac', 'awae', 'awsp', 'awas', 'awar',
										  'awtc', 'awlb', 'awsw', 'awll' )
					  AND branch <> 'bermuda'
					)
					AND bs.USBusinessType <> attp.US_BUSINESS_TYPE COLLATE database_default
					and attp.policy_source = 'GENIUS'

	-- us biz type change as per Joe Riccio WO66921
	--- TQ 2013-0523
	-- added US_BUSINESS_TYPE_FLAG update as that was missing
        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     US_BUSINESS_TYPE = 'Specialty' ,
                US_BUSINESS_TYPE_FLAG = 'S'
        WHERE   PLCY_NBR = 'P013208/001'

        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     US_BUSINESS_TYPE = 'Runoff' ,
                US_BUSINESS_TYPE_FLAG = 'X'
        WHERE   PLCY_NBR = 'U003758459/001'
		
		-- Bermuda reOrg fix
			UPDATE  attp
			SET     US_BUSINESS_TYPE = 'Brokerage' ,
					US_BUSINESS_TYPE_FLAG = 'B'
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW aff ON aff.PLCY_NBR = attp.PLCY_NBR
			WHERE   BRANCH_CD IN ( 'BDA', 'BERMUDA' )
					AND PLCY_PROD_DEPT_CD NOT IN ( 'C9', 'AVGA', 'AVAL', 'AVAS' )
					AND mpd.POLICY_SOURCE in ('DRAGON','GENIUS')

-- policy_subproduct updates

		UPDATE  edw_preprod.dbo.att_plcy_edw
		SET     policy_subproduct = lob.region_subproduct
		FROM    edw_preprod.dbo.att_plcy_edw att
				INNER JOIN EDW_STAGING.dbo.MAP_LOB lob ON att.plcy_cd  COLLATE database_default = lob.policycode
		where att.policy_source = 'GENIUS'

		UPDATE  edw_preprod.dbo.att_plcy_edw
		SET     policy_subproduct = lob.region_subproduct
		FROM    edw_preprod.dbo.att_plcy_edw att
				INNER JOIN edw_preprod.dbo.map_policy_direct pol on att.mstr_plcy_cd=pol.mstr_plcy_cd
				INNER JOIN EDW_STAGING.dbo.MAP_LOB lob ON 
					att.plcy_cd  COLLATE database_default = lob.policycode and
					pol.PLCY_LOB_CD COLLATE database_default = lob.LOBCode
		where pol.policy_source = 'GENIUS' and lob.LOBCode <> '-9999'

		UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
		SET     POLICY_SUBPRODUCT = 'E&O'
		WHERE   PLCY_NBR = 'U003758459/001'
		
	---Added by tquinn 01/16/2010 
        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     POLICY_SUBPRODUCT = 'Primary Casualty'
        WHERE   PLCY_NBR IN ( 'C013075/001')


-- PGM Manager where blank based upon logic from Al Fantuzzi
			UPDATE  edw_preprod.dbo.att_plcy_edw
			SET     PGM_PROGRAM_MANAGER = CASE WHEN pol.BRKR_cd = 'INTE0107'
											   THEN 'Inter-Reco'
											   WHEN pol.BRKR_cd IN ( 'CVST0001' ,
																  'CRUM0005' ,
																  'CRUM0018' ,
																  'DADG0001' )
											   THEN 'CV Starr'
											   WHEN pol.BRKR_cd = 'TMPBRKHART'
											   THEN 'Hartan' -- Hartan one-off
											   WHEN pol.BRKR_cd = 'ONPO0002'
											   THEN 'OnPoint' -- Tribal Nations
											   ELSE PGM_PROGRAM_MANAGER
										  END
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			WHERE   pol.policy_source = 'GENIUS' and NOT ATT_PLCY.ICP IS NULL AND pol.PLCY_PROD_DEPT_NAME IN (
					'program business' ) AND ATT_PLCY.MSTR_PLCY_CD = pol.MSTR_PLCY_CD AND ATT_PLCY.PGM_PROGRAM_MANAGER IS NULL

			UPDATE  edw_preprod.dbo.att_plcy_edw
			SET     PGM_PROGRAM_MANAGER = 'OnPoint'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			WHERE   pol.policy_source = 'GENIUS' and NOT ATT_PLCY.ICP IS NULL AND pol.BRKR_cd = 'ONPO0002' AND pol.PLCY_PROD_DEPT_NAME IN (
					'program business' ) AND ATT_PLCY.MSTR_PLCY_CD = pol.MSTR_PLCY_CD 

	-- Update program manager 2/15/13
        UPDATE  attp
        SET     PGM_PROGRAM_MANAGER = CASE WHEN mpd.PROD_CD = 'PROPN'
                                           THEN 'NordEuropa'
                                           WHEN mpd.PROD_CD = 'PROPG'
                                           THEN 'Gravity'
                                           WHEN mpd.PROD_CD = 'CASRP'
                                           THEN 'RiskPoint'
                                      END
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.PLCY_CD = mpd.PLCY_CD
        WHERE   mpd.PROD_CD IN ( 'PROPN', 'PROPG', 'CASRP' )
                AND mpd.policy_source = 'GENIUS';
 
      -- Update Program Manager 8/12/2014 Arachas for CASUALTY (CASG or CASGQ)
        UPDATE  attp
        SET     PGM_PROGRAM_MANAGER = 'Arachas'
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.MSTR_PLCY_CD = attp.MSTR_PLCY_CD
        WHERE   SUBSTRING(ASSRD_CD, 1, 4) = 'ARAC'
                AND LOB_CD IN ( 'C1K', 'C1EC' )
                AND mpd.POLICY_SOURCE = 'GENIUS';
                  
        -- Update Program Manager 8/12/2014 Arachas for PROPERTY (PROPG)
        UPDATE  attp
        SET     PGM_PROGRAM_MANAGER = 'Arachas'
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.MSTR_PLCY_CD = attp.MSTR_PLCY_CD
        WHERE   SUBSTRING(ASSRD_CD, 1, 4) = 'ARAC'
                AND mpd.PROD_CD = 'PROPG'
                AND mpd.POLICY_SOURCE = 'GENIUS';

		-- Update Primary Excess flag for Genius policies
        UPDATE  attp
        SET     DR = gpe.PrimaryExcess
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                INNER JOIN ( SELECT DISTINCT
                                    maporf COLLATE Latin1_General_CI_AI PolicyNumber ,
                                    CASE WHEN sd.SFSFV1 = 'P' THEN 'Primary'
                                         WHEN sd.SFSFV1 = 'E' THEN 'Excess'
                                         ELSE sd.SFSFV1
                                    END AS PrimaryExcess
                             FROM   SRC_GENIUS_DB.dbo.ZUMADF00_Master
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail sd ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON COMANU = SFMANU
                                                              AND comase = SFMASE
                                                              AND CORKRS = SFRKRS
                             WHERE  LTRIM(RTRIM(sd.SFSFV1)) IN ( 'P', 'E' )
                           ) gpe ON gpe.PolicyNumber = attp.PLCY_NBR
        WHERE   POLICY_SOURCE = 'GENIUS' AND DR IS NULL

	-- ACTUARIAL LOB ADDITION

			UPDATE 
				   edw_preprod.dbo.att_plcy_edw
			SET
				   ACTUARIAL_LOB=isnull(actuarialLOB,'Uncoded')
			FROM
			edw_preprod.dbo.att_plcy_edw att_plcy inner join 
			edw_preprod.dbo.map_policy_direct pol on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd left outer join 
			(SELECT * FROM edw_staging.dbo.stg_cbe_policy_act_lob WHERE ISNULL(MasterAffiliateFlag,'')='')act_lob 
				   on  pol.branch_cd=act_lob.BranchCode collate database_default
				   and pol.insrd_cd=act_lob.InsurerCode collate database_default 
				   and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
				   and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
				   and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
				   and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default
			where pol.policy_source = 'GENIUS' and pol.PLCY_PROD_SECT_NAME <> 'Not classified at this level' AND ISNULL(att_plcy.AwwFlag,'N')='N'

			UPDATE 
					edw_preprod.dbo.att_plcy_edw
			SET
					ACTUARIAL_LOB=isnull(actuarialLOB,'Uncoded')
			FROM
			edw_preprod.dbo.att_plcy_edw att_plcy inner join 
			edw_preprod.dbo.map_policy_direct pol on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd left outer join 
			EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on
                att_plcy.PLCY_NBR=aff.plcy_nbr left outer join
			(SELECT * FROM edw_staging.dbo.stg_cbe_policy_act_lob WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A'))act_lob 
                   on  pol.branch_cd=act_lob.BranchCode collate database_default
                   and pol.insrd_cd=act_lob.InsurerCode collate database_default 
                   and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
                   and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
                   and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
                   and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default 
                   and ISNULL(att_plcy.masteraffiliateflag,'-9999')=ISNULL(act_lob.MasterAffiliateFlag,'-9999') collate database_default
                   and ISNULL(aff.affiliate_branch_cd,'Uncoded')=ISNULL(act_lob.affiliate_branch_cd,'Uncoded') collate database_default
			where pol.PLCY_PROD_SECT_NAME <> 'Not classified at this level' and att_plcy.AwwFlag='Y'

			UPDATE 
					edw_preprod.dbo.att_plcy_edw
			SET
					ACTUARIAL_LOB=isnull(actuarialLOB,'Uncoded')
			FROM
			edw_preprod.dbo.att_plcy_edw att_plcy inner join 
			edw_preprod.dbo.map_policy_direct pol on att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd left outer join 
			EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on
                att_plcy.PLCY_NBR=aff.plcy_nbr left outer join
			(SELECT * FROM edw_staging.dbo.stg_cbe_policy_act_lob WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A') AND ISNULL(CanadaFlag,'N')='Y')act_lob 
                   on  pol.branch_cd=act_lob.BranchCode collate database_default
                   and pol.insrd_cd=act_lob.InsurerCode collate database_default 
                   and pol.PLCY_PROD_GRP_NAME=act_lob.ProductGroupName collate database_default
                   and pol.PLCY_PROD_DEPT_NAME=act_lob.ProductDepartmentName collate database_default
                   and pol.PLCY_PROD_SECT_NAME=act_lob.SectionName collate database_default
                   and pol.PLCY_COV_TYPE_NAME=act_lob.PolicyCoverageType collate database_default 
                   and ISNULL(att_plcy.masteraffiliateflag,'-9999')=ISNULL(act_lob.MasterAffiliateFlag,'-9999') collate database_default
                   and ISNULL(aff.affiliate_branch_cd,'Uncoded')=ISNULL(act_lob.affiliate_branch_cd,'Uncoded') collate database_default
				   AND CASE WHEN pol.RISK_LOC_CTRY_NAME='CANADA' THEN 'Y' ELSE 'N' END = CASE WHEN act_lob.CanadaFlag='Y' THEN 'Y' ELSE 'N' END
			where pol.PLCY_PROD_SECT_NAME <> 'Not classified at this level' and att_plcy.AwwFlag='Y'
					AND Pol.RISK_LOC_CTRY_NAME='CANADA' AND Pol.INSRD_CD='DNA'

	-- Addition to original work order to include the update to the Actuarial Lob
        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     ACTUARIAL_LOB = 'US Property'
        WHERE   PLCY_NBR IN ( 'U000199206/001', 'U000795229/001',
                              'U001240050/001', 'U001240090/001',
                              'U001240008/001', 'U001240061/001',
                              'U001240018/001', 'U001240036/001',
                              'U001240168/001', 'U007474267/001',
                              'U000795208/001', 'U000795191/001',
                              'U000795230/001', 'U001240068/001',
                              'U001240098/001', 'U000795195/001',
                              'U001240106/001', 'U001240012/001',
                              'U001240039/001', 'U001240044/001',
                              'U001240057/001', 'U001240045/001',
                              'U001240004/001', 'U001240120/001',
                              'U001240017/001', 'U001240035/001',
                              'U001240069/001', 'U001240076/001',
                              'U007249550/001' ) 

        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     ACTUARIAL_LOB = 'Bermuda PL'
        WHERE   PLCY_NBR = 'C000476'	


	-- END ACTUARIAL 

	-- Policy product category
			SELECT DISTINCT
					att_plcy.mstr_plcy_cd
				  , branch_name AS Branch
				  , plcy_prod_dept_name AS ProductDepartmentName
				  , Policy_subproduct AS SubProductLine
			INTO    #tmpPolSource
			FROM    edw_preprod.dbo.att_plcy_edw att_plcy
					INNER JOIN edw_preprod.dbo.map_policy_direct pol ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd
			WHERE	pol.policy_source = 'GENIUS'

			UPDATE  edw_preprod.dbo.att_plcy_edw
			SET     PolicyProductCategory = ISNULL(ProductCategory , 'Uncoded')
			FROM    edw_preprod.dbo.att_plcy_edw att_plcy
					INNER JOIN #tmpPolSource pol ON pol.mstr_plcy_cd = att_plcy.mstr_plcy_cd
					LEFT OUTER JOIN edw_staging.dbo.Policy_Product_Category_Mapping pol_cat ON pol.Branch = pol_cat.Branch COLLATE database_default AND pol.ProductDepartmentName = pol_cat.ProductDepartmentName COLLATE database_default AND pol.SubProductLine = pol_cat.SubProduct COLLATE database_default


	-- end policy product category

-- NYFTZ Updates
-- NYFTZ ATTP UPDATES
-- Class 1
        UPDATE  attp
		SET 
                SUBNYFTZCLASS = '1'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME = mpd.PLCY_LOB_NAME
                                                              AND OVR.FTZ_Class = '1'
        WHERE   mpd.policy_source in ('DRAGON','GENIUS') and ISNULL(SUBNYFTZCODE, '-9999') <> '1';

-- Class 2
        UPDATE  attp
		SET 
                SUBNYFTZCLASS = '2'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME = mpd.PLCY_LOB_NAME
                                                              AND OVR.FTZ_Class = '2'
        WHERE   mpd.policy_source in ('DRAGON','GENIUS') and ISNULL(SUBNYFTZCODE, '-9999') <> '2';
		
-- Non-FTZ
        UPDATE  attp
		SET 
                SUBNYFTZCLASS = 'N'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME = mpd.PLCY_LOB_NAME
                                                              AND OVR.FTZ_Class = 'Non-FTZ'
        WHERE   mpd.policy_source in ('DRAGON','GENIUS') and ISNULL(SUBNYFTZCODE, '-9999') <> 'Non-FTZ';

	-- IS_ORIG_BRK

        TRUNCATE TABLE EDW_Staging.dbo.MAP_POLICY_IsThereOrigBrk;

        INSERT  INTO EDW_Staging.dbo.MAP_POLICY_IsThereOrigBrk
                SELECT  LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        CASE WHEN MYC112 = 'Y' THEN 'Yes'
                             WHEN MYC112 = 'N' THEN 'No'
                             ELSE 'Don' + '''' + 't Know'
                        END AS IsThereOrigBrk  -- soon to be myenu5              
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ,
                        SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ,
                        SRC_GENIUS_DB.dbo.ZUM0DF00 ,
                        SRC_GENIUS_DB.dbo.ZUMYDF00
                WHERE   MAMANU = COMANU
                        AND MAMASE = COMASE
                        AND COMANU = M0MANU
                        AND COMASE = M0MASE
                        AND COCVSQ = M0CVSQ
                        AND M0EDSG = MYEDSG
                        AND MYC112 <> '';                

	-- certainty

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_CERTAINTY;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_POLICY_CERTAINTY
                SELECT  LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        LTRIM(RTRIM(EUMANU)) COLLATE Latin1_General_CI_AI AS MasterNumber ,
                        LTRIM(RTRIM(EUMASE)) COLLATE Latin1_General_CI_AI AS MasterSequence ,
                        LTRIM(RTRIM(EUET04)) COLLATE Latin1_General_CI_AI AS contract_certainty ,
                        cx.AVAVDS COLLATE Latin1_General_CI_AI AS contract_certainty_desc ,
                        LTRIM(RTRIM(EUET05)) COLLATE Latin1_General_CI_AI AS policy_wording ,
                        wr.AVAVDS COLLATE Latin1_General_CI_AI AS policy_wording_desc
                FROM    SRC_GENIUS_DB.dbo.ZUEUDF00 zueu
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = EUMANU
                                                              AND MAMASE = EUMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value cx ON EUET04 = cx.AVAVCD
                                                              AND cx.AVVLCD = 'CX'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value wr ON EUET05 = wr.AVAVCD
                                                              AND wr.AVVLCD = 'WR'
                WHERE   EUET04 <> '';

	-- certainty date fields

        TRUNCATE TABLE EDW_Staging.dbo.tmp_CertaintyFields;

        INSERT  INTO EDW_Staging.dbo.tmp_CertaintyFields
                SELECT  LTRIM(RTRIM(EYAOCD)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        LTRIM(RTRIM(EYAADT)) AS DateValue ,
                        LTRIM(RTRIM(EYAPTX)) AS DiaryDesc ,
                        LTRIM(RTRIM(EYAEVN)) AS UserName ,
                        LTRIM(RTRIM(EYASCD)) AS Branch ,
                        LTRIM(RTRIM(EYATCD)) AS GeniusUser ,
                        LTRIM(RTRIM(EYAVCD)) AS BrokerCode ,
                        LTRIM(RTRIM(EYCHCD)) AS AssuredCode ,
                        LTRIM(RTRIM(EYALCD)) AS DiaryType ,
                        EYAFNB AS DiaryEntry
                FROM    SRC_GENIUS_DB.dbo.DDEYDF00
                WHERE   EYALCD IN ( 'POLISS', 'POLBND', 'POLREC', 'POLSNT',
                                    'BOOK', 'RDYMDL', 'MODEL' )
                        -- AND EYAWST <> '1' Removed 1/15/2016
                        AND LTRIM(RTRIM(EYAOCD)) <> '';

        TRUNCATE TABLE EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid;

        INSERT  INTO EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
                SELECT	DISTINCT
                        PolicyNumber COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        CAST(NULL AS DATETIME) AS DateBound ,
                        CAST(NULL AS DATETIME) AS DatePolicyDocsIssued ,
                        CAST(NULL AS DATETIME) AS DatePolicyDocsSentToBroker ,
                        CAST(NULL AS DATETIME) AS DatePolicyDocsReceivedFromBroker ,
                        CAST(NULL AS DATETIME) AS DateBooked ,
                        CAST(NULL AS DATETIME) AS DateReadyForModelling ,
                        CAST(NULL AS DATETIME) AS DateModelled
                FROM    EDW_Staging.dbo.tmp_CertaintyFields
                WHERE   PolicyNumber <> '001';

        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DatePolicyDocsIssued = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'POLISS';


        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DateBound = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                             2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'POLBND';


        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DatePolicyDocsReceivedFromBroker = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'POLREC';


        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DatePolicyDocsSentToBroker = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'POLSNT';



        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DateBooked = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'BOOK';


        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DateReadyForModelling = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'RDYMDL';


        UPDATE  EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid
        SET     DateModelled = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), fld.DateValue),
                                             2, 6))), 2)
        FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                INNER JOIN EDW_Staging.dbo.tmp_CertaintyFields fld ON grid.PolicyNumber = fld.PolicyNumber
        WHERE   fld.DiaryType = 'MODEL';


        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_CERTAINTY_DATES;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_POLICY_CERTAINTY_DATES
                SELECT  cert.PolicyNumber ,
                        DateBound ,
                        DatePolicyDocsIssued ,
                        DatePolicyDocsSentToBroker ,
                        DatePolicyDocsReceivedFromBroker ,
                        DateBooked ,
                        DateReadyForModelling ,
                        DateModelled ,
                        contract_certainty_desc ,
                        policy_wording_desc
                FROM    EDW_Staging.dbo.tmp_CertaintyFieldsDateGrid grid
                        RIGHT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_CERTAINTY cert ON cert.PolicyNumber = grid.PolicyNumber COLLATE DATABASE_DEFAULT;

        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     IS_ORIG_BRK = org.IsThereOrigBrk
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                INNER JOIN EDW_Staging.dbo.MAP_POLICY_IsThereOrigBrk org ON org.PolicyNumber = PLCY_NBR
		WHERE	ATT.policy_source in ('GENIUS','Not classified at this level');

        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     CERTAINTY_DESC = cer.contract_certainty_desc ,
                WORDING = cer.policy_wording_desc ,
                DatePolicyDocsIssued = cer.DatePolicyDocsIssued ,
                DatePolicyDocsSentToBroker = cer.DatePolicyDocsSentToBroker ,
                DatePolicyDocsReceivedFromBroker = cer.DatePolicyDocsReceivedFromBroker
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_CERTAINTY_DATES cer ON cer.PolicyNumber = PLCY_NBR
		WHERE	ATT.policy_source = 'GENIUS'

	/* Tom Quinn 15-Nov-2010
	Code to add the Broker UMR and SIF_OIF fields to ATT_PLCY_EDW
	2022-08-09	Masha Shtaveman Modified to include all policies
	2023-02-02	Masha Shtaveman Additional condition PROPG for Broker UMR
	*/
        TRUNCATE TABLE EDW_Staging.dbo.MAP_POLICY_BrokerUMR;

        INSERT  INTO EDW_Staging.dbo.MAP_POLICY_BrokerUMR
		SELECT LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
				CASE WHEN TRIM(zuMA.MAMAPC) IN ('CASTCQ','CASTC','CASTCM','CEARSB','CEAR','MARISB','MARI') THEN zuMY.MYEDR1 ELSE zuMY.MYEDR3 END  AS BrokerUMR ,
                MAMABN ,
                MAMAPC ,
                bm.BranchGroup
		FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master AS zuMA
    	JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS zuSK ON
 		    zuSK.SKMANU = zuMA.MAMANU AND
       		zuSK.SKMASE = zuMA.MAMASE AND
			--SF-129 Adding 'CASRP','CASH'  for UMR Policies 
    			zuSK.SKRECD = CASE WHEN TRIM(zuMA.MAMAPC) IN ('CASGQ','CASG','CASPQ','CASP','CASSPQ','CASSPL','CASRP','CASH') THEN 'LIA' ELSE --SF-129
              CASE WHEN TRIM(zuMA.MAMAPC) IN ('AVIASB','AVIAN','PROPSB','PROP','PROPG') THEN 'F05' ELSE 'POL' END END
 		JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS zuSF ON  
        		zuSF.SFMANU = zuSK.SKMANU AND
       		zuSF.SFMASE = zuSK.SKMASE AND
       		zuSF.SFRKRS = zuSK.SKRKRS AND
       		zuSF.SFSDSQ = '001'  
   		LEFT JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage AS zuCO ON
        		zuSF.SFMANU = zuCO.COMANU AND
       		zuSF.SFMASE = zuCO.COMASE AND
       		zuSF.SFRKRS = zuCO.CORKRS AND
       		zuSF.SFSDSQ = zuCO.COSDSQ AND 
			--SF-129 Adding 'CASRP','CASH'  for UMR Policies 
    			zuCO.COCTCO = CASE WHEN TRIM(zuMA.MAMAPC) IN ('CASG','CASGQ','CASTC','CASTCQ','CASTCM','CASHL','CASHLQ','CEAR','CEARSB','MARI','MARISB','PROPG','CASRP','CASH') THEN 'DATA' ELSE 'OCC' END  --SF-129
    		LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zuMO ON zuCO.COMANU = zuMO.M0MANU AND zuCO.COMASE = zuMO.M0MASE AND zuCO.CORKRS = zuMO.M0RKRS AND zuCO.COSDSQ = zuMO.M0SDSQ AND zuCO.COCVSQ = zuMO.M0CVSQ
   		LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zuMY ON zuMO.M0EDSG = zuMY.MYEDSG   
		LEFT JOIN EDW_Staging.dbo._USBranchMappings bm ON  bm.Branch = MAMABN
		WHERE ISNULL( CASE WHEN TRIM(zuMA.MAMAPC) IN ('CASTC','CASTCM','CEAR','MARI') THEN zuMY.MYEDR1 ELSE zuMY.MYEDR3 END,'') <> ''
		AND BranchGroup <> 'USA'		;
      
	            --SELECT  t1.*
             --   FROM    ( SELECT    LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
             --                       MYEDR3 AS BrokerUMR ,
             --                       MAMABN ,
             --                       MAMAPC ,
             --                       bm.BranchGroup
             --             FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master ,
             --                       SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ,
             --                       SRC_GENIUS_DB.dbo.ZUM0DF00 ,
             --                       SRC_GENIUS_DB.dbo.ZUMYDF00 ,
             --                       EDW_Staging.dbo._USBranchMappings bm
             --             WHERE     MAMANU = COMANU
             --                       AND MAMASE = COMASE
             --                       AND COMANU = M0MANU
             --                       AND COMASE = M0MASE
             --                       AND COCVSQ = M0CVSQ
             --                       AND M0EDSG = MYEDSG
             --                       AND bm.Branch = MAMABN
             --                       AND LTRIM(RTRIM(MYEDR3)) <> ''
             --                       AND MAMAPC IN ( 'CASG' )
             --                       AND MYEDDC = 'GBED1P'
             --                       AND COCTCO = 'DATA'
             --                       AND BranchGroup <> 'USA'
             --             UNION ALL
             --             SELECT    LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
             --                       MYEDR1 AS BrokerUMR ,
             --                       MAMABN ,
             --                       MAMAPC ,
             --                       bm.BranchGroup
             --             FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master ,
             --                       SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ,
             --                       SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ,
             --                       SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ,
             --                       EDW_Staging.dbo._USBranchMappings bm
             --             WHERE     MAMANU = COMANU
             --                       AND MAMASE = COMASE
             --                       AND COMANU = M0MANU
             --                       AND COMASE = M0MASE
             --                       AND COCVSQ = M0CVSQ
             --                       AND M0EDSG = MYEDSG
             --                       AND bm.Branch = MAMABN
             --                       AND LTRIM(RTRIM(MYEDR1)) <> ''
             --                       --AND mamapc IN ( 'CEAR', 'MARI' , 'CASTCM' , 'CASTC')
             --                       AND ( ( MAMAPC IN ( 'CASTCM', 'CASTC' )
             --                               AND MYEDDC = 'TCED2P'
             --                             )
             --                             OR ( MAMAPC IN ( 'CEAR', 'MARI' )
             --                                  AND MYEDDC = 'POLEX1'
             --                                )
             --                           )
             --                       AND COCTCO = 'DATA'
             --                       AND BranchGroup <> 'USA'
             --             UNION ALL
             --             SELECT    LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
             --                       MYEDR3 AS BrokerUMR ,
             --                       MAMABN ,
             --                       MAMAPC ,
             --                       bm.BranchGroup
             --             FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master ,
             --                       SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ,
             --                       SRC_GENIUS_DB.dbo.ZUM0DF00 ,
             --                       SRC_GENIUS_DB.dbo.ZUMYDF00 ,
             --                       EDW_Staging.dbo._USBranchMappings bm
             --             WHERE     MAMANU = COMANU
             --                       AND MAMASE = COMASE
             --                       AND COMANU = M0MANU
             --                       AND COMASE = M0MASE
             --                       AND COCVSQ = M0CVSQ
             --                       AND M0EDSG = MYEDSG
             --                       AND bm.Branch = MAMABN
             --                       AND LTRIM(RTRIM(MYEDR3)) <> ''
             --                       AND MAMAPC NOT IN ( 'CASTC', 'CASG',
             --                                           'CEAR', 'MARI' )
             --                       AND COCTCO = 'OCC'
             --                       AND BranchGroup <> 'USA'
             --           ) t1;

        

        TRUNCATE TABLE EDW_STAGING.dbo.MAP_POLICY_SIF_OIF
        INSERT  INTO EDW_STAGING.dbo.MAP_POLICY_SIF_OIF
                SELECT DISTINCT
                        LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        CASE WHEN cov.COCTCO = 'PREM' AND LTRIM(RTRIM(ext.MYC103)) = 'Y' AND LTRIM(RTRIM(MYCO09)) = 'Y' AND mst.MAMABN = 'LABUAN' THEN 'RMF' --PG--PREM coverage MYC103 is the Retakaful indicator
							 WHEN cov.COCTCO = 'PREM' AND LTRIM(RTRIM(ext.MYC103)) = 'Y' AND LTRIM(RTRIM(MYCO09)) = 'N' AND mst.MAMABN = 'LABUAN' THEN 'ROF'
						     WHEN LTRIM(RTRIM(MYCO09)) = 'Y' THEN 'SIF'
                             WHEN LTRIM(RTRIM(MYCO09)) = 'N' THEN 'OIF'
                             ELSE LTRIM(RTRIM(MYCO09))
                        END AS SIF_OIF ,
                        mst.MAMABN ,
                        mst.MAMAPC ,
                        bm.BranchGroup 
                FROM    SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                                     AND cov.COMASE = ced.M0MASE
                                                                     AND cov.CORKRS = ced.M0RKRS
                                                                     AND cov.COSDSQ = ced.M0SDSQ
                                                                     AND cov.COCVSQ = ced.M0CVSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master mst ON cov.COMANU = mst.MAMANU
                                                                            AND cov.COMASE = mst.MAMASE
                        INNER JOIN EDW_Staging.dbo._USBranchMappings bm ON bm.Branch = MAMABN
                WHERE   cov.COCTCO = CASE WHEN cov.COCTCO = 'PREM' AND MAMABN ='LABUAN' THEN 'PREM'--PG--PREM coverage MYC103 is the Retakaful indicator 
				                          WHEN cov.COPRCO IN ( 'PROP', 'PROPSB', 'CASP',
                                                               'CASPQ' ) THEN 'OCC'
                                          ELSE 'DATA'
                                     END
                        AND cov.COSDSQ = '001'
                        AND MACNCD IN ( 'AWSP', 'AWLL', 'AWLB' )
                        AND MAMABN IN ( 'LABUAN', 'SNGLYD', 'SNGPOR', 'SINGAST', 'DUBAI' )  -- 2025-11-11 Robert McGonigle Added Dubai branch to SIF_OIF (Onshore/Offshore flag) CCB-14499.
                        AND LTRIM(RTRIM(MYCO09)) <> ''
                        AND BranchGroup <> 'USA'
    
    
	-------------------------------------------------------------------

        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     SIF_OIF = org.SIF_OIF
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                INNER JOIN EDW_Staging.dbo.MAP_POLICY_SIF_OIF org ON org.PolicyNumber = PLCY_NBR;

        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
        SET     BrokerUMR = org.BrokerUMR
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                INNER JOIN EDW_Staging.dbo.MAP_POLICY_BrokerUMR org ON org.PolicyNumber = PLCY_NBR;

	/*SD-178311 will now be updated through kalido view
	-- Update number of lawyers for genius policies

			UPDATE 
				   edw_preprod.dbo.att_plcy_edw
			SET
				   NumLawyers=nl.numberoflawyers 
			FROM
			edw_preprod.dbo.att_plcy_edw att_plcy inner join 
			EDW_STAGING.dbo.MAP_POLICY_NumLawyers nl
				   on  nl.policynumber collate database_default = att_plcy.plcy_nbr
	*/
			       
-- UPDATE RenewalNotMatchExpiry
		/*SD-178311 Porting code from [EDW_Staging].[dbo].[usp_STG_CBE_Policy_AdditionalColumns] to populate MAP_POLICY_RenewalNotMatchExpiry table*/
			TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_RenewalNotMatchExpiry;

			INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_RenewalNotMatchExpiry]
					   ([PolicyNumber]
					   ,[RenewalNotMatchExpiry])
				SELECT ltrim(rtrim(maporf)) as PolicyNumber
						, ltrim(rtrim(myco13)) as RenewalNotMatchExpiry
			  FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
								  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
								  SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
								  SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
								  SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
								  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
								  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
								  SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
			WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('CASP', 'CASPQ')) 
							AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
							AND (LTRIM(RTRIM(SRC_GENIUS_DB.dbo.ZUMYDF00.MYCO13)) <> '');

			UPDATE 
				   edw_preprod.dbo.att_plcy_edw
			SET
				   RenewalNotMatchExpiry=nl.RenewalNotMatchExpiry collate database_default
			FROM  EDW_PREPROD.dbo.att_plcy_edw att_plcy 
			INNER JOIN 
				EDW_STAGING.dbo.MAP_POLICY_RenewalNotMatchExpiry nl
				   on  nl.policynumber collate database_default = att_plcy.plcy_nbr;

	-- Update EXP_DATE_GEN_WARRANTIES for genius policies

			update attp
			set EXP_DATE_GEN_WARRANTIES = edw_staging.dbo.udfOconv(MYEDD1)
			FROM src_genius_db.dbo.ZUMADF00_master mst
			LEFT OUTER JOIN src_genius_db.dbo.ZUSKDF00_Section sec ON mst.MAMANU = sec.SKMANU AND mst.MAMASE = sec.SKMASE
			LEFT OUTER JOIN src_genius_db.dbo.ZUSFDF00_SectionDetail secd ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE AND sec.SKRKRS = secd.SFRKRS
			LEFT OUTER JOIN src_genius_db.dbo.ZUCODF00_Coverage cov	ON secd.SFMANU = cov.COMANU AND secd.SFMASE = cov.COMASE AND secd.SFRKRS = cov.CORKRS AND secd.SFSDSQ = cov.COSDSQ
			LEFT OUTER JOIN src_genius_db.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU AND cov.COMASE = ced.M0MASE AND cov.CORKRS = ced.M0RKRS AND cov.COSDSQ = ced.M0SDSQ AND cov.COCVSQ = ced.M0CVSQ
			LEFT OUTER JOIN src_genius_db.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
			inner join EDW_PREPROD.dbo.ATT_PLCY_EDW attp on attp.PLCY_NBR = MAPORF collate Latin1_General_CI_AI 
			WHERE 
				( cov.COCTCO = 'AGL'
				  AND MAMAPC = 'casp'
				  AND SFC2CD IN ( 'C41', 'C4K' )
				  AND MYEDD1 <> '0'
				)
				OR ( cov.COCTCO = 'CONT'
					 AND MAMAPC = 'CEAR'
					 AND MYEDD1 <> '0'
				   )

/*   Gray Eastaugh 2021-07-29	 -- Add special case actuarial lob mapping for policies (PG&E)      */
/*   Robert Chamberlain 2022-07-13 --Commented out policy specific updates, replaced with update logic using stg table specific to these policies*/
			--UPDATE 
			--	   edw_preprod.dbo.att_plcy_edw
			--SET
			--	   ACTUARIAL_LOB='Bermuda GC - PGE21'
			--WHERE
			--	plcy_nbr IN ('C070425/001')

			--UPDATE 
			--	   edw_preprod.dbo.att_plcy_edw
			--SET
			--	   ACTUARIAL_LOB='Bermuda GC - PGE20'
			--WHERE
			--	plcy_nbr IN ('C063769/001')


			UPDATE ATT_PLCY
			SET ACTUARIAL_LOB = ACT_LOB_OW.ACTUARIAL_LOB
			FROM EDW_PREPROD.dbo.att_plcy_edw ATT_PLCY
			INNER JOIN EDW_Staging.dbo.STG_CBE_ACT_LOB_Overwrite ACT_LOB_OW
			ON ATT_PLCY.PLCY_NBR = ACT_LOB_OW.PLCY_NBR			

			--Change made for OpenBox EDW2 integration: 
			--Moved MPD BRANCH UPDATE from Insight SSIS solution to this proc to ensure OB MPD records have the update applied.
			UPDATE mpd
			SET mpd.BRANCH = bg.BRANCH_BE
			, mpd.BRCH_GRP = bg.[Branch Group]
			, mpd.BRANCH_CD = bg.[Branch Code]
			, mpd.BRANCH_NAME = bg.[Branch Name]
			, mpd.BRCHGRP_CD = bg.[Branch Group Code]
			, mpd.BRCH_GRP_NAME = bg.[Branch Group Name]
			FROM    EDW_PREPROD..MAP_POLICY_DIRECT mpd
					JOIN EDW_PREPROD..ATT_PLCY_EDW p ON p.BE_ID = mpd.PLCY
					CROSS APPLY (SELECT BE_ID,branch_cd , be_name FROM EDW_PREPROD..att_branch WHERE branch_cd = 'LLYSING' AND end_date = '9999-12-31') new_b
					JOIN EDW_PREPROD..LOOKUP_POLICY_BRANCH_GRP_BRANCH bg ON new_b.BE_ID = bg.BRANCH_BE
			WHERE   mpd.PLCY_NBR IN (SELECT sPolicyReference COLLATE DATABASE_DEFAULT
			FROM AW_STG.openbox_insight.stage_policy_llysing)  -- view based on lloyds ring fenced area


			--Deactivating   Genius insert part of  EDW2 Genius Project	 

        --INSERT  INTO [EDW_PREPROD].[dbo].[ATT_PLCY_EDW]
        --        ( [BE_ID] ,
        --          [START_DATE] ,
        --          [END_DATE] ,
        --          [BE_NAME] ,
        --          [PLCY_CD] ,
        --          [MSTR_PLCY_CD] ,
        --          [UW__1] ,
        --          [PGM_] ,
        --          [POLICY_SOURCE] ,
        --          [PGM_PROGRAM_MANAGER] ,
        --          [DR_TYPEOFORG] ,
        --          [DR_CORECRAFT] ,
        --          [COMM_P_1] ,
        --          [WRTTN_DT] ,
        --          [PLCY_ADMITTED_FLAG] ,
        --          [RECVD_DT] ,
        --          [QUOTE_DT] ,
        --          [ICP] ,
        --          [POLICY_SUBPRODUCT] ,
        --          [DR_GOALGROUP] ,
        --          [BOUND_DT] ,
        --          [ICP_FLAG] ,
        --          [US_BUSINESS_TYPE] ,
        --          [ADR_LEVEL] ,
        --          [PGM_POL_REVENUE] ,
        --          [PGM_SECONDARY_CODE] ,
        --          [POL_COUNT_NUMBER] ,
        --          [DR] ,
        --          [DR_PUBLICFLAG] ,
        --          [DR_REINSURANCEONLY] ,
        --          [DR_SUBPROGRAM] ,
        --          [DR_TYPEOFORGID] ,
        --          [DR_SIDEADIC] ,
        --          [DR_PLANGROUP] ,
        --          [DR_LINEOFBUSINESS] ,
        --          [DR_LEADGROUP] ,
        --          [PLCY_ENDRSMNT_NUM] ,
        --          [PLCY_NBR] ,
        --          [PLCY_RENEW_OF] ,
        --          [LAST_UPDT_DT] ,
        --          [AWAC_PCT_SHARE] ,
        --          [INCEPT__1] ,
        --          [EXP__1] ,
        --          [PENDLIT_DT] ,
        --          [US_BUSINESS_TYPE_FLAG] ,
        --          [POL_COUNT_TYPE] ,
        --          [DR_SUBDEFENSEIVO] ,
        --          [DR_SOURCE] ,
        --          [DR_ASPN] ,
        --          [DR_STATUSCOMMENTS] ,
        --          [DR_SUBMISSIONID]
        --        )
        --        SELECT  PolicyCode AS BE_ID ,
        --                '01/01/2008' AS START_DATE ,
        --                '12/31/9999' AS END_DATE ,
        --                PolicyName AS BE_NAME ,
        --                PolicyCode AS PLCY_CD ,
        --                PolicyCode AS MSTR_PLCY_CD ,
        --                UnderwritingYear AS UW__1 ,
        --                PGM_PrimaryClass AS PGM_ ,
        --                PolicySource AS POLICY_SOURCE ,
        --                PGM_ProgramManager AS PGM_PROGRAM_MANAGER ,
        --                DRTypeOfOrg AS DR_TYPEOFORG ,
        --                DRCoreCraft AS DR_CORECRAFT ,
        --                Commission_Percent AS COMM_P_1 ,
        --                PolicyWrittenDate AS WRTTN_DT ,
        --                AdmittedFlag AS PLCY_ADMITTED_FLAG ,
        --                CAST(DateRecieved AS DATETIME) AS RECVD_DT ,
        --                DateQuoted AS QUOTE_DT ,
        --                ICP AS ICP ,
        --                PolicySubProduct AS POLICY_SUBPRODUCT ,
        --                DRGoalGroup AS DR_GOALGROUP ,
        --                CAST(BoundDate AS DATETIME) AS BOUND_DT ,
        --                ICP_FLAG AS ICP_FLAG ,
        --                USBusType AS US_BUSINESS_TYPE ,
        --                ADRLevel AS ADR_LEVEL ,
        --                PGM_RevenuePerPolicy AS PGM_POL_REVENUE ,
        --                PGM_SecondaryClass AS PGM_SECONDARY_CODE ,
        --                NULL AS POL_COUNT_NUMBER ,
        --                DRPrimaryExcess AS DR ,
        --                DRPublicFlag AS DR_PUBLICFLAG ,
        --                DRReinsuranceOnly AS DR_REINSURANCEONLY ,
        --                DRSubprogram AS DR_SUBPROGRAM ,
        --                DRTypeOfOrgID AS DR_TYPEOFORGID ,
        --                DRSideADIC AS DR_SIDEADIC ,
        --                DRPlanGroup AS DR_PLANGROUP ,
        --                DRLineOfBusiness AS DR_LINEOFBUSINESS ,
        --                DRLeadGroup AS DR_LEADGROUP ,
        --                PolicyEndorsementNumber AS PLCY_ENDRSMNT_NUM ,
        --                PolicyReferenceID AS PLCY_NBR ,
        --                PolicyRenewalOf AS PLCY_RENEW_OF ,
        --                CAST(LastUpdatedDate AS DATETIME) AS LAST_UPDT_DT ,
        --                AWAC_Percent_Share AS AWAC_PCT_SHARE ,
        --                PolicyInceptionDate AS INCEPT__1 ,
        --                PolicyExpiryDate AS EXP__1 ,
        --                PendingLitDate AS PENDLIT_DT ,
        --                USBusTypeFlag AS US_BUSINESS_TYPE_FLAG ,
        --                NULL AS POL_COUNT_TYPE ,
        --                DRSubDefenseIVO AS DR_SUBDEFENSEIVO ,
        --                DRSource AS DR_SOURCE ,
        --                DRASPN AS DR_ASPN ,
        --                DRStatusComments AS DR_STATUSCOMMENTS ,
        --                DRSubmissionID AS DR_SUBMISSIONID
        --        FROM    EDW_Staging.dbo.STG_CBE_POLICY_SPECIAL POL; 

		
			--Deactivating   Genius insert part of  EDW2 Genius Project	 


		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id ,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name ,
            @pn_rows_processed = @vn_rows_processed ,
            @pdt_data_datetime = @vdt_data_datetime ,
            @pdt_process_start_datetime = @vdt_process_start_datetime ,
            @pdt_process_end_datetime = @vdt_process_end_datetime ,
            @pn_error_number = @vn_error , @ps_comment = NULL ,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name ,
            @pn_rows_processed = @vn_rows_processed ,
            @pdt_process_start_datetime = @vdt_process_start_datetime ,
            @pdt_data_datetime = @vdt_data_datetime ,
            @pdt_process_end_datetime = @vdt_process_end_datetime ,
            @pn_error_number = @vn_error , @ps_comment = @vs_user_message ,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name ,
            @object_name = @vs_object_name , @user_message = @vs_user_message ,
            @status = 0 , @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH


