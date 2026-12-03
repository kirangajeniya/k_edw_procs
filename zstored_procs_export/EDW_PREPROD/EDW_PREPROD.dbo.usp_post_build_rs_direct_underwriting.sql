-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_post_build_rs_direct_underwriting

 
CREATE PROCEDURE [dbo].[usp_post_build_rs_direct_underwriting]
AS /*****************************************************************************
	**		Name:	SSIS.usp_DRW_Post_Build_RS_DIRECT_UNDERWRITING
	**		Desc:	Post Build Update proc for RS_DIRECT_UNDERWRITING
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/30/2013	Tom Pickrell		initial version
	**		02/01/2013	Tom Pickrell		remove code to change risk loc state to CN
	**		02/03/2013	Tom Pickrell		temp code to remove padded spaces in txn_prod_dept_cd 
	**		02/04/2013	Tom Pickrell		Stat Miscodes added
	**		02/13/2013	Tom Pickrell		Remove stat creation
	**		02/15/2013	Tom Pickrell		remove temp code to remove padded spaces in txn_prod_dept_cd 
	**		02/20/2013	Tom Pickrell		move rebuild of idx_load_earnings on RS_DIRECT_UNDERWRITING_IN to usp_lloyds_post_build proc
	**		03/22/2013	Tom Pickrell		Change product dept code for MGM policy 'U003758459/001' to C2
	**		05/13/2013	Tom Pickrell		Update proc for C2E prod dept name to Errors and Omissions
	**		05/15/2013	Gray Eastaugh		Add Genius US Business Type code to RS_DIRECT_UNDERWRITING_IN (non-transactional for Genius but is transactional for Dragon)
	**		06/03/2013	Gray Eastaugh		Transaction product depart code update for claim transactions
	**      06/12/2013  Masha Shtaveman		Update Reinsurance Designation 1 and 2 in RS_DIRECT_UNDERWRITING_IN for Genius on the transaction level
	**      08/08/2013  Masha Shtaveman		Exclude Procede Ceded transactions from Product Department Update for Genius.
	**      08/19/2013  Masha Shtaveman		Update RD codes on the policy level for historical Genius transactions
	**      01/02/2014  Tom Quinn			Update BUSINESSTYPECODE where null for Lloyds, uncoded Genius
	**      01/10/2014  Tom Quinn			Statutory Miscodes
	**      01/24/2014  Kevin Broderick		Exclude DIRECT_MSTR_PLCY_OID update where DIRECT_MSTR_PLCY_OID NOT LIKE 'L%' in addition to other criteria.
	**      03/14/2014  Tom Quinn 			Lloyds ICP Updates
	**      4/15/2014   Tom Quinn 			Revised ICP Logic for lloyds as per new rules from Guy Ritchie INC0149067
	**      4/23/2014   Tom Quinn			Added logic to ICP update to remove duplicates
	**      4/29/2014   Tom Pickrell		Move Aviation fixes & mpd index rebuild to usp_DRW_Post_Build_RS_DIRECT_UNDERWRITING_IN for performance optimization
	**      4/29/2014   Tom Pickrell		Move genius code to usp_DRW_RS_Insert for Procede outward bridge
	**      6/28/2014   Tom Quinn			Add US Business Type handling for AWOZ
	**      11/10/2014  Tom Pickrell		Update for AWAC Singapore Lloyds Delta
	**      11/25/2014  Tom Quinn			Bermuda ReOrg Updates
	**      12/11/2014  Tom Quinn			Bermuda ReOrg Updates - NOT IN ('C9','AVGA','AVAL','AVAS')
	**      12/11/2014  Tom Pickrell		Update mpd for aviation plcy_lob_cd when = -9999 after the update from transactions, update to be lob_cd when not in ('Not classified at this level','-9999')
	**										Update aslob for policy 0308-9612/1228938 from 340 to 171 per Murzena
	**      01/05/2015  Tom Quinn			ASLOB update per Iliana ccp0083/001 ASLOB FIX 0 to 10
	**      02/10/2015  Tom Quinn			Fix mismatched allocation statuses
	**      10/02/2015  Tom Quinn			US Stat Fixes
	**		04/07/2016	Max Gluzman			Set LLOYDS ICP for 2016
	**		05/02/2016	Max Gluzman			Update LLOYDS ICP LOGIC to not use LOOKUP_OPENBOX 
	**		03/14/2018  Tom Pickrell		US ICP Update
	**		01/22/2020  Pavan Modem			ICP to 0 for AWSP(ASC)
	**		04/15/2021  Robert Mc Gonigle     ICP code moved to new edw_preprod.dbo.usp_populate_DIRECT_UNDERWRITING_ICP created as part of EDW2 Genius integration.
	**		01/24/2025  Vl.Savchuk			Get rid of _IN tables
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        --ALTER INDEX ALL ON EDW_PREPROD.DBO.MAP_POLICY_DIRECT REBUILD
        --WITH (SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80)

        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

	    DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

        BEGIN TRANSACTION 

        UPDATE  rs
        SET     TRANSACTION_INSURER_OID = ( SELECT DISTINCT
                                                    mti.BE_ID
                                            FROM    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER mti
                                            WHERE   TRANSACTION_INSURER_CODE = 'AWAL'
                                                    AND END_DATE = '12/31/9999'
                                          )
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAPORF COLLATE DATABASE_DEFAULT = mpd.PLCY_NBR
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
		WHERE	rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			AND mpd.policy_source = 'GENIUS'
            
--over ride for 3 asia policies


UPDATE  RSU
SET  TXN_PROD_DEPT_CD ='C8H',
TXN_PROD_DEPT_NM='Marine Hull',
L03='CMN0102'
FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING RSU
LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RSU.DIRECT_MSTR_PLCY_OID 
WHERE RSU.accounting_period_date = @vdt_partition_date 
AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
AND mpd.plcy_NBR  IN (
	'P026429/001',
	'P031035/001',
	'P031735/001'
) AND RSU.TXN_PROD_DEPT_CD  IN ('C8L')


UPDATE  RSU set
L03='CMN0102'
FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RSU
LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RSU.DIRECT_MSTR_PLCY_OID 
WHERE RSU.accounting_period_date = @vdt_partition_date 
AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
AND mpd.plcy_NBR  IN (
	'P026429/001',
	'P031035/001',
	'P031735/001'
) AND mpd.PLCY_TYPE_CD  IN ('C8H')
AND L03<>'CMN0102'

UPDATE  RSU set
L03='CMN0102'
FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_ACCOUNT RSU
LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RSU.DIRECT_MSTR_PLCY_OID 
WHERE RSU.accounting_period_date = @vdt_partition_date 
AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
AND mpd.plcy_NBR  IN (
	'P026429/001',
	'P031035/001',
	'P031735/001'
) AND mpd.PLCY_TYPE_CD  IN ('C8H')
AND L03<>'CMN0102'

		
		-- Bermuda Aviation 2014-06-03
				UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
				SET     BRANCH = '7023960' ,
						BRANCH_CD = 'LONDON' ,
						BRANCH_NAME = 'AWAC London Branch'
				WHERE   PLCY_NBR = 'P020202/001'	
		
				UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
				SET     TRANSACTION_BRANCH = '19764118'
				FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING T1
						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT T2 ON T1.DIRECT_MASTER_POLICY = T2.BE_ID
				WHERE   T2.PLCY_NBR = 'P020202/001'	

				UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
				SET     TXN_BRCH_OID = '19764118'
				FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING T1
						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT T2 ON T1.DIRECT_MSTR_PLCY_OID = T2.BE_ID
				WHERE   T1.accounting_period_date = @vdt_partition_date 
					AND (T1.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(T1.accounting_period_date, T1.insert_datetime, @builds_count) = 1 )
					AND T2.PLCY_NBR = 'P020202/001'
					
		-- End Aviation fix

			-- Tom Quinn 10-29-2013 Fix Aviation 
			-- update
        UPDATE  mpd
        SET     plcy_lob = tlob.BE_ID ,
                plcy_lob_cd = tlob.TRANSACTION_LINE_OF_BUSIN ,
                PLCY_LOB_NAME = tlob.BE_NAME
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN edw_preprod.whsusr.RS_DIRECT_UNDERWRITING rs ON rs.direct_mstr_plcy_oid = mpd.be_id
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date >= @vdt_partition_date
				AND PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )
                AND PLCY_LOB_CD in ('-9999','NOOID')

        UPDATE  mpd
        SET     plcy_lob = tlob.BE_ID ,
                plcy_lob_cd = tlob.PLCY_LOB_CD ,
                PLCY_LOB_NAME = tlob.BE_NAME
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_LOB tlob ON tlob.PLCY_LOB_CD = mpd.LOB_CD
                                                              AND tlob.END_DATE = '12/31/9999'
        WHERE   mpd.PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )
                AND mpd.PLCY_LOB_CD in ('-9999','NOOID')
                AND mpd.LOB_CD NOT IN ( 'Not classified at this level','-9999' )

        UPDATE  rs
        SET     TXN_PROD_DEPT_CD = mpd.PLCY_PROD_DEPT_CD ,
                TXN_PROD_DEPT_NM = edw_staging.dbo.udf_TitleCase(mpd.PLCY_PROD_DEPT_NAME) ,
                TRANSACTION_LOB_OID = tl2.BE_ID
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN edw_preprod.whsusr.rs_direct_underwriting rs ON rs.direct_mstr_plcy_oid = mpd.be_id
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl ON tl.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tl.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   -- mpd.plcy_nbr in ( 'P03157V13B', 'P03181E13A')
                rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND TXN_PROD_DEPT_CD = 'A1'

        UPDATE  mpd
        SET     PLCY_PROD_DEPT_NAME = edw_staging.dbo.udf_TitleCase(PLCY_PROD_DEPT_NAME)
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN edw_preprod.whsusr.RS_DIRECT_UNDERWRITING rs ON rs.direct_mstr_plcy_oid = mpd.be_id
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )

        UPDATE  mpd
        SET     PLCY_LOB_NAME = edw_staging.dbo.udf_TitleCase(PLCY_LOB_NAME)
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN edw_preprod.whsusr.RS_DIRECT_UNDERWRITING rs ON rs.direct_mstr_plcy_oid = mpd.be_id
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )
                AND PLCY_LOB_CD <> 'AVN52'

        UPDATE  rs
        SET     TXN_PROD_DEPT_NM = edw_staging.dbo.udf_TitleCase(TXN_PROD_DEPT_NM)
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN edw_preprod.whsusr.RS_DIRECT_UNDERWRITING rs ON rs.direct_mstr_plcy_oid = mpd.be_id
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )

        UPDATE  rs
        SET     TRANSACTION_LOB_OID = CASE WHEN TRANSACTION_LOB_OID = '184241346'
                                           THEN '183103538' -- HULL
                                           WHEN TRANSACTION_LOB_OID = '184241350'
                                           THEN '183103547' -- Liability
                                           ELSE TRANSACTION_LOB_OID
                                      END
        FROM    edw_preprod.dbo.map_policy_direct mpd
                INNER JOIN edw_preprod.whsusr.RS_DIRECT_UNDERWRITING rs ON rs.direct_mstr_plcy_oid = mpd.be_id
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )

        UPDATE  EDW_PREPROD.dbo.map_policy_direct
        SET     PROD_GRP = '167141179' ,
                PROD_GRP_NAME = 'SPECIALTY' ,
                PROD_GRP_CD = 'SPY' ,
                PLCY_PROD_GRP = '167141179' ,
                PLCY_PROD_GRP_NAME = 'SPECIALTY' ,
                PLCY_PROD_GRP_CD = 'SPY'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avga', 'aval', 'avas', 'a1' )	

        UPDATE  edw_preprod.dbo.att_plcy_edw
        SET     ACTUARIAL_LOB = ISNULL(actuarialLOB, 'Uncoded')
        FROM    edw_preprod.dbo.att_plcy_edw att_plcy
                INNER JOIN edw_preprod.dbo.map_policy_direct pol ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd
                LEFT OUTER JOIN edw_staging.dbo.stg_cbe_policy_act_lob act_lob ON pol.branch_cd = act_lob.BranchCode COLLATE database_default
                                                              AND pol.insrd_cd = act_lob.InsurerCode COLLATE database_default
                                                              AND pol.PLCY_PROD_GRP_NAME = act_lob.ProductGroupName COLLATE database_default
                                                              AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName COLLATE database_default
                                                              AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName COLLATE database_default
                                                              AND pol.PLCY_COV_TYPE_NAME = act_lob.PolicyCoverageType COLLATE database_default
        WHERE   pol.be_id NOT LIKE 'd%'
                AND pol.PLCY_PROD_SECT_NAME <> 'Not classified at this level'
                AND ISNULL(att_plcy.awwflag, 'N') <> 'Y'
                AND att_plcy.ACTUARIAL_LOB = 'Uncoded'

	-- 19-May-2011 TQ
	-- ASLOB Miscodes on Direct UWG
	-- Requested by murzena leung
	-- 
        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     DIRECT_MSTR_PLCY_OID = 'DC440615CA2'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND PLCY_NBR = '0305-4155-1N/440615'
                AND LAE_USD <> 0

        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     DIRECT_MSTR_PLCY_OID = 'DC531351NY2'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
        WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND PLCY_NBR = '0306-0193-1N/531351'
                AND LAE_USD <> 0

	---added by rmotiani on 01/11/2010 per tquinn's request
	--01/14/2010 commented by rmotiani on geastaughs request...test in UAT first
        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     TRANSACTION_ASLOB_OID = att.BE_ID
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB att ON att.TRANSACTION_ASLOB_CODE COLLATE Latin1_General_CI_AI = rs.TRANSACTION_ASLOB_OID
        WHERE   rs.accounting_period_date >= @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND LEN(TRANSACTION_ASLOB_OID) < 4 





	-- Added By Gray Eastaugh Jan 6, 2012
	-- Update the Adjusted Accounting Period for special cases as determined by the table
	-- EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD

        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     ADJ_ACCT_PERIOD_MONTH__OI = MONTH_
        FROM    ( SELECT    ADJ.AuditNumber COLLATE Latin1_General_CI_AI AS AuditNumber ,
                            MT.MONTH_
                  FROM      EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD ADJ
                            INNER JOIN ( SELECT DISTINCT
                                                MONTH_ ,
                                                MONTH_CODE
                                         FROM   EDW_PREPROD.dbo.MAP_TIME
                                         WHERE  END_DATE = '9999-12-31'
                                       ) MT ON CAST(YEAR(Adj.AdjustedAccountingDate) AS CHAR(4))
                                               + 'M'
                                               + CASE WHEN MONTH(Adj.AdjustedAccountingDate) < 10
                                                      THEN ( '0'
                                                             + CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(1)) )
                                                      ELSE CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(2))
                                                 END = MT.MONTH_CODE
                ) ADJ_PERIOD
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS ON ADJ_PERIOD.AuditNumber = RS.AUDIT_NBR
		WHERE RS.accounting_period_date = @vdt_partition_date
			AND (RS.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RS.accounting_period_date, RS.insert_datetime, @builds_count) = 1 )

			-- this updates the TDS from the Staging table
        UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
        SET     ADJ_ACCT_PERIOD_MONTH = MAP_TIME.BE_ID
        FROM    ( SELECT    AuditNumber ,
                            CAST(YEAR(Adj.AdjustedAccountingDate) AS CHAR(4))
                            + 'M'
                            + CASE WHEN MONTH(Adj.AdjustedAccountingDate) < 10
                                   THEN ( '0'
                                          + CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(1)) )
                                   ELSE CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(2))
                              END AS AdjMonthCode
                  FROM      EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD Adj
                ) ADJ
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_TIME ON ADJ.AdjMonthCode = MAP_TIME.MONTH_CODE COLLATE Latin1_GENERAL_CI_AI
                                                              AND MAP_TIME.DAY_OF_MONTH = '$NOOID'
                INNER JOIN EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS_DIRECT_UNDERWRITING ON TDS_DIRECT_UNDERWRITING.AUDIT_NBR = ADJ.AuditNumber COLLATE Latin1_GENERAL_CI_AI
	-- END Adjusted Accounting Period update	


			-- miscodes starts

			 /*
			 80	 22,500.00 	 -   	 -   		
			5100-0017/826320	 22,500.00 	 -   	 -   		 DNA is not authorize to write Ocean Marine in FL - Please code to ASLOB 172 in DNA. U/W will correct to be written on AWNAC paper. 
			193	 80.00 	 -   	 -   		
			0307-3783-1D/799272	 80.00 	 -   	 -   		 DNA is not authorize to write Auto in FL - Please code to ASLOB 172 in DNA. U/W will correct to be written on AWNAC paper. 
			194	 1,686.00 	 -   	 -   		
			0307-3783-1D/799272	 1,686.00 	 -   	 -   		 DNA is not authorize to write Auto in FL - Please code to ASLOB 172 in DNA. U/W will correct to be written on AWNAC paper. 
			*/

        UPDATE  rs
        SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
                                          FROM      EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
                                          WHERE     aslob.END_DATE = '12/31/9999'
                                                    AND TRANSACTION_ASLOB_CODE = '172'
                                        )
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
                                                              AND aslob.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND aslob.TRANSACTION_ASLOB_CODE IN ( '80' )
                AND mpd.PLCY_NBR IN ( '5100-0017/826320' )
			 
        UPDATE  rs
        SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
                                          FROM      EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
                                          WHERE     aslob.END_DATE = '12/31/9999'
                                                    AND TRANSACTION_ASLOB_CODE = '172'
                                        )
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
                                                              AND aslob.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND aslob.TRANSACTION_ASLOB_CODE IN ( '193', '194' )
                AND mpd.PLCY_NBR IN ( '0307-3783-1D/799272' )
			 
			 /*
			 5002-1284/848062	 -   	 -   	 -   		
			5002-5225/949962	 194.00 	 -   	 -   		 Sent note to U/W - Policy should be coded to California. Please code there.  
			*/
        UPDATE  mpd
        SET     RISK_LOC_ST = ( SELECT  BE_ID
                                FROM    EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                                WHERE   END_DATE = '12/31/9999'
                                        AND RISK_LOC_ST_CD = 'CA'
                              ) ,
                RISK_LOC_ST_NAME = ( SELECT BE_NAME
                                     FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                                     WHERE  END_DATE = '12/31/9999'
                                            AND RISK_LOC_ST_CD = 'CA'
                                   ) ,
                RISK_LOC_ST_CD = ( SELECT   RISK_LOC_ST_CD
                                   FROM     EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                                   WHERE    END_DATE = '12/31/9999'
                                            AND RISK_LOC_ST_CD = 'CA'
                                 )
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
                                                              AND aslob.END_DATE = '12/31/9999'
        WHERE   RISK_LOC_ST_CD = 'AP'
                AND mpd.PLCY_NBR IN ( '5002-1284/848062', '5002-5225/949962' )
			 

			 /*
			 10	 2,538.80 	 -   	 -   		
			5105-0203/951064	 2,538.80 	 -   	 -   		 Code to Line 172, AWRE does not have filings approved in Maine to write admitted property. Claudia will confirm corrections. 
			20	 3,808.20 	 -   	 -   		
			5105-0203/951064	 3,808.20 	 -   	 -   		 Code to Line 172, AWRE does not have filings approved in Maine to write admitted property. Claudia will confirm corrections. 
			*/
        UPDATE  rs
        SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
                                          FROM      EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
                                          WHERE     aslob.END_DATE = '12/31/9999'
                                                    AND TRANSACTION_ASLOB_CODE = '172'
                                        )
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
                                                              AND aslob.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date >= @vdt_partition_date
				AND aslob.TRANSACTION_ASLOB_CODE IN ( '10', '20' )
                AND mpd.PLCY_NBR IN ( '5105-0203/951064' )

			 /*
			0308-9612/1228938	 -   		 Code to Line 171 per Murzena, DNA can't report ASLOB 340
			*/
        UPDATE  rs
        SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
                                          FROM      EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
                                          WHERE     aslob.END_DATE = '12/31/9999'
                                                    AND TRANSACTION_ASLOB_CODE = '171'
                                        )
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
                                                              AND aslob.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date >= @vdt_partition_date
				AND aslob.TRANSACTION_ASLOB_CODE = '340'
                AND mpd.PLCY_NBR = '0308-9612/1228938'

			-- miscodes ends

			-- Added by Gray 05/15/2013
			-- Add Genius US Business Type to RS for reporting needs ** this is not a transactional value 
			-- it was added for reporting needs when the Dragon transactiona us business type field is used
        UPDATE  RS
        SET     BUSINESSTYPECODE = AT.US_BUSINESS_TYPE_FLAG
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON RS.DIRECT_MSTR_PLCY_OID = MPD.BE_ID AND RS.accounting_period_date = @vdt_partition_date
					AND (RS.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RS.accounting_period_date, RS.insert_datetime, @builds_count) = 1 )
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON MPD.MSTR_PLCY_CD = AT.MSTR_PLCY_CD
        WHERE   AT.POLICY_SOURCE <> 'DRAGON'
                OR ( AT.POLICY_SOURCE = 'DRAGON'
                     AND RS.BUSINESSTYPECODE IS NULL
                   )
			
			-- Added by Tom Quinn 01/02/2014
			-- to fix nulls
        UPDATE  RS
        SET     BUSINESSTYPECODE = 'I'
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
        WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND BUSINESSTYPECODE IS NULL
                AND BRANCH_CD = 'LLY'

        UPDATE  RS
        SET     BUSINESSTYPECODE = map.USBusinessFlag
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_Staging.dbo._US_Brokerage_Specialty map ON map.PolicyNumber = mpd.PLCY_NBR COLLATE database_default
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND BUSINESSTYPECODE IS NULL
					
					-- AWOZ
        UPDATE  rs
        SET     BUSINESSTYPECODE = 'I'
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER mti ON mti.BE_ID = rs.TRANSACTION_INSURER_OID
                                                              AND mti.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND mti.TRANSACTION_INSURER_CODE = 'AWOZ'
                AND ISNULL(rs.BUSINESSTYPECODE, '-9999') = '-9999'  



		-- GE 2013-06-03
		-- Update for Dragon claim transactions to use the policy level prod dept code/name
		-- as Dragon claims do not have a transactional prod dept code.
        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     TXN_PROD_DEPT_CD = t1.PLCY_PROD_DEPT_CD ,
                TXN_PROD_DEPT_NM = t1.PLCY_PROD_DEPT_NAME
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.map_policy_direct t1 ON rs.DIRECT_MSTR_PLCY_OID = t1.be_id
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.TXN_PROD_DEPT_CD IS NULL 
                AND rs.TXN_PROD_DEPT_NM IS NULL
                AND rs.CLM_SECT_OID <> '10783162'
                AND rs.DIRECT_MSTR_PLCY_OID LIKE 'D%'




        -- Bermuda ReOrg Updates
        UPDATE  rs
        SET     BUSINESSTYPECODE = 'B'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW aff ON aff.PLCY_NBR = attp.PLCY_NBR
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH mtb ON mtb.BE_ID = rs.TXN_BRCH_OID
                                                              AND mtb.END_DATE = '12/31/9999'
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND	mtb.TXN_BRCH_CD IN ( 'BDA', 'BERMUDA' )
                AND RS.TXN_PROD_DEPT_CD NOT IN ( 'C9', 'AVGA', 'AVAL', 'AVAS' )
                AND RS.BUSINESSTYPECODE <> 'B'

        -- END Bermuda ReOrg Updates


-- ccp0083/001 ASLOB FIX
        UPDATE  rs
        SET     TRANSACTION_ASLOB_OID = ( SELECT    be_id
                                          FROM      EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB
                                          WHERE     END_DATE = '12/31/9999'
                                                    AND TRANSACTION_ASLOB_CODE = '10'
                                        )
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB mta ON mta.BE_ID = rs.TRANSACTION_ASLOB_OID
                                                              AND mta.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON mtap.BE_ID = rs.ACCOUNTING_PERIOD_MONTH__
        WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND mpd.PLCY_NBR = 'ccp0083/001'
                AND MONTH_CODE IN ( '2014M05', '2014M08' )
                AND mta.TRANSACTION_ASLOB_CODE = '0'

-- update allocation status where mismatched
-- TDS
UPDATE  tds
SET     ALLOCATION_STATUS = ax1.BE_ID
FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING tds
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = tds.DIRECT_MASTER_POLICY
        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = tds.ALLOCATION_STATUS
                                                          AND ax.END_DATE = '12/31/9999'
        INNER JOIN ( SELECT DISTINCT
                            CONVERT(VARCHAR(10), e5taqv) COLLATE Latin1_General_CI_AI E5TAQV ,
                            CONVERT(VARCHAR(10), e5tari) COLLATE Latin1_General_CI_AI E5TARI
                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                   ) zse5 ON zse5.E5TAQV = AUDIT_NBR
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
                                                              AND ax.END_DATE = '12/31/9999'
WHERE   1 = 1
        AND attp.POLICY_SOURCE = 'Genius'
        AND ax.ALLOC_CD <> zse5.E5TARI

-- RS
UPDATE  rs
SET     ALLOC_STATUS_OID = ax1.BE_ID
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = rs.ALLOC_STATUS_OID
                                                          AND ax.END_DATE = '12/31/9999'
        INNER JOIN ( SELECT DISTINCT
                            CONVERT(VARCHAR(10), e5taqv) COLLATE Latin1_General_CI_AI E5TAQV ,
                            CONVERT(VARCHAR(10), e5tari) COLLATE Latin1_General_CI_AI E5TARI
                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                   ) zse5 ON zse5.E5TAQV = AUDIT_NBR
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
                                                              AND ax.END_DATE = '12/31/9999'
WHERE   rs.accounting_period_date = @vdt_partition_date
		AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
        AND attp.POLICY_SOURCE = 'Genius'
        AND ax.ALLOC_CD <> zse5.E5TARI

-- update allocation status where mismatched ENDS

-- AWLL to AWAL BEGINS
UPDATE  rs
SET     TRANSACTION_INSURER_OID = ( SELECT DISTINCT
                                            mti.BE_ID
                                    FROM    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER mti
                                    WHERE   TRANSACTION_INSURER_CODE = 'AWAL'
                                            AND END_DATE = '12/31/9999'
                                  )
FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.maporf COLLATE database_default = mpd.PLCY_NBR
        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
WHERE   rs.accounting_period_date = @vdt_partition_date
		AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )


-- US Stat Fixes
UPDATE rs
SET rs.TRANSACTION_ASLOB_OID = (SELECT DISTINCT BE_ID FROM EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB  WHERE END_DATE = '12/31/9999' AND TRANSACTION_ASLOB_CODE = '171')
FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob ON aslob.BE_ID = rs.TRANSACTION_ASLOB_OID
WHERE   rs.accounting_period_date = @vdt_partition_date 
		AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
        AND PLCY_NBR  = '0308-9612/1406491'
		AND aslob.TRANSACTION_ASLOB_CODE = '340'




		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

