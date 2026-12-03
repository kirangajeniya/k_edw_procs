-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Post_Build_RS_DIRECT_CLAIM


CREATE PROCEDURE [SSIS].[usp_DRW_Post_Build_RS_DIRECT_CLAIM]
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_Post_Build_RS_DIRECT_CLAIM
	**		Desc:	Post Build Update proc for RS_DIRECT_CLAIM
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/30/2013	Tom Pickrell		initial version
	**		02/04/2013	Tom Pickrell		add aslob changes per Murzena
	**		02/13/2013	Tom Pickrell		remove stat creation
	**		02/25/2013	Tom Pickrell		remove update stats on RS_DIRECT_CLAIM
	**		06/12/2013  Masha Shtaveman		Update Reinsurance Designation 1 and 2 in RS_DIRECT_CLAIM for Genius on the transaction level
	**      08/19/2013  Masha Shtaveman     Update RD codes on the policy level for historical Genius transactions
	**      12/10/2013  Tom Quinn			Revise Action Code Logic as per Marshall Grossack
	**      03/04/2014  Tom Quinn			Revise Action Code Logic for SME claims to use Severity Code
	**      03/14/2014  Tom Quinn 			Lloyds ICP Updates
	**		07/16/2014	Masha Shtaveman		Modify population of the RD code for Genius loss reserves to work for the claims with multiple sections
	**		07/22/2014	Tom Quinn			Fix Claim Handler Name James Minniti
	**		11/10/2014	Tom Quinn			Update for AWAC Singapore Lloyds Delta
	**		09/02/2015  Robert Mc Gonigle  Updated to take advantage of partitioning of edw_preprod.whsusr.rs_direct_claim.
	**                                   AccuRev #1658. INC0229633, CCB #5552.
	**		05/10/2016	Max Gluzman			Update ICP Logic for LLOYDS
	**		12/12/2018	Tom Pickrell		Move US Icp updates to this proc so it's only done once
	**		01/24/2020	Pavan Modem			Singapore(AWSP) Icp updates to 0 
	**		04/15/2021  Robert Mc Gonigle   ICP code moved to new edw_preprod.dbo.usp_populate_DIRECT_CLAIM_ICP created as part of EDW2 Genius integration.
	**		12/15/2021	Tom Pickrell		Update DIRECT_MSTR_PLCY_OID that points to invalid state for PR for ceded claim
	**		01/24/2025	Vl.Savchuk			Get rid of _IN tables
	**		05/19/2025	Vl.Savchuk			DENG-59 Updating of RS_DIRECT_* records created by current build only
******************************************************************************/


    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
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
		
            DECLARE @vdt_partition_date DATETIME
            SELECT  @vdt_partition_date = current_partition_date
            FROM    EDW_PREPROD.dbo.partition_manager
            WHERE   table_name = 'ALL'

			DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
			DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

			-- FIX the Claims ASLOBs for those wrongly converted claims using lookup table

			-- First do the TDS
			UPDATE  TDS
			SET     CLM_TXN_ASLOB = Lookup.AIG_ASLOB
			FROM    EDW_PREPROD.dbo.MAP_CLM map
					INNER JOIN EDW_PREPROD.dbo.TDS_CLAIM TDS ON map.BE_ID = TDS.CLAIM_SECTION
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_AIG_CLAIMS_ASLOBS Lookup ON map.CLM_MSTR_REF = Lookup.Genius_Claim AND TDS.CLM_TXN_ASLOB <> Lookup.AIG_ASLOB
			WHERE   ( map.END_DATE > GETDATE() ) AND ( GETDATE() >= map.START_DATE )

			-- then update the RS
			UPDATE  RC
			SET     CLM_TXN_ASLOB = TDS.CLM_TXN_ASLOB
			FROM    EDW_PREPROD.dbo.TDS_CLAIM TDS
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RC ON TDS.CLM_TXN_HDR = RC.Clm_Txn_Hdr AND TDS.CLM_TXN_AMT = RC.Clm_Txn_Amt AND TDS.CLAIM_SECTION = RC.CLM_SECT_OID AND TDS.Direct_Master_Policy = RC.DIRECT_MSTR_PLCY_OID AND TDS.CLM_TXN_ASLOB <> RC.CLM_TXN_ASLOB
			WHERE RC.accounting_period_date = @vdt_partition_date
				AND (RC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RC.accounting_period_date, RC.insert_datetime, @builds_count) = 1 )


			---

			TRUNCATE TABLE EDW_PREPROD.dbo.TMP_CLM_ACTN_DRW

			INSERT INTO EDW_PREPROD.dbo.TMP_CLM_ACTN_DRW
			SELECT  CLM_SECT_OID
				  , SUM(CLM_IND_RES_USD + CLM_IND_PD_USD + CLM_DEF_PD_USD + CLM_DEF_RES_USD) AS TOTAL_CLM_IND_DEF_USD
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			WHERE   source_key = 3
			GROUP BY CLM_SECT_OID

	-- updated 12/10/2013 based upon feedback from Marshall. 
	
			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     ACTN_CD = CASE WHEN TOTAL_CLM_IND_DEF_USD IS NOT NULL AND ABS(TOTAL_CLM_IND_DEF_USD) > 50000
								   THEN 'CSR'
								   WHEN ( TOTAL_CLM_IND_DEF_USD IS NULL OR TOTAL_CLM_IND_DEF_USD <= 50000
										) AND SEVERITY_CODE IN ( '1' , '4/1' ,'2' , '4/2')
								   THEN 'CSD'
								   WHEN ( TOTAL_CLM_IND_DEF_USD IS NULL OR TOTAL_CLM_IND_DEF_USD <= 50000
										) AND SEVERITY_CODE IN ( '3'  )
								   THEN 'CSC'
								   WHEN ( TOTAL_CLM_IND_DEF_USD IS NULL OR TOTAL_CLM_IND_DEF_USD <= 50000
										) AND SEVERITY_CODE IN (   '4/3' )
								   THEN 'CSB'
								   ELSE '-9999'
							  END
							  
			FROM    EDW_PREPROD.dbo.MAP_CLM_EDW CLM
					LEFT OUTER JOIN EDW_PREPROD.dbo.TMP_CLM_ACTN_DRW TMP ON CLM.BE_ID = TMP.CLM_SECT_OID
					left outer join EDW_PREPROD.dbo.map_policy_direct mpd
					on mpd.BE_ID = clm.MSTR_PLCY_PARENT 
			WHERE   CLAIM_SOURCE = 'iVOS'
			and BRCH_GRP_NAME+PLCY_LOB_NAME in (
				'BermudaD&O Side A DIC',
				'BermudaE&O',
				'BermudaE&O Lawyers',
				'BermudaGeneral Liability',
				'BermudaHospital Professional Liab.',
				'BermudaManaged Care E&O Liability',
				'BermudaProducts',
				'BermudaUncoded',
				'EuropeD&O',
				'EuropeE&O',
				'EuropeGen. Liability',	
				'EuropeGeneral Liability',
				'USADirectors & Officers Excess',
				'USADirectors & Officers Insurance',
				'USAGeneral Liability'
			)

-- updated logic 12/10/2013 - low impact Claims
			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET    ACTN_CD		 = CASE WHEN TOTAL_CLM_IND_DEF_USD IS NOT NULL AND ABS(TOTAL_CLM_IND_DEF_USD) > 500
								   THEN 'CSR'
								   WHEN ( TOTAL_CLM_IND_DEF_USD IS NULL OR TOTAL_CLM_IND_DEF_USD <= 500
										) AND SEVERITY_CODE IN ( '1' , '4/1' ,'2' , '4/2' )
								   THEN 'CSD'
								   WHEN ( TOTAL_CLM_IND_DEF_USD IS NULL OR TOTAL_CLM_IND_DEF_USD <= 500
										) AND SEVERITY_CODE IN ( '3'  )
								   THEN 'CSC'
								   WHEN ( TOTAL_CLM_IND_DEF_USD IS NULL OR TOTAL_CLM_IND_DEF_USD <= 500
										) AND SEVERITY_CODE IN (   '4/3' )
								   THEN 'CSB'
								   ELSE '-9999'
							  END
					
			FROM    EDW_PREPROD.dbo.MAP_CLM_EDW CLM
					LEFT OUTER JOIN EDW_PREPROD.dbo.TMP_CLM_ACTN_DRW TMP ON CLM.BE_ID = TMP.CLM_SECT_OID
					left outer join EDW_PREPROD.dbo.map_policy_direct mpd
					on mpd.BE_ID = clm.MSTR_PLCY_PARENT 
			WHERE   CLAIM_SOURCE = 'iVOS'
			and BRCH_GRP_NAME+PLCY_LOB_NAME not in (
				'BermudaD&O Side A DIC',
				'BermudaE&O',
				'BermudaE&O Lawyers',
				'BermudaGeneral Liability',
				'BermudaHospital Professional Liab.',
				'BermudaManaged Care E&O Liability',
				'BermudaProducts',
				'BermudaUncoded',
				'EuropeD&O',
				'EuropeE&O',
				'EuropeGen. Liability',	
				'EuropeGeneral Liability',
				'USADirectors & Officers Excess',
				'USADirectors & Officers Insurance',
				'USAGeneral Liability'
			)			
			-- 2014-03-04
			-- Update SME claim action codes based upon Severity Code 
			update mce 
				set ACTN_CD = 'CS' + replace(SEVERITY_CODE,'International: ','')
			from 
				EDW_PREPROD.dbo.MAP_CLM_EDW mce
			inner join 
				EDW_PREPROD.dbo.map_policy_direct mpd
			on 
				mce.MSTR_PLCY_PARENT = mpd.BE_ID
			where 
				mpd.PLCY_PROD_DEPT_CD = 'C7' -- SME
				and CLAIM_SOURCE = 'IVOS'
				and SEVERITY_CODE like 'International%'


			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     ACTN_NAME = ACT.BE_NAME
				  , ACTN = ACT.OLD_BE_ID
			FROM    EDW_PREPROD.dbo.MAP_CLM_EDW CLM
					INNER JOIN EDW_PREPROD.cognos.ATT_ACTN ACT ON CLM.ACTN_CD collate database_default = ACT.ACTN_CD AND ACT.END_DATE = '12/31/9999'
			WHERE   CLM.CLAIM_SOURCE = 'iVOS'



	/***********************
	Added by TQ on 12/03/2009 per email
	Update to EDW_PREPROD.dbo.MAP_CLM_EDW 
	***********************/

			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Diane Parker'
				  , CLM_HNDLR_CD = 'DRW_DianeParker'
			WHERE   CLM_HNDLR_CD IN ( 'DWDIPA' , 'PARK0072' )


			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Meredith Akerlind'
			WHERE   CLM_HNDLR_CD IN ( 'DRW_MEREDITHAKERLIND' )


			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Steven Regula'
				  , CLM_HNDLR_CD = 'DRW_StevenRegula'
			WHERE   CLM_HNDLR_CD IN ( 'STEV0074' )

	-- Tom Quinn 11/29/2011
			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'David J Rock'
				  , CLM_HNDLR_CD = 'DRW_DAVIDJROCK'
				  , CLM_HNDLR = '116918016'
			WHERE   CLM_HNDLR_CD IN ( 'DWDARO' )


			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Jeffrey Blumenthal'
				  , CLM_HNDLR_CD = 'DRW_JEFFREYBLUMENTHAL'
				  , CLM_HNDLR = '121720916'
			WHERE   CLM_HNDLR_CD IN ( 'DWJEBL' )

			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Joseph Girdusky'
				  , CLM_HNDLR_CD = 'DRW_JOSEPHGIRDUSKY'
				  , CLM_HNDLR = '108770221'
			WHERE   CLM_HNDLR_CD IN ( 'DRW_JoeGirdusky' )

			-- Minniti
			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'James Minniti'
			WHERE   CLM_HNDLR_CD IN ( 'DRW_JAMESA.MINNITI' )

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     CLM_RES_USD_CALC = ROUND(clm_res_orig * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_IND_RES_USD_CALC = ROUND(CLM_IND_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_SAL_RES_USD_CALC = ROUND(CLM_SAL_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_SUB_RES_USD_CALC = ROUND(CLM_SUB_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_ALAE_RES_USD_CALC = ROUND(CLM_ALAE_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_DEF_RES_USD_CALC = ROUND(CLM_DEF_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_EXP_RES_USD_CALC = ROUND(CLM_EXP_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_LEG_RES_USD_CALC = ROUND(CLM_LEG_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
				  , CLM_LIT_RES_USD_CALC = ROUND(CLM_LIT_RES_ORIG * CLAIMTRANSACTIONFXRATE , 2)
			WHERE accounting_period_date = @vdt_partition_date
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )

	-- Claims RS fixes
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     CLM_TXN_ASLOB = '0'
			WHERE   accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
				AND CLM_TXN_ASLOB = '29210111'

			UPDATE  rs
			SET     CLM_TXN_ASLOB = '171'
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND mc.CLM_MSTR_REF = 'CCC0012/001-001' AND CLM_TXN_ASLOB = '0'

			UPDATE  rs
			SET     CLM_TXN_ASLOB = '260'
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			WHERE   rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
					AND mc.CLM_MSTR_REF IN ( 'CCO0001/002-001' , 'CCO0001/002-001' ,
										 'CCO0004/002-002' , 'CCO0006/001-001' ,
										 'CCO0006/001-001' , 'CCO0009/001-001' ,
										 'CCO0009/001-002' , 'CCO0009/001-002' ,
										 'CCO0011/001-003' , 'CCO0011/001-003' ,
										 'CCO0019/001-001' , 'CCO0019/001-001' ,
										 'CCO00466001-001' ) AND CLM_TXN_ASLOB = '0'

	-- 07-Apr-2010 issue with clm handler
			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Joseph Roskop'
				  , CLM_HNDLR = '104770116'
				  , CLM_HNDLR_CD = 'AW1JOR'
			WHERE   CLM_HNDLR_NAME = 'Joe Roskop'

	-- clm handler name fixes as per Jeff Hart 26-May-2010 TQ
			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Jan Haylett'
			WHERE   CLM_HNDLR_NAME = 'Haylett Jan'

			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Joseph Sappington'
			WHERE   CLM_HNDLR_NAME = 'Joe Sappington'

			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Linda D''Albis'
			WHERE   CLM_HNDLR_NAME = 'Mrs. Linda DAlbis'

			UPDATE  EDW_PREPROD.dbo.MAP_CLM_EDW
			SET     CLM_HNDLR_NAME = 'Sue Jarrell'
			WHERE   CLM_HNDLR_NAME = 'Suzanne Jarrell'

	-- fix claim cov issue link to plicy tq 13-jun-2010
	
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     direct_mstr_plcy_oid = cts.MapTo
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm
					INNER JOIN src_drw_db.dbo.MAP_CLM_TXN_STATE cts ON cts.direct_mstr_plcy_oid = clm.DIRECT_MSTR_PLCY_OID COLLATE database_default
			WHERE clm.accounting_period_date = @vdt_partition_date
				AND (clm.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(clm.accounting_period_date, clm.insert_datetime, @builds_count) = 1 )

	-- Claims temp fixes 
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     DIRECT_MSTR_PLCY_OID = 'DC146652NM2'
			WHERE   accounting_period_date = @vdt_partition_date
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
				AND DIRECT_MSTR_PLCY_OID = 'DC146652NV2'

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     DIRECT_MSTR_PLCY_OID = 'DC278399FL2'
			WHERE   accounting_period_date = @vdt_partition_date
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
				AND DIRECT_MSTR_PLCY_OID = 'DC278399NJ2'

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     DIRECT_MSTR_PLCY_OID = 'DC461648WA2'
			WHERE   accounting_period_date = @vdt_partition_date
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
				AND DIRECT_MSTR_PLCY_OID = 'DC461648CA2'

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			SET     DIRECT_MSTR_PLCY_OID = 'DC440615CA2'
			WHERE   accounting_period_date = @vdt_partition_date
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
				AND DIRECT_MSTR_PLCY_OID = 'DC440615MA2'


	-- end claims temp fixes

	/* --------------------------------
	TQ 2010-12-02
	invalid claim mapings 
	in genius clm nbr was changed
	need to delete obsolete claim codes
	----------------------------------*/
			DELETE  FROM EDW_PREPROD.dbo.MAP_CLM_EDW
			WHERE   CLM_CD IN ( SELECT  clm_cd
								FROM    edw_preprod.dbo.LOOKUP_CLAIMS_DELETE )


	/* Masha Shtaveman July-31-2012
	Update 2 new columns ( Reinsurance Designation 1 and 2 ) in RS_DIRECT_CLAIM
	*/
	/*Masha Shtaveman June-12-2013
	Modify Genius Update to be on the transaction level
	*/

	--Dragon
			UPDATE  RC
			SET     REINSDESIGNATIONCODE1 = AT.REINSDESIGNATIONCODE1
				  , REINSDESIGNATIONCODE2 = AT.REINSDESIGNATIONCODE2
			FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM RC
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON RC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
			WHERE   RC.accounting_period_date = @vdt_partition_date
				AND (RC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RC.accounting_period_date, RC.insert_datetime, @builds_count) = 1 )
				AND RC.source_key = 3 and RC.CLM_TXN_HDR NOT LIKE 'PROCEDE%'-- exclude procede transactions
	
		/*	OLD GENIUS LOGIC */
		/*--Genius
			UPDATE  RC
			SET     REINSDESIGNATIONCODE1 = MPR.REINSDESIGNATION1
				  , REINSDESIGNATIONCODE2 = MPR.REINSDESIGNATION2
			FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM RC
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON RC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
					INNER JOIN EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation MPR ON MPD.MSTR_PLCY_CD_2 = MPR.MSTR_PLCY_CD
			WHERE   AT.POLICY_SOURCE = 'GENIUS' AND RC.CLM_TXN_HDR NOT LIKE 'PROCEDE%' -- exclude procede transactions
			*/
			
			/* Update Reinsurance Designation on the transaction level for Genius*/
			/* Update Reinsurance Designation on the transaction level for Genius paid transactions */
			UPDATE rs
			SET 
			REINSDESIGNATIONCODE1 = rd.RD1Code,
			REINSDESIGNATIONCODE2 = rd.RD2Code
			from EDW_PREPROD.dbo.MAP_CLM_EDW mce
			inner join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			on rs.CLM_SECT_OID = mce.BE_ID
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on mpd.be_id = mce.mstr_plcy_parent
			inner join EDW_PREPROD.dbo.MAP_OUTSTANDING_PAYMENT mp
			on mp.be_id = rs.OUTSTANDING_PAYMENT_OID and mp.end_date = '12/31/9999'
			inner join EDW_Staging.dbo.MAP_TXN_RDCODE rd
			on rs.STATSHEADERSEQ = rd.StatsHeaderSeq collate database_default and 
			rs.STATSSECTIONSEQ = rd.StatsSectionSeq collate database_default
			where rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND mp.OUTSTANDING_PAYMENT_NAME = 'Payment'
			
		/* Update Reinsurance Designation for Genius reserve transactions with the latest value*/
			;
			WITH cte as
			(
			select distinct 
			rdx.PolicyNumber,
			rdx.LayerSeq,
			RD1Code,
			RD2Code 
			from EDW_Staging.dbo.MAP_TXN_RDCODE  rdx
			inner join (
				select 
				PolicyNumber, 
				LayerSeq,
				MAX(StatsHeaderSeq) StatsHeaderSeq,
				MAX(StatsAmountSeq) StatsAmountSeq
				from EDW_Staging.dbo.MAP_TXN_RDCODE  
				where RevenueCode not in ('CLM','LAE')
				group by PolicyNumber, 
				LayerSeq
				) maxie on maxie.PolicyNumber = rdx.PolicyNumber
				and maxie.LayerSeq = rdx.LayerSeq
				and maxie.StatsHeaderSeq = rdx.StatsHeaderSeq
				and maxie.StatsAmountSeq = rdx.StatsAmountSeq
				)

			UPDATE rs
			SET 
			REINSDESIGNATIONCODE1 = cte.RD1Code,
			REINSDESIGNATIONCODE2 = cte.RD2Code
			from EDW_PREPROD.dbo.MAP_CLM_EDW mce
			inner join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			on rs.CLM_SECT_OID = mce.BE_ID
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			--on mpd.be_id = mce.mstr_plcy_parent
			on mpd.be_id = RS.DIRECT_MSTR_PLCY_OID --MAS07162014
			inner join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW att
			on mpd.PLCY_SECT_DET = att.BE_ID 
			inner join EDW_PREPROD.dbo.MAP_OUTSTANDING_PAYMENT mp
			on mp.be_id = rs.OUTSTANDING_PAYMENT_OID and mp.end_date = '12/31/9999'
			join cte ON cte.PolicyNumber = mpd.PLCY_NBR collate database_default
			and cte.LayerSeq = RIGHT( att.PLCY_SECT_DET_CD, 3)collate database_default
			where rs.accounting_period_date = @vdt_partition_date 
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND mp.OUTSTANDING_PAYMENT_NAME <> 'Payment'
			AND rs.CLM_TXN_HDR NOT LIKE 'PROCEDE%'
			
			/*08/19/2013 MAS - Populate RD on the policy level for historical transactions		*/

			UPDATE  RC
			SET     REINSDESIGNATIONCODE1 = MPR.REINSDESIGNATION1
				  , REINSDESIGNATIONCODE2 = MPR.REINSDESIGNATION2
			FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM RC
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON RC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
					INNER JOIN EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation MPR ON MPD.MSTR_PLCY_CD_2 = MPR.MSTR_PLCY_CD
			WHERE   RC.accounting_period_date = @vdt_partition_date
			AND (RC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RC.accounting_period_date, RC.insert_datetime, @builds_count) = 1 )
			AND AT.POLICY_SOURCE = 'GENIUS' 
			AND RC.REINSDESIGNATIONCODE1 IS NULL 
			AND RC.CLM_TXN_HDR NOT LIKE 'PROCEDE%' -- exclude procede transactions
			

	-- miscodes starts

	/*
	21 CLAIMS 
	 U002405939/001	 21,141.91 		Code to ASLOB 20
	U005811781/001	 8,635.00 		Code to ASLOB 20
	U007476621/001	 21,692.00 		Code to ASLOB 20
			*/
			update rs
			set CLM_TXN_ASLOB = '20'
			from
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND CLM_TXN_ASLOB = '21'
			and PLCY_NBR in ( 'U002405939/001' , 'U005811781/001' , 'U007476621/001')

	-- Change aslob's to 194 per Murzena 2/4/13

			update rs
			set CLM_TXN_ASLOB = '194'
			from
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND rs.CLM_TXN_ASLOB = '212'
			and mpd.PLCY_NBR in ( 'CCA0008/001')
			and mpd.RISK_LOC_ST_CD = 'AL'
			and mc.CLM_MSTR_REF = 'CCA0008/001-001'

			update rs
			set CLM_TXN_ASLOB = '194'
			from
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND rs.CLM_TXN_ASLOB = '212'
			and mpd.PLCY_NBR in ( 'CCA0030/002')
			and mpd.RISK_LOC_ST_CD = 'FL'
			and mc.CLM_MSTR_REF = 'CCA0030/002-001'

			update rs
			set CLM_TXN_ASLOB = '194'
			from
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND rs.CLM_TXN_ASLOB = '212'
			and mpd.PLCY_NBR in ( 'CCA0040/002')
			and mpd.RISK_LOC_ST_CD = 'FL'
			and mc.CLM_MSTR_REF = 'CCA0040/002-001'

			update rs
			set CLM_TXN_ASLOB = '194'
			from
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND rs.CLM_TXN_ASLOB in ('193','212')
			and mpd.PLCY_NBR in ( 'CCA0046/001')
			and mpd.RISK_LOC_ST_CD = 'FL'
			and mc.CLM_MSTR_REF in ('CCA0046/001-001','CCA0046/001-002')

			update rs
			set CLM_TXN_ASLOB = '194'
			from
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM mc ON mc.CLM_SECT = rs.CLM_SECT_OID AND mc.END_DATE = '12/31/9999'
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND rs.CLM_TXN_ASLOB = '212'
			and mpd.PLCY_NBR in ( 'CCA0050/001')
			and mpd.RISK_LOC_ST_CD = 'FL'
			and mc.CLM_MSTR_REF = 'CCA0050/001-001'

	-- miscodes ends

		-- Update DIRECT_MSTR_PLCY_OID that points to invalid state for PR for ceded claim
		update EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
		set DIRECT_MSTR_PLCY_OID = 'DC2905055PR2' 
		where accounting_period_date = @vdt_partition_date
		AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
		AND DIRECT_MSTR_PLCY_OID = 'DC2905055PRI2'
		 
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

