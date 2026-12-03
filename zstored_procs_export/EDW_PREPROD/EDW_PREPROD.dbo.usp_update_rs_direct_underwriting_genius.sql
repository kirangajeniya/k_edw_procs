-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_rs_direct_underwriting_genius

-- EXEC EDW_PREPROD.[dbo].[usp_update_rs_direct_underwriting_genius]

CREATE  PROCEDURE [dbo].[usp_update_rs_direct_underwriting_genius]

AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RS_Insert
	**		Desc:	Appends Dragon transaction data into the already existing RS_DIRECT_UNDERWRITING_IN table
	**		Tables:  
	**			dbo.RS_DIRECT_UNDERWRITING_IN
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/07/2011	Gray Eastaugh	Initial version using new proc template
	**		01/30/2013	Tom Pickrell	Performance tune
	**		05/15/2013	Gray Eastaugh	Added transactional BUSINESSTYPECODE column
	**		04/22/2014	Tom Pickrell	Move code from usp_DRW_Post_Build_RS_DIRECT_UNDERWRITING_IN to this proc for Procede outward bridge
	**		06/19/2014	Tom Pickrell	add POLICY_TRX_REASON,POLICY_TRX_COMMENTS & POLICY_TRX_PROCESSOR to rdu insert
	**		09/24/2014	Tom Pickrell	Change prod dept to C6 for policy 0309-1722-P/1320745
	**		10/08/2014	Tom Pickrell	Remove prod dept change to C6 for policy 0309-1722-P/1320745
	**		04/28/2015	Tom Pickrell	Add check to EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA to not update trx_prod_dept_cd for BDA E&O Split
	**		06/16/2015  Robert Mc Gonigle  Correct Signed Line percentage for AWE activity report.
	**                                   INC0212979, CCB 5210, AccuRev 1481.  
			03/14/2016	Gray Eastaugh	Update missing (0 entry)  ASLOBS for specific policies
			07/05/2016	Tom Q		remove bulk updates for TXN_PROD_DEPT_CD and TXN_PROD_DEPT_NM from policy
			02/09/2021	Jean Joseph	Seed the IN table with the existing Genius source data
	**		11/27/2023  Robert Mc Gonigle  Updated to seed openBox data as part of EDW2 OB integration.
	**		01/24/2025  Vl.Savchuk		Get rid of _IN tables
	**		2025-05-02	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
******************************************************************************/

    SET NOCOUNT ON
  --  SET ANSI_WARNINGS OFF 
	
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
            FROM    partition_manager
            WHERE   table_name = 'ALL'

			DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
			DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

	-- 2009 US Policy Miscode Fixes
	-- added by TQ on 06-Jan-2010
	-- WO 57224

	-- 1) C011427/001 > Fix transaction aslob to be 172 for Auth Net Loss
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = '45418230' -- 172
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR = 'C011427/001' AND AUTH_CLM_PD <> 0

	-- 19-May-2011 TQ
	-- ASLOB Miscodes on Direct UWG

	-- Requested by murzena leung
	-- 
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '172'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR = 'C008793/003' AND LAE_USD <> 0

	-- NR commenting out due to partitioning

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '172'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR = 'C011149/001' AND LAE_USD <> 0 AND TRANSACTION_ASLOB_OID = '42668115' 

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '10'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR = 'P013088/001A' AND ( AUTH_CLM_PD <> 0 OR LAE_USD <> 0 )

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '172'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR = 'C012121/001' AND ( AUTH_CLM_PD <> 0 OR LAE_USD <> 0 )
	-- RS ICP updates
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTIONICP = '0.85'
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND ins.TRANSACTION_INSURER_CODE = 'AWSP' AND (TRANSACTIONICP IS  NULL or TRANSACTIONICP = '0')

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTIONICP = '0'
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID 
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND ins.TRANSACTION_INSURER_CODE = 'AWAS'


	-- 2010-09-08 changes as per mansour tq
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_LOB_OID = '30461744',
			        TXN_PROD_DEPT_CD = 'C2',
			        TXN_PROD_DEPT_NM = 'Professional Lines'
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR = 'U003758459/001'

	-- Tom Quinn 29-Jun-2011
	-- Fix to update transaction LOB for P1CH Runoff Policies on RS
	-- WO INC0056477
			UPDATE  rs
			SET     TRANSACTION_LOB_OID = ( SELECT  BE_ID
											FROM    EDW_PREPROD.dbo.MAP_TRANSACTION_LOB
											WHERE   TRANSACTION_LINE_OF_BUSIN = 'P1CH' AND END_DATE = '12/31/9999'
										  )
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRX_BRCH txnbranch
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY
				  , EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			WHERE   rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND txnbranch.END_DATE = '12/31/9999' AND txnlob.END_DATE = '12/31/9999' AND NOT ATT_PLCY.ICP IS NULL AND ATT_PLCY.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID AND txnbranch.BE_ID = rs.TXN_BRCH_OID AND mpd.PLCY_NBR IN (
					'U000199206/001' , 'U000795229/001' , 'U001240050/001' ,
					'U001240090/001' , 'U001240008/001' , 'U001240061/001' ,
					'U001240018/001' , 'U001240036/001' , 'U001240168/001' ,
					'U007474267/001' , 'U000795208/001' , 'U000795191/001' ,
					'U000795230/001' , 'U001240068/001' , 'U001240098/001' ,
					'U000795195/001' , 'U001240106/001' , 'U001240012/001' ,
					'U001240039/001' , 'U001240044/001' , 'U001240057/001' ,
					'U001240045/001' , 'U001240004/001' , 'U001240120/001' ,
					'U001240017/001' , 'U001240035/001' , 'U001240069/001' ,
					'U001240076/001' , 'U007249550/001' ) 

	-- TQ PROD issue 2011-09-26
	-- FIX to change US Business (Brokerage/Specialty) Flag 
	-- and Dept name as follows:
	-- GENIUS	Brokerage	C1LX	AWAC New York > Runoff
	-- GENIUS	Brokerage	CHUB	AWAC New York > Runoff
	-- GENIUS	Brokerage	P1	AWAC Boston > Specialty
	-- GENIUS	Runoff	P1	AWAC Boston AND Section name = ‘PROPU Chubb’ then CHUB as dept
	-- scenario 5 - change P008501/002 > change from specialty to brokerage


	-- 1 -- GENIUS	Brokerage	C1LX	AWAC New York > Runoff
            UPDATE  attp
            SET     US_BUSINESS_TYPE = 'Runoff' ,
                    US_BUSINESS_TYPE_FLAG = 'X'
            FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ,
                    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob ,
                    EDW_PREPROD.dbo.ATT_TXN_BRCH br ,
                    EDW_PREPROD.dbo.MAP_USBUSINESS_FIXES_S1 fix
            WHERE   NOT attp.ICP IS NULL
                    AND ins.END_DATE = '12/31/9999'
                    AND txnlob.START_DATE <= GETDATE()
                    AND txnlob.END_DATE > GETDATE()
                    AND br.BE_ID = rs.TXN_BRCH_OID
                    AND br.END_DATE = '12/31/9999'
                    AND attp.POLICY_SOURCE = 'GENIUS'
                    AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU', 'NUIC',
                                                          'AWRE' )
                    AND attp.PLCY_NBR = fix.PLCY_NBR
                    AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                    AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                    AND ins.BE_ID = rs.TRANSACTION_INSURER_OID
                    AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 
	 -- 2 -- GENIUS	Brokerage	CHUB	AWAC New York > Runoff
            UPDATE  attp
            SET     US_BUSINESS_TYPE = 'Runoff' ,
                    US_BUSINESS_TYPE_FLAG = 'X'
            FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ,
                    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob ,
                    EDW_PREPROD.dbo.ATT_TXN_BRCH br ,
                    EDW_PREPROD.dbo.MAP_USBUSINESS_FIXES_S2 fix
            WHERE   NOT attp.ICP IS NULL
                    AND ins.END_DATE = '12/31/9999'
                    AND txnlob.START_DATE <= GETDATE()
                    AND txnlob.END_DATE > GETDATE()
                    AND br.BE_ID = rs.TXN_BRCH_OID
                    AND br.END_DATE = '12/31/9999'
                    AND attp.POLICY_SOURCE = 'GENIUS'
                    AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU', 'NUIC',
                                                          'AWRE' )
                    AND attp.PLCY_NBR = fix.PLCY_NBR
                    AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                    AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                    AND ins.BE_ID = rs.TRANSACTION_INSURER_OID
                    AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 
	-- 3 -- GENIUS	Brokerage	P1	AWAC Boston > Specialty
            UPDATE  attp
            SET     US_BUSINESS_TYPE = 'Specialty' ,
                    US_BUSINESS_TYPE_FLAG = 'S'
            FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ,
                    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob ,
                    EDW_PREPROD.dbo.ATT_TXN_BRCH br ,
                    EDW_PREPROD.dbo.MAP_USBUSINESS_FIXES_S3 fix
            WHERE   NOT attp.ICP IS NULL
                    AND ins.END_DATE = '12/31/9999'
                    AND txnlob.START_DATE <= GETDATE()
                    AND txnlob.END_DATE > GETDATE()
                    AND br.BE_ID = rs.TXN_BRCH_OID
                    AND br.END_DATE = '12/31/9999'
                    AND attp.POLICY_SOURCE = 'GENIUS'
                    AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU', 'NUIC',
                                                          'AWRE' )
                    AND attp.PLCY_NBR = fix.PLCY_NBR
                    AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                    AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                    AND ins.BE_ID = rs.TRANSACTION_INSURER_OID
                    AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- 4 -- GENIUS	Runoff	P1	AWAC Boston AND Section name = ‘PROPU Chubb’ then CHUB as dept

	-- update result set
            UPDATE  rs
            SET     TXN_PROD_DEPT_CD = 'CHUB' ,
                    TXN_PROD_DEPT_NM = 'Chubb Business'
            FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ,
                    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob ,
                    EDW_PREPROD.dbo.ATT_TXN_BRCH br ,
                    EDW_PREPROD.dbo.MAP_USBUSINESS_FIXES_S4 fix
            WHERE   rs.accounting_period_date = @vdt_partition_date 
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
					AND rs.source_key = 2
					AND NOT attp.ICP IS NULL
                    AND ins.END_DATE = '12/31/9999'
                    AND txnlob.START_DATE <= GETDATE()
                    AND txnlob.END_DATE > GETDATE()
                    AND br.BE_ID = rs.TXN_BRCH_OID
                    AND br.END_DATE = '12/31/9999'
                    AND attp.POLICY_SOURCE = 'GENIUS'
                    AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU', 'NUIC',
                                                          'AWRE' )
                    AND attp.PLCY_NBR = fix.PLCY_NBR
                    AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                    AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                    AND ins.BE_ID = rs.TRANSACTION_INSURER_OID
                    AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- update mapping table
            UPDATE  mpd
            SET     PROD_DEPT = '30229254' ,
                    PROD_DEPT_CD = 'CHUB' ,
                    PROD_DEPT_NAME = 'Chubb Business' ,
                    PLCY_PROD_DEPT = '30228884' ,
                    PLCY_PROD_DEPT_CD = 'CHUB' ,
                    PLCY_PROD_DEPT_NAME = 'Chubb Business'
            FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins ,
                    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ,
                    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ,
                    EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob ,
                    EDW_PREPROD.dbo.ATT_TXN_BRCH br ,
                    EDW_PREPROD.dbo.MAP_USBUSINESS_FIXES_S4 fix
            WHERE   NOT attp.ICP IS NULL
                    AND ins.END_DATE = '12/31/9999'
                    AND txnlob.START_DATE <= GETDATE()
                    AND txnlob.END_DATE > GETDATE()
                    AND br.BE_ID = rs.TXN_BRCH_OID
                    AND br.END_DATE = '12/31/9999'
                    AND attp.POLICY_SOURCE = 'GENIUS'
                    AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU', 'NUIC',
                                                          'AWRE' )
                    AND attp.PLCY_NBR = fix.PLCY_NBR
                    AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                    AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                    AND ins.BE_ID = rs.TRANSACTION_INSURER_OID
                    AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- scenario 5
			UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
			SET     US_BUSINESS_TYPE = 'Brokerage'
				  , US_BUSINESS_TYPE_FLAG = 'B'
			WHERE   PLCY_NBR in ('P008501/002','U000292846/001','U000292864/001A','U000292864/001N','U001751093/001',
			                     'U004162409/001','U004261008/001','U005469263/001','U006790976/001')

	-- ends


	-- C000476 updates from Dublin to BERMUDA
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TXN_BRCH_OID = ( SELECT BE_ID
									 FROM   EDW_PREPROD.dbo.MAP_TRX_BRCH
									 WHERE  END_DATE = '9999-12-31' AND TXN_BRCH_CD = 'BERMUDA'
								   )
				  , TRANSACTIONICP = 1
			WHERE   accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
				AND source_key = 2
				AND DIRECT_MSTR_PLCY_OID IN (
					SELECT  BE_ID
					FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT
					WHERE   PLCY_NBR = 'C000476' )

		
			
		/* Masha Shtaveman July-31-2012
		Update 2 new columns ( Reinsurance Designation 1 and 2 ) in RS_DIRECT_UNDERWRITING_IN for Genius
		*/
		/*Masha Shtaveman June-12-2013
		  Update Reinsurance Designation on the transaction level */
			TRUNCATE TABLE EDW_Staging.dbo.MAP_TXN_RDCODE

			INSERT INTO EDW_Staging.dbo.MAP_TXN_RDCODE               
			SELECT * FROM 
				(SELECT    DISTINCT 
					MAPORF collate Latin1_General_CI_AI as PolicyNumber,
					convert(varchar(10),SS.E2E0CD)  as StatsHeaderSeq, 
					convert(varchar(10),SS.E2E2CD)  as StatsSectionSeq,
					convert(varchar(10),SA.E3E3CD)  as StatsAmountSeq,
					e0fcrp as ReportingPeriod,
					e0djd1 as EntryDate,
					e0djq1 as Entrytime,
					SS.E2SDSQ LayerSeq,
					SA.E3AMCD RevenueCode, 
					SA.E3E3A2 Amount, 
					Coalesce(EDV.MZEDR1, ED.MYEDR1) RD1Code,
					Coalesce(EDV.MZEDR2, ED.MYEDR2) RD2Code,
					Coalesce(EDV.MZEDSG, ED.MYEDSG) EDSurrogate, 
					SS.E2MANU MasterNumber,
					SS.E2MASE MasterSequence,                
					Coalesce(EDV.MZVENM, SS.E2CVEN) EndorsementNumber,
					convert(varchar(25),NULL) ClaimMasterCode,
					convert(varchar(25),NULL) ClaimSectionCode
				FROM          SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection SS
				left join     SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader on E0E0CD = E2E0CD
				left join     SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount SA   ON SS.E2E0Cd = SA.E3E0CD and
												SS.E2E2CD = SA.E3E2CD
				left join     SRC_GENIUS_DB.dbo.ZUM1DF00 SED   ON SED.M1E0CD = SS.E2E0CD and
												SED.M1E2CD = SS.E2E2CD
				inner join    SRC_GENIUS_DB.dbo.ZUMYdf00 ED    ON SED.M1EDSG = ED.MYEDSG -- This gets the E/D set needed to access E/D version
				LEFT join     SRC_GENIUS_DB.dbo.ZUMZdf00 EDV                 ON ED.MYEDSG = EDV.MZEDSG and
												ED.MYEDSA = EDV.MZEDSA and
												EDV.MZVENM = SS.E2CVEN  -- Match E/D version endorsement number to Stats section
				left join     src_genius_db.dbo.ZSE5DF00_StatisticsPosting on E3E0CD = E5E0CD and E5E6CD = E3E6CD
				left join     SRC_GENIUS_DB.dbo.ZUMADF00_Master on E2MANU = MAMANU and E2MASE = MAMASE  
				WHERE SS.E2CTCO = 'PREM'                             
				) prmtrx
				-- CLM Transactions
				UNION ALL
				SELECT    
					MAPORF collate Latin1_General_CI_AI as PolicyNumber,
					convert(varchar(10),SS.E2E0CD)  as StatsHeaderSeq, 
					convert(varchar(10),SS.E2E2CD)  as StatsSectionSeq,
					convert(varchar(10),SA.E3E3CD)  as StatsAmountSeq,
					e0fcrp as ReportingPeriod,
					e0djd1 as EntryDate,
					e0djq1 as Entrytime,
					SS.E2SDSQ LayerSeq,
					SA.E3AMCD RevenueCode, 
					SA.E3E3A2 Amount, 
				ED.MYEDR1 RD1Code,
                ED.MYEDR2 RD2Code,
                ED.MYEDSG EDSurrogate, 
 
					SS.E2MANU MasterNumber,
					SS.E2MASE MasterSequence,                
				SS.E2CVEN EndorsementNumber,
					SS.E2FANO ClaimMasterCode,
					SS.E2FBCD ClaimSectionCode
				from      src_genius_db.dbo.ZSE2DF00_StatisticsSection SS
				left join	SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader on E0E0CD = E2E0CD
				inner join  src_genius_db.dbo.ZSE3DF00_StatisticsAmount SA       ON SS.E2E0Cd = SA.E3E0CD and
												SS.E2E2CD = SA.E3E2CD
				                                
				inner join  src_genius_db.dbo.ZUCODF00_Coverage C        ON SS.E2manu = C.COmanu and -- This join gets the coverage sequence needed to access Cov to E/D link
												SS.E2mase = C.COmase and
												SS.E2RKRS = C.CORKRS and
												SS.E2SDSQ = C.COSDSQ and
												C.COCTCO = 'PREM'
				inner join  src_genius_db.dbo.ZUM0df00 CED  ON C.COMANU = CED.M0MANU and -- This join gets the E/D surrogate needed to access the E/D version
												C.COMASE = CED.M0MASE and
												C.CORKRS = CED.M0RKRS and
												C.COSDSQ = CED.M0SDSQ and
												C.COCVSQ = CED.M0CVSQ
				inner join  src_genius_db.dbo.ZUMYdf00 ED    ON CED.M0EDSG = ED.MYEDSG -- This gets the E/D set needed to access E/D version
				inner join  src_genius_db.dbo.ZUMZdf00 EDV                 ON ED.MYEDSG = EDV.MZEDSG and
										ED.MYEDSA = EDV.MZEDSA
				left join   src_genius_db.dbo.ZSE5DF00_StatisticsPosting on E3E0CD = E5E0CD and E5E6CD = E3E6CD
				left join   SRC_GENIUS_DB.dbo.ZUMADF00_Master on E2MANU = MAMANU and E2MASE = MAMASE                                

					WHERE EDV.MZVENM = SS.E2MAEO  -- Match E/D version endorsement number to Stats section
					and  E3AMCD in ( 'CLM' , 'LAE' )
			
				--UPDATE RS DIRECT UNDERWRITING
				UPDATE rs
				SET 
				REINSDESIGNATIONCODE1 = rd.RD1Code,
				REINSDESIGNATIONCODE2 = rd.RD2Code
				from EDW_Staging.dbo.MAP_TXN_RDCODE rd 
				inner join edw_preprod.whsusr.RS_DIRECT_UNDERWRITING rs 
				on rs.STATSHEADERSEQ = rd.StatsHeaderSeq collate database_default 
				and rs.StatsSecSeq = rd.StatsSectionSeq collate database_default 
				and rs.StatsAmtSeq = rd.StatsAmountSeq collate database_default
				AND RS.AUDIT_NBR NOT LIKE 'TRI%' -- exclude procede premiums and loss payments
				WHERE rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
					AND rs.source_key = 2
				
				
				/*08/19/2013 MAS - Populate RD on the policy level for historical transactions		*/

				SELECT 
                            comanu
                          , comase
                          , LTRIM(RTRIM(maporf)) AS PolicyNumber
                          , mamapc
                          , coctco
                          , CORKRS
                          , COSDSQ
                          , cocvsq
                          , comanu + comase + CORKRS + COSDSQ AS mstr_plcy_cd_src
                          , MYEDR1 AS ReinsDesignation1
                          , MYEDR2 AS ReinsDesignation2
				  
                  INTO    #tmp_genius_rd_codes
                  FROM    SRC_GENIUS_DB.dbo.zumadf00_master
                              INNER JOIN SRC_GENIUS_DB.dbo.zucodf00_coverage ON mamanu = comanu AND mamase = comase
                              INNER JOIN SRC_GENIUS_DB.dbo.zum0df00 zum0 ON zum0.M0MANU = coMANU AND m0mase = coMASE AND CORKRS = M0RKRS AND COSDSQ = M0SDSQ AND COCVSQ = M0CVSQ
                              left outer JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement ON MAMANU = enMANU AND MAMASE = ENMASE AND ENSDSQ = zum0.m0sdsq AND coctco = 'PREM'
                              left outer JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON m0edsg = MYedsg
                  WHERE  coctco = 'PREM'  
                  and MYEDR1 is not NULL --- added by streebo on 5/1/2015

				SELECT DISTINCT
                            comanu
                          , comase
                          , PolicyNumber
                          , mamapc
                          , coctco
                          , CORKRS
                          , COSDSQ
                          , cocvsq
                          , mstr_plcy_cd_src
                          , ReinsDesignation1
                          , ReinsDesignation2
				  
                  INTO    #tmp_genius_rd_codes2
                  FROM    #tmp_genius_rd_codes

				TRUNCATE TABLE EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation
		    
				INSERT INTO EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation
				SELECT 
                            comanu
                          , comase
                          , PolicyNumber
                          , mamapc
                          , coctco
                          , CORKRS
                          , COSDSQ
                          , cocvsq
                          , mstr_plcy_cd_src
                          , ReinsDesignation1
                          , ReinsDesignation2
                          , mpedw.plcy_sect_det_cd as MSTR_PLCY_CD
                          , mpedw.be_name AS layer_nm
				  
                  FROM    #tmp_genius_rd_codes2
                              left outer JOIN EDW_PREPROD.cognos.att_plcy_sect_det mpedw ON mpedw.source_key = 2 and mpedw.end_date = '12/31/9999' and mpedw.plcy_sect_det_cd = mstr_plcy_cd_src
            
				--UPDATE RD ocdes on the policy level where transactional level value was not available
				UPDATE  RS
				SET     REINSDESIGNATIONCODE1 = MPR.REINSDESIGNATION1
					  , REINSDESIGNATIONCODE2 = MPR.REINSDESIGNATION2
				FROM    EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation MPR
						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.MSTR_PLCY_CD_2 = MPR.MSTR_PLCY_CD
						INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						INNER JOIN EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RS ON RS.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						INNER JOIN insight.dbo.sources src ON src.source_key = RS.source_key
				WHERE   rs.accounting_period_date = @vdt_partition_date AND src.source_name = 'genius' 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2 AND
				RS.REINSDESIGNATIONCODE1 IS NULL AND
				RS.AUDIT_NBR NOT LIKE 'TRI%'-- exclude procede	
			
			/*End Reinsurance Designation Update*/
					

			-- miscodes starts

       		/*
			C010317/002	 -   	 -   	 (14,502.45)		 Should be ASLOB 171 
			C011031/001	 -   	 -   	 (598.00)		 Should be ASLOB 171 
			C011427/001	 -   	 -   	 (34,366.62)		 Should be ASLOB 172 
			C011788/001	 -   	 -   	 (1,494.50)		 Should be ASLOB 171 
			C011922/001	 -   	 -   	 (10,979.03)		 Should be ASLOB 171 
			C012192/001	 -   	 (7,786,759.00)	 (240,930.55)		 Should be ASLOB 171 
			C012245/001	 -   	 -   	 (3,792.00)		 Should be ASLOB 171 
			U001280877/001	 65,683.75 	 -   	 -   		 As per Diane Malano split 50/50 between ASLOB 10 and 20 

			*/
			update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '171')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND aslob.TRANSACTION_ASLOB_CODE in ('0') 
				and mpd.PLCY_NBR in ('C010317/002' , 'C011031/001' , 'C011788/001' , 'C011922/001' , 'C012192/001' , 'C012245/001')
			 
			 update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '172')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND aslob.TRANSACTION_ASLOB_CODE in ('0') 
				and mpd.PLCY_NBR in ('C011427/001')
			 
			 update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '10')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND aslob.TRANSACTION_ASLOB_CODE in ('0') 
				and mpd.PLCY_NBR in ('U001280877/001')

			 -- addition 0n 2013-01-09
			  update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '172')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND aslob.TRANSACTION_ASLOB_CODE in ('0') 
				and mpd.PLCY_NBR in ('C011149/001' , 'C012121/001' , 'C008793/003' , 'P008190/001A')

		-- Statutory Miscodes Tom Quinn
			update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB mta where mta.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_NAME = '171')
			from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.be_id
			inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB mta
			on mta.BE_ID = rs.TRANSACTION_ASLOB_OID and mta.END_DATE = '12/31/9999' 
			where rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND mpd.PLCY_NBR in (
				'C011259/001',
				'C011454/001',
				'C011503/001',
				'C011565/001',
				'C011566/001',
				'C012383/001'
				)
				and TRANSACTION_ASLOB_NAME <> '171'

			-- miscodes ends

			
/*Start of code to update signed line percentage */
--INC0212979, CCB 5210, AccuRev 1481.  

        SELECT DISTINCT
            mpd.PLCY_NBR AS Policy_Number ,
            sd.PLCY_SECT_DET_CD AS Policy_Section_Detail_Code ,
            cov.COV_EXT_NBR_1 AS SignedLinePercent--
        INTO #temppols
        FROM EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW mpd
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON mpd.PLCY_SECT_DET = sd.BE_ID AND sd.END_DATE = '12/31/9999'
            INNER JOIN EDW_PREPROD.dbo.ATT_COV_EDW cov ON mpd.COV = cov.BE_ID
         AND cov.END_DATE = '12/31/9999'
                                                          AND cov.COV_TYPE = 'Occurrence'
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD

        WHERE 1 = 1
        AND attp.POLICY_SOURCE = 'Genius'
            AND PROD_CD IN ( 'AVIAN', 'AVIASB', 'PROP', 'PROPU', 'PROPSB', 'PROPQU' )
            AND cov.COV_EXT_NBR_1 <> '-9999'

        UPDATE  rs
        SET     SIGN_LN_PCT = sl.SignedLinePercent ,
                ACTL_SGN_ORDER_PCT = sl.SignedLinePercent
        FROM    EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
                INNER JOIN EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW mpd ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON mpd.PLCY_SECT_DET = sd.BE_ID AND sd.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_COV_EDW cov ON mpd.COV = cov.BE_ID AND cov.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON mpd.MSTR_PLCY_CD = attp.MSTR_PLCY_CD
                INNER JOIN #temppols sl ON sd.PLCY_SECT_DET_CD = sl.Policy_Section_Detail_Code
		WHERE	rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2

/* End of code to update signed line percentage */
  

-- ASLOB UPDATE FOR 0 ASLOBS on US policies
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '10'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR  IN ('CCP0008/001','CCP0015/002','CCP0046/001','CCP0048/001','U001181181/001','P003243/005')
				AND ISNULL(ASLOB.TRANSACTION_ASLOB_CODE,0)='0'

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '171'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR  IN ('U001754175/001','U007169424/001','ST00101/001','C010856/001')
				AND ISNULL(ASLOB.TRANSACTION_ASLOB_CODE,0)='0'


			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '280'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.source_key = 2
				AND PLCY_NBR  IN ('TC23545/001','TM23040/001','TM23145/001','TM23519/001')
				AND ISNULL(ASLOB.TRANSACTION_ASLOB_CODE,0)='0'

-- END ASLOB UPDATE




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

