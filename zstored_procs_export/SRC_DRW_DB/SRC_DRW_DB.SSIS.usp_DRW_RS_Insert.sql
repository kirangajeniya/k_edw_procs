-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RS_Insert


CREATE PROCEDURE [SSIS].[usp_DRW_RS_Insert]

AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RS_Insert
	**		Desc:	Appends Dragon transaction data into the already existing RS_DIRECT_UNDERWRITING table
	**		Tables:  
	**			dbo.RS_DIRECT_UNDERWRITING
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/07/2011	Gray Eastaugh	Initial version using new proc template
	**		01/30/2013	Tom Pickrell	Performance tune
	**		05/15/2013	Gray Eastaugh	Added transactional BUSINESSTYPECODE column
	**		04/22/2014	Tom Pickrell	Move code from usp_DRW_Post_Build_RS_DIRECT_UNDERWRITING to this proc for Procede outward bridge
	**		06/19/2014	Tom Pickrell	add POLICY_TRX_REASON,POLICY_TRX_COMMENTS & POLICY_TRX_PROCESSOR to rdu insert
	**		09/24/2014	Tom Pickrell	Change prod dept to C6 for policy 0309-1722-P/1320745
	**		10/08/2014	Tom Pickrell	Remove prod dept change to C6 for policy 0309-1722-P/1320745
	**		04/28/2015	Tom Pickrell	Add check to EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA to not update trx_prod_dept_cd for BDA E&O Split
	**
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

			DELETE FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING
			WHERE DIRECT_MSTR_PLCY_OID LIKE 'D%' AND AUDIT_NBR NOT LIKE 'TRI%'

			IF EXISTS(SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING') AND name = N'idx_audit_nbr')
				BEGIN
					ALTER INDEX idx_audit_nbr ON EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING REBUILD
					WITH (SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80)
				END

			IF EXISTS(SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING') AND name = N'idx_sf_crm_policies_PREMIUMUSD')
				BEGIN
					ALTER INDEX idx_sf_crm_policies_PREMIUMUSD ON EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING REBUILD
					WITH (SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80)
				END

	-- Fix Policy C010296/006 US Business Type

			update 
			EDW_PREPROD.dbo.ATT_PLCY_EDW 
			set US_BUSINESS_TYPE = 'International',
			    US_BUSINESS_TYPE_FLAG = 'I'   
			where PLCY_NBR = 'C010296/006' 

			Update EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING 
			Set BUSINESSTYPECODE='I' 
			where DIRECT_MSTR_PLCY_OID = '182244709'

	-- 2009 US Policy Miscode Fixes
	-- added by TQ on 06-Jan-2010
	-- WO 57224

	-- 1) C011427/001 > Fix transaction aslob to be 172 for Auth Net Loss
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = '45418230' -- 172
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   PLCY_NBR = 'C011427/001' AND AUTH_CLM_PD <> 0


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
			WHERE   PLCY_NBR = 'C008793/003' AND LAE_USD <> 0

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '10'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   PLCY_NBR = 'P013226/001' AND LAE_USD <> 0 AND AUDIT_NBR = '2153942'

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '20'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   PLCY_NBR = 'P013226/001' AND LAE_USD <> 0 AND AUDIT_NBR = '2117216'

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '172'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   PLCY_NBR = 'C011149/001' AND LAE_USD <> 0 AND TRANSACTION_ASLOB_OID = '42668115' 

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '10'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   PLCY_NBR = 'P013088/001A' AND ( AUTH_CLM_PD <> 0 OR LAE_USD <> 0 )

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTION_ASLOB_OID = ( SELECT    BE_ID
											  FROM      EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB
											  WHERE     end_date = '12/31/9999' AND transaction_aslob_code = '172'
											)
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
					INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mp.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON rs.TRANSACTION_ASLOB_OID = aslob.BE_ID
			WHERE   PLCY_NBR = 'C012121/001' AND ( AUTH_CLM_PD <> 0 OR LAE_USD <> 0 )

	-- Claim C006806/001-001 
	-- needs to change Revenue Code from LAE 613531 to CLM 613361
	-- and set amounts accordingly WO57133
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     REV_CD_OID = '613361', -- clm
					AUTH_CLM_PD = LAE,
				    AUTH_CLM_PD_USD = LAE_USD
			WHERE   AUDIT_NBR IN ( '1707335' , '1707337' ) AND LAE <> 0

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     LAE = 0.00
				  , LAE_USD = 0.00
			WHERE   AUDIT_NBR IN ( '1707335' , '1707337' ) AND LAE <> 0


	-- RS ICP updates
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTIONICP = '0.85'
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID
			WHERE   ins.TRANSACTION_INSURER_CODE = 'AWSP' AND (TRANSACTIONICP IS  NULL or TRANSACTIONICP = '0')

			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TRANSACTIONICP = '0'
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID 
			WHERE   ins.TRANSACTION_INSURER_CODE = 'AWAS'


	-- txn prod dept for Genius policies
			UPDATE  EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING
			SET     TXN_PROD_DEPT_CD = LEFT(pol.PLCY_PROD_DEPT_CD , 10),
					TXN_PROD_DEPT_NM = pol.PLCY_PROD_DEPT_NAME
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
			WHERE   pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID 
			AND DIRECT_MSTR_PLCY_OID NOT LIKE 'D%'
			AND DIRECT_MSTR_PLCY_OID NOT LIKE 'L%'
			AND RS.AUDIT_NBR NOT LIKE 'TRI%'


	-- 2010-09-08 changes as per mansour tq
			UPDATE  EDW_PREPROD.WHSUSR.RS_Direct_Underwriting
			SET     TRANSACTION_LOB_OID = '30461744',
			        TXN_PROD_DEPT_CD = 'C2',
			        TXN_PROD_DEPT_NM = 'Professional Lines'
			FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
					INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
			WHERE   PLCY_NBR = 'U003758459/001'


	-- tq 4th mar 2011
	-- issue with c2/c2e issue on policy C014245/001
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TXN_PROD_DEPT_NM = 'Professional Lines'
				  , TXN_PROD_DEPT_CD = 'C2'
			WHERE   AUDIT_NBR IN ( '2137782' , '2137783' , '2137784' , '2137785' ,
								   '2137786' , '2139154' , '2139158' , '2139162' ,
								   '2139166' , '2139170' )


	-- tq 8-Jun-2011
	-- problem with txn prod dept on europe policy
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TXN_PROD_DEPT_CD = 'C2E'
				  , TXN_PROD_DEPT_NM = 'Errors and Omissions'
			WHERE   AUDIT_NBR IN ( '2231793' , '2231794' , '2231795' , '2231796' ,
								   '2231797' , '2234309' , '2234312' , '2234316' ,
								   '2234320' , '2234324' )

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
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
			WHERE   1 = 1 AND txnbranch.END_DATE = '12/31/9999' AND txnlob.END_DATE = '12/31/9999' AND NOT ATT_PLCY.ICP IS NULL AND ATT_PLCY.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID AND txnbranch.BE_ID = rs.TXN_BRCH_OID AND mpd.PLCY_NBR IN (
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

			TRUNCATE TABLE edw_preprod.dbo.MAP_USBUSINESS_FIXES_S1
			TRUNCATE TABLE edw_preprod.dbo.MAP_USBUSINESS_FIXES_S2
			TRUNCATE TABLE edw_preprod.dbo.MAP_USBUSINESS_FIXES_S3
			TRUNCATE TABLE edw_preprod.dbo.MAP_USBUSINESS_FIXES_S4

	-- Scenario 1
			INSERT INTO edw_preprod.dbo.MAP_USBUSINESS_FIXES_S1
			SELECT DISTINCT	mpd.PLCY_NBR
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.US_BUSINESS_TYPE = 'Brokerage' AND rs.TXN_PROD_DEPT_CD = 'c1lx' AND br.BE_NAME = 'awac new york' AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
					AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 
	-- Scenario 2
			INSERT INTO edw_preprod.dbo.MAP_USBUSINESS_FIXES_S2
			SELECT DISTINCT	mpd.PLCY_NBR
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.US_BUSINESS_TYPE = 'Brokerage' AND rs.TXN_PROD_DEPT_CD = 'chub' AND br.BE_NAME = 'awac new york' AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
					AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- Scenario 3
			INSERT INTO edw_preprod.dbo.MAP_USBUSINESS_FIXES_S3
			SELECT DISTINCT mpd.PLCY_NBR
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.US_BUSINESS_TYPE = 'Brokerage' AND rs.TXN_PROD_DEPT_CD = 'p1' AND br.BE_NAME = 'awac boston' AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
					AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 
	 -- Scenario 4
			INSERT INTO edw_preprod.dbo.MAP_USBUSINESS_FIXES_S4
			SELECT DISTINCT mpd.PLCY_NBR
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.US_BUSINESS_TYPE = 'Runoff' AND rs.TXN_PROD_DEPT_CD = 'p1' AND br.BE_NAME = 'awac boston' AND txnlob.TRANSACTION_LINE_OF_BUSIN = 'P1CH' 
					AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 

	-- 1 -- GENIUS	Brokerage	C1LX	AWAC New York > Runoff
			UPDATE  attp
			SET     US_BUSINESS_TYPE = 'Runoff'
				  , US_BUSINESS_TYPE_FLAG = 'X'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
				  , edw_preprod.dbo.MAP_USBUSINESS_FIXES_S1 fix
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.PLCY_NBR = fix.PLCY_NBR 
					AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 
	 -- 2 -- GENIUS	Brokerage	CHUB	AWAC New York > Runoff
			UPDATE  attp
			SET     US_BUSINESS_TYPE = 'Runoff'
				  , US_BUSINESS_TYPE_FLAG = 'X'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
				  , edw_preprod.dbo.MAP_USBUSINESS_FIXES_S2 fix
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS' 
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.PLCY_NBR = fix.PLCY_NBR
					AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	 
	-- 3 -- GENIUS	Brokerage	P1	AWAC Boston > Specialty
			UPDATE  attp
			SET     US_BUSINESS_TYPE = 'Specialty'
				  , US_BUSINESS_TYPE_FLAG = 'S'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
				  , edw_preprod.dbo.MAP_USBUSINESS_FIXES_S3 fix
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.PLCY_NBR = fix.PLCY_NBR
					AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- 4 -- GENIUS	Runoff	P1	AWAC Boston AND Section name = ‘PROPU Chubb’ then CHUB as dept

	-- update result set
			UPDATE  rs
			SET     TXN_PROD_DEPT_CD = 'CHUB'
				  , TXN_PROD_DEPT_NM = 'Chubb Business'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
				  , edw_preprod.dbo.MAP_USBUSINESS_FIXES_S4 fix
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.PLCY_NBR = fix.PLCY_NBR 
					AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- update mapping table
			UPDATE  mpd
			SET     prod_dept = '30229254'
				  , PROD_DEPT_CD = 'CHUB'
				  , PROD_DEPT_NAME = 'Chubb Business'
				  , PLCY_PROD_DEPT = '30228884'
				  , PLCY_PROD_DEPT_CD = 'CHUB'
				  , PLCY_PROD_DEPT_NAME = 'Chubb Business'
			FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER ins
				  , EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
				  , EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
				  , EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
				  , EDW_PREPROD.dbo.ATT_TXN_BRCH br
				  , edw_preprod.dbo.MAP_USBUSINESS_FIXES_S4 fix
			WHERE   NOT attp.ICP IS NULL AND ins.END_DATE = '12/31/9999' AND txnlob.START_DATE <= GETDATE() AND txnlob.END_DATE > GETDATE() AND br.BE_ID = rs.TXN_BRCH_OID AND br.END_DATE = '12/31/9999' AND attp.POLICY_SOURCE = 'GENIUS'
					AND ins.TRANSACTION_INSURER_CODE IN ( 'AWAU' , 'NUIC' , 'AWRE' ) AND attp.PLCY_NBR = fix.PLCY_NBR 
					AND attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID AND ins.BE_ID = rs.TRANSACTION_INSURER_OID AND txnlob.BE_ID = rs.TRANSACTION_LOB_OID

	-- scenario 5
			UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
			SET     US_BUSINESS_TYPE = 'Brokerage'
				  , US_BUSINESS_TYPE_FLAG = 'B'
			WHERE   PLCY_NBR = 'P008501/002'

	-- ends


	-- C000476 updates from Dublin to BERMUDA
			UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			SET     TXN_BRCH_OID = ( SELECT BE_ID
									 FROM   EDW_PREPROD.dbo.MAP_TRX_BRCH
									 WHERE  END_DATE = '9999-12-31' AND TXN_BRCH_CD = 'BERMUDA'
								   )
				  , TRANSACTIONICP = 1
			WHERE   DIRECT_MSTR_PLCY_OID IN (
					SELECT  BE_ID
					FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT
					WHERE   PLCY_NBR = 'C000476' )

	/************* FIX GENIUS POLICIES 2012-03-28 *************** */
	  /************* 1 Build Base Candidate Table *************** */
	  /** Get policies which have had a change in product dept **/
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TXN_PROD_DEPT_CANDIDATES

			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TXN_PROD_DEPT_CANDIDATES
			SELECT  maporf AS PolicyNumber, COUNT(DISTINCT E2C1CD) AS counter
			FROM    SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
					INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ON E0E0CD = E2E0CD
					INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ON E5E0CD = E2E0CD AND E5MANU = E2MANU AND E5MASE = E2MASE
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = E5MANU AND E5MASE = MAMASE
					INNER JOIN EDW_Staging.dbo.STG_CBE_Department ON E2C1CD = DEPT_CD
			where maporf collate database_default not in (SELECT DISTINCT plcy_nbr
                        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA
                        WHERE   SplitType = 'BDA E&O Split' )
			GROUP BY MAPORF
			HAVING  COUNT(DISTINCT E2C1CD) > 1
	  
	  /************* 2 Build Audit Number Table *************** */
	  /** Get transactions for policies with change in product dept **/
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TXN_PROD_DEPT_GENIUS
	  
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TXN_PROD_DEPT_GENIUS
			SELECT  meporf AS PolicyNumber
				  , CONVERT(VARCHAR(30) , E0E0CD) AS StatsHeaderSeq
				  , CONVERT(VARCHAR(30) , E2E2CD) AS StatsSecSeq
				  , CONVERT(VARCHAR(30) , E3E3CD) AS StatsAmtSeq
				  , CONVERT(VARCHAR(30) , E5E6CD) AS StatsPostingSeq
				  , CONVERT(VARCHAR(30) , E5TAQV) AS AUDIT_NBR
				  , CONVERT(VARCHAR(30) , E5MINB) AS StatsLedgerSeq
				  , dp.DEPT_CD AS TXN_PROD_DEPT_CD
				  , dp.DEPT_NAME AS TXN_PROD_DEPT_NM
			FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0DF00_ClaimTransHeader_1
					RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
					INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
					INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD ON ZKG0DF00_ClaimTransHeader_1.G0E0CD = ZSE0.E0E0CD
					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 ZHC2 ON ZSE2.E2C2CD = ZHC2.C2C2CD
					RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
					RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD AND ZSE2.E2E0CD = ZSE3.E3E0CD
					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD AND ZSE3.E3E2CD = ZSE4.E4E2CD AND ZSE3.E3E0CD = ZSE4.E4E0CD
					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZSE5.E5E0CD = ZSE3.E3E0CD AND ZSE5.E5E6CD = ZSE3.E3E6CD
					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME ON ZSE2.E2MANU = ZUME.MEMANU AND ZSE2.E2MASE = ZUME.MEMASE AND ZSE2.E2MAEO = ZUME.MEEDNO
					LEFT OUTER JOIN EDW_STAGING.dbo._USBranchMappings bmap ON ZSE0.E0MABN = bmap.Branch
					INNER JOIN EDW_Staging.dbo.STG_CBE_Department dp ON E2C1CD = dp.DEPT_CD
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_TXN_PROD_DEPT_CANDIDATES tpd ON MePORF = tpd.PolicyNumber
			WHERE   ( ZSE3.E3E3F1 <> N'2' ) AND ( ZSE5.E5RZST = '1' )
		
	   /************* 3 Perform RS Update *************** */
	   /** Update RS with revised product dept **/
			UPDATE  rs
			SET     TXN_PROD_DEPT_CD = v.TXN_PROD_DEPT_CD
				  , TXN_PROD_DEPT_NM = v.TXN_PROD_DEPT_NM
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_TXN_PROD_DEPT_GENIUS v ON 
						rs.AUDIT_NBR = v.AUDIT_NBR AND 
						rs.STATSHEADERSEQ = v.STATSHEADERSEQ AND 
						rs.StatsSecSeq = v.StatsSecSeq AND 
						rs.StatsLedgerSeq = v.StatsLedgerSeq AND 
						rs.StatsAmtSeq = v.StatsAmtSeq AND 
						rs.StatsPostingSeq = v.StatsPostingSeq
		
			
		/* Masha Shtaveman July-31-2012
		Update 2 new columns ( Reinsurance Designation 1 and 2 ) in RS_DIRECT_UNDERWRITING for Genius
		*/
		/*Masha Shtaveman June-12-2013
		  Update Reinsurance Designation on the transaction level */
			ALTER INDEX ALL ON EDW_Staging.dbo.MAP_TXN_RDCODE DISABLE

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
					Coalesce(EDV.MZEDR1, ED.MYEDR1) RD1Code,
					Coalesce(EDV.MZEDR2, ED.MYEDR2) RD2Code,
					Coalesce(EDV.MZEDSG, ED.MYEDSG) EDSurrogate, 
					SS.E2MANU MasterNumber,
					SS.E2MASE MasterSequence,                
					Coalesce(EDV.MZVENM, SS.E2CVEN) EndorsementNumber,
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
			
				ALTER INDEX ALL ON EDW_Staging.dbo.MAP_TXN_RDCODE 
				REBUILD WITH (FILLFACTOR = 80, SORT_IN_TEMPDB = ON, maxdop = 8)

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
				
				
				/*08/19/2013 MAS - Populate RD on the policy level for historical transactions		*/
				ALTER INDEX ALL ON EDW_Staging.dbo.MAP_POLICY_ReinsDesignation DISABLE

				TRUNCATE TABLE EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation
		    
				INSERT INTO EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation
				SELECT DISTINCT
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
                          , mpedw.MSTR_PLCY_CD
                          , mpedw.BE_NAME AS layer_nm
                  FROM    SRC_GENIUS_DB.dbo.zumadf00_master
                              INNER JOIN SRC_GENIUS_DB.dbo.zucodf00_coverage ON mamanu = comanu AND mamase = comase
                              INNER JOIN SRC_GENIUS_DB.dbo.zum0df00 zum0 ON zum0.M0MANU = coMANU AND m0mase = coMASE AND CORKRS = M0RKRS AND COSDSQ = M0SDSQ AND COCVSQ = M0CVSQ
                              left outer JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement ON MAMANU = enMANU AND MAMASE = ENMASE AND ENSDSQ = zum0.m0sdsq AND coctco = 'PREM'
                              left outer JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON m0edsg = MYedsg
                              left outer JOIN EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW mpedw ON mpedw.MSTR_PLCY_CD = comanu + comase + CORKRS + COSDSQ COLLATE database_default
                  WHERE  coctco = 'PREM'  
            

				ALTER INDEX ALL ON EDW_Staging.dbo.MAP_POLICY_ReinsDesignation
				REBUILD WITH (FILLFACTOR = 80, SORT_IN_TEMPDB = ON, maxdop = 8)

				--UPDATE RD ocdes on the policy level where transactional level value was not available
				UPDATE  RS
				SET     REINSDESIGNATIONCODE1 = MPR.REINSDESIGNATION1
					  , REINSDESIGNATIONCODE2 = MPR.REINSDESIGNATION2
				FROM    EDW_STAGING.dbo.MAP_POLICY_ReinsDesignation MPR
						INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.MSTR_PLCY_CD_2 = MPR.MSTR_PLCY_CD
						INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						INNER JOIN EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RS ON RS.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				WHERE   AT.POLICY_SOURCE = 'GENIUS' AND 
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
			  inner join EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where 
			 aslob.TRANSACTION_ASLOB_CODE in ('0') 
			 and mpd.PLCY_NBR in ('C010317/002' , 'C011031/001' , 'C011788/001' , 'C011922/001' , 'C012192/001' , 'C012245/001')
			 
			 update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '172')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where 
			 aslob.TRANSACTION_ASLOB_CODE in ('0') 
			 and mpd.PLCY_NBR in ('C011427/001')
			 
			 update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '10')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where 
			 aslob.TRANSACTION_ASLOB_CODE in ('0') 
			 and mpd.PLCY_NBR in ('U001280877/001')

			 -- addition 0n 2013-01-09
			  update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID  from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob  where aslob.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_CODE = '172')
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			  inner join EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
			  on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
			  inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB aslob
			  on rs.TRANSACTION_ASLOB_OID = aslob.BE_ID and aslob.END_DATE = '12/31/9999'
			 where 
			 aslob.TRANSACTION_ASLOB_CODE in ('0') 
			 and mpd.PLCY_NBR in ('C011149/001' , 'C012121/001' , 'C008793/003' , 'P008190/001A')

		-- Statutory Miscodes Tom Quinn
			update rs
			set TRANSACTION_ASLOB_OID = (select BE_ID from EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB mta where mta.END_DATE = '12/31/9999' and TRANSACTION_ASLOB_NAME = '171')
			from EDW_PREPROD.WHSUSR.rs_direct_underwriting rs
			inner join EDW_PREPROD.dbo.map_policy_direct mpd
			on rs.DIRECT_MSTR_PLCY_OID = mpd.be_id
			inner join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB mta
			on mta.BE_ID = rs.TRANSACTION_ASLOB_OID and mta.END_DATE = '12/31/9999' 
			where mpd.PLCY_NBR in (
			'C011259/001',
			'C011454/001',
			'C011503/001',
			'C011565/001',
			'C011566/001',
			'C012383/001'
			)
			and TRANSACTION_ASLOB_NAME <> '171'

			-- miscodes ends

			ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING DISABLE
			
			INSERT INTO EDW_PREPROD.WHSUSR.RS_Direct_Underwriting
					   (
				DIRECT_MSTR_PLCY_OID,
				CEDED_MSTR_PLCY_OID,
				ACCOUNTED_FROM_DAY__OID,
				ACCOUNTED_TO_DAY__OID,
				ACCOUNTING_DAY__OID,
				ACCOUNTING_PERIOD_MONTH__,
				ACC_SEQ_OID,
				ENTRY_DATE_DAY__OID,
				GROSS_RI_OID,
				JRNL_OID,
				ORIG_ORIG_CURR_OID,
				PART_OID,
				PAYEE_OID,
				PREM_FLG_OID,
				REPORTING_DAY__OID,
				REV_CD_OID,
				TRANSACTION_DATE_DAY__OID,
				TXN_TYPE_OID,
				ORIGN_BRKR_OID,
				CLM_SECT_OID,
				TXN_BRCH_OID,
				TRANSACTION_ASSURED_OID,
				TRANSACTION_BROKER_OID,
				TRANSACTION_INSURER_OID,
				NARRATIVE_OID,
				ALLOC_STATUS_OID,
				SETTLEMENT_ORIG_CURR_OID,
				TRANSACTION_LOB_OID,
				TRANSACTION_ASLOB_OID,
				PREALLOCATION_GROUP_OID,
				ADJ_ACCT_PERIOD_MONTH__OI,
				TRANSACTION_DATE,
				TRANSACTION_REFERENCE,
				AUDIT_NBR,
				TOTAL_EARNINGS_DAYS,
				EARNINGS_START_DATE,
				EARNINGS_END_DATE,
				STATSHEADERSEQ,
				StatsSecSeq,
				StatsAmtSeq,
				StatsLedgerSeq,
				StatsPostingSeq,
				TRANS_DESC,
				TRANS_REF1,
				TRANS_REF2,
				SETTL_DUE_DT,
				TRANSACTIONICPFLAG,
				TRANSACTIONICP,
				MISC_EXP,
				MISC_EXP_USD,
				DIRECT_TAX,
				CLSD_AMT_ORIG,
				WRITE_OFF_AMT_ORIG,
				WRITEOFFAMTSETT,
				WRITE_OFF_AMT_USD,
				CLSD_AMT_USD,
				SETTLE_EXC_DIFF_USD,
				TOT_ALLOC_AMT_ORIG,
				TOT_ALLOC_AMT_USD,
				TOT_UNALLOCATED_ORIG_CALC,
				TOT_UNALLOCATED_USD_CALC,
				DIRECT_TAX_USD,
				CEDING_FUNDS_WH,
				CEDING_FUNDS_WH_USD,
				CEDING_RNDNG_ERR,
				ACQUISITIONCOST,
				ACQUISITION_COST_USD,
				AWAC_RI_OVERRIDE,
				AWAC_RI_OVERRIDE_USD,
				BROKERAGEUSD,
				CEDED_ACQUISITION_COST,
				CEDED_ACQUISITION_COST_US,
				CEDED_AWAC_RI_OVERRIDE,
				CEDED_AWAC_RI_OVERRRIDE_U,
				CEDED_BROKERAGE,
				CEDED_BROKERAGE_USD,
				CEDED_COMMISSION,
				CEDED_COMMISSION_USD,
				AUTH_CLM_PD,
				AUTH_CLM_PD_RI,
				AUTH_CLM_PD_RIUSD,
				AUTH_CLM_PD_USD,
				CEDING_COMMISSION,
				CEDING_COMMISSION_USD,
				CEDED_INSURANCE_TAX,
				CEDED_INSURANCE_TAX__USD_,
				PREMIUM_TAX,
				PREMIUM_TAX_USD,
				RNDNG_ERR,
				RNDNG_ERR_USD,
				CEDED_FEE_INCOME,
				CEDED_FEE_INCOME_USD,
				CEDED_FET_DED,
				CEDED_FET_DED_USD,
				CEDED_MISC_EXP,
				CEDED_MISC_EXP_USD,
				CEDED_PREM_TAX_AS_DED,
				CEDED_PREM_TAX_DED_USD,
				TOT_UNALLOCATED_ORIG,
				TOT_UNALLOCATED_USD,
				BROKERAGE,
				CEDING_RNDNG_ERR_USD,
				CEDEDPREMIUM,
				CEDEDPREMIUMUSD,
				COMMISION,
				COMMISSIONUSD,
				FINANCIALS_EXCHANGE_RATE,
				INSURANCE_PREMIUM_TAX,
				INSURANCE_PREMIUM_TAX_USD,
				INSURANCE_TAX,
				INS_TX_ADD_ORIG,
				INS_TX_ADD_USD,
				INS_TX_DED_ORIG,
				INS_TX_DED_USD,
				INSURANCE_TAX_USD,
				LAE,
				LAE_USD,
				NETPREMIUM,
				NETPREMIUMUSD,
				PREMIUM,
				PREMIUMUSD,
				SHARE_OF_WHOLE_PCT,
				TRANSACTION_AMOUNT,
				TRANSACTION_AMOUNT__USD_,
				CEDED_TAX_USD,
				CEDED_INS_TAX_ADD_ORIG,
				CEDED_INS_TAX_ADD_USD,
				CEDED_INS_TAX_DEDUCT_ORIG,
				CEDED_INS_TAX_DEDUCT_USD,
				CEDED_TAX,
				FEE_INCOME,
				FEE_INCOME_USD,
				FET_DEDUTION,
				CEDEDNETPREMIUM,
				CEDEDNETPREMIUMUSD,
				FET_DEDUTION_USD,
				FUNDS_WH,
				FUNDS_WH_USD,
				CEDED_LAE,
				CEDED_LAE_USD,
				CEDED_PREMIUM_PERCENTAGE,
				FINPRODGROUP,
				RESERVEGROUP,
				TXN_PROD_DEPT_CD,
				TXN_PROD_DEPT_NM,
				DARWIN_TRX_ID,
				COVERAGE,
				UND_COMM_RATE,
				REINSDESIGNATIONCODE1,
				REINSDESIGNATIONCODE2,
				BUSINESSTYPECODE,
				POLICY_TRX_REASON,
				POLICY_TRX_COMMENTS,
				POLICY_TRX_PROCESSOR
			)
			     
			SELECT
			[DIRECT_MSTR_PLCY_OID]		= DIRECT_MASTER_POLICY,
			[CEDED_MSTR_PLCY_OID]		= '9033237',
			[ACCOUNTED_FROM_DAY__OID]	= ACCOUNTED_FROM_DAY,
			[ACCOUNTED_TO_DAY__OID]		= ACCOUNTED_TO_DAY,
			[ACCOUNTING_DAY__OID]		= ACCOUNTING_DAY,
			[ACCOUNTING_PERIOD_MONTH__]	= ACCOUNTING_PERIOD_MONTH,
			[ACC_SEQ_OID]				= ACCUMULATION_SEQUENCE,
			[ENTRY_DATE_DAY__OID]		= ENTRY_DATE_DAY,
			[GROSS_RI_OID]				= GROSS_RI,
			[JRNL_OID]					= JOURNAL_TYPE,
			[ORIG_ORIG_CURR_OID]		= ORIG_ORIGINAL_CURRENCY,
			[PART_OID]					= PARTICIPANT,
			[PAYEE_OID]					= PAYEE,
			[PREM_FLG_OID]				= PREMIUM_FLAG,
			[REPORTING_DAY__OID]		= REPORTING_DAY,
			[REV_CD_OID]				= REVENUE_CODE,
			[TRANSACTION_DATE_DAY__OID]	= TRANSACTION_DATE_DAY,
			[TXN_TYPE_OID]				= TRANSACTION_TYPE,
			[ORIGN_BRKR_OID]			= ORIGINAL_BROKER,
			[CLM_SECT_OID]				= CLAIM_SECTION,
			[TXN_BRCH_OID]				= TRANSACTION_BRANCH,
			[TRANSACTION_ASSURED_OID]	= TRANSACTION_ASSURED,
			[TRANSACTION_BROKER_OID]	= TRANSACTION_BROKER,
			[TRANSACTION_INSURER_OID]	= TRANSACTION_INSURER,
			[NARRATIVE_OID]				= NARRATIVE,
			[ALLOC_STATUS_OID]			= ALLOCATION_STATUS,
			[SETTLEMENT_ORIG_CURR_OID]	= WOFF_SETTL_CURR,
			[TRANSACTION_LOB_OID]		= TRANSACTION_LOB,
			[TRANSACTION_ASLOB_OID]		= TRANSACTION_ASLOB,
			[PREALLOCATION_GROUP_OID]	= PREALLOCATION_GROUP,
			[ADJ_ACCT_PERIOD_MONTH__OI]	= ADJ_ACCT_PERIOD_MONTH,
			[TRANSACTION_DATE]			= TRANSACTION_DATE,
			[TRANSACTION_REFERENCE]		= TRANSACTION_REF,
			[AUDIT_NBR]					= AUDIT_NBR,
			[TOTAL_EARNINGS_DAYS]		= TOTAL_EARNINGS_DAYS,
			[EARNINGS_START_DATE]		= EARNINGS_START_DATE,
			[EARNINGS_END_DATE]			= EARNINGS_END_DATE,
			[STATSHEADERSEQ]			= STATSHEADERSEQ,
			[StatsSecSeq]				= StatsSecSeq,
			[StatsAmtSeq]				= StatsAmtSeq,
			[StatsLedgerSeq]			= StatsLedgerSeq,
			[StatsPostingSeq]			= StatsPostingSeq,
			[TRANS_DESC]				= TRANS_DESC,
			[TRANS_REF1]				= TRANS_REF1,
			[TRANS_REF2]				= TRANS_REF2,
			[SETTL_DUE_DT]				= SETTL_DUE_DT,
			[TRANSACTIONICPFLAG]		= TRANSACTIONICPFLAG,
			[TRANSACTIONICP]			= TRANSACTIONICP,
			[MISC_EXP]					= 0,
			[MISC_EXP_USD]				= 0,
			[DIRECT_TAX]				= case When REVENUE_CODE = '613606'  AND TXN_PROD_DEPT_CD <>'C7' then TRANSACTION_AMOUNT else 0 end, 
			[CLSD_AMT_ORIG]				= case When REVENUE_CODE = '613606' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[WRITE_OFF_AMT_ORIG]		= 0,
			[WRITEOFFAMTSETT]			= 0,
			[WRITE_OFF_AMT_USD]			= 0,
			[CLSD_AMT_USD]				= 0,
			[SETTLE_EXC_DIFF_USD]		= 0,
			[TOT_ALLOC_AMT_ORIG]		= 0,
			[TOT_ALLOC_AMT_USD]			= 0,
			[TOT_UNALLOCATED_ORIG_CALC]	= 0,
			[TOT_UNALLOCATED_USD_CALC]	= 0,
			[DIRECT_TAX_USD]			= case When REVENUE_CODE = '613606'  AND TXN_PROD_DEPT_CD <>'C7' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[CEDING_FUNDS_WH]			= 0,
			[CEDING_FUNDS_WH_USD]		= 0,
			[CEDING_RNDNG_ERR]			= 0,
			[ACQUISITIONCOST]			= case when ACCUMULATION_SEQUENCE = '264927' and REVENUE_CODE != '7065134' then TRANSACTION_AMOUNT else 0 end, -- comm
			[ACQUISITION_COST_USD]		= case when ACCUMULATION_SEQUENCE = '264927' and REVENUE_CODE != '7065134' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[AWAC_RI_OVERRIDE]			= 0,
			[AWAC_RI_OVERRIDE_USD]		= 0,
			[BROKERAGEUSD]				= 0,
			[CEDED_ACQUISITION_COST]	= 0,
			[CEDED_ACQUISITION_COST_US]	= 0,
			[CEDED_AWAC_RI_OVERRIDE]	= 0,
			[CEDED_AWAC_RI_OVERRRIDE_U]	= 0,
			[CEDED_BROKERAGE]			= 0,
			[CEDED_BROKERAGE_USD]		= 0,
			[CEDED_COMMISSION]			= 0,
			[CEDED_COMMISSION_USD]		= 0,
			[AUTH_CLM_PD]				= 0,
			[AUTH_CLM_PD_RI]			= 0,
			[AUTH_CLM_PD_RIUSD]			= 0,
			[AUTH_CLM_PD_USD]			= 0,
			[CEDING_COMMISSION]			= 0,
			[CEDING_COMMISSION_USD]		= 0,
			[CEDED_INSURANCE_TAX]		= 0,
			[CEDED_INSURANCE_TAX__USD_]	= 0,
			[PREMIUM_TAX]				= 0,
			[PREMIUM_TAX_USD]			= 0,
			[RNDNG_ERR]					= 0,
			[RNDNG_ERR_USD]				= 0,
			[CEDED_FEE_INCOME]			= 0,
			[CEDED_FEE_INCOME_USD]		= 0,
			[CEDED_FET_DED]				= 0,
			[CEDED_FET_DED_USD]			= 0,
			[CEDED_MISC_EXP]			= 0,
			[CEDED_MISC_EXP_USD]		= 0,
			[CEDED_PREM_TAX_AS_DED]		= 0,
			[CEDED_PREM_TAX_DED_USD]	= 0,
			[TOT_UNALLOCATED_ORIG]		= 0,
			[TOT_UNALLOCATED_USD]		= 0,
			[BROKERAGE]					= 0,
			[CEDING_RNDNG_ERR_USD]		= 0,
			[CEDEDPREMIUM]				= 0,
			[CEDEDPREMIUMUSD]			= 0,
			[COMMISION]					= case When REVENUE_CODE = '613366' then TRANSACTION_AMOUNT else 0 end,
			[COMMISSIONUSD]				= case When REVENUE_CODE = '613366' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[FINANCIALS_EXCHANGE_RATE]	= FINANCIALS_EXCHANGE_RATE,
			[INSURANCE_PREMIUM_TAX]		= 0,
			[INSURANCE_PREMIUM_TAX_USD]	= 0,
			[INSURANCE_TAX]				= case WHEN REVENUE_CODE='136042563' then TRANSACTION_AMOUNT else 0 end,
			[INS_TX_ADD_ORIG]			= case WHEN REVENUE_CODE='613606' AND TXN_PROD_DEPT_CD ='C7' then TRANSACTION_AMOUNT else 0 end,
			[INS_TX_ADD_USD]			= case When REVENUE_CODE = '613606' AND TXN_PROD_DEPT_CD ='C7' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[INS_TX_DED_ORIG]			= 0,
			[INS_TX_DED_USD]			= 0,
			[INSURANCE_TAX_USD]			= case WHEN REVENUE_CODE='136042563' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[LAE]						= 0,
			[LAE_USD]					= 0,
			[NETPREMIUM]				= case When JOURNAL_TYPE = '486656' then TRANSACTION_AMOUNT else 0 end,
			[NETPREMIUMUSD]				= case When JOURNAL_TYPE = '486656' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[PREMIUM]					= case When PREMIUM_FLAG = '486793' then TRANSACTION_AMOUNT else 0 end,
			[PREMIUMUSD]				= case When PREMIUM_FLAG = '486793' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[SHARE_OF_WHOLE_PCT]		= 0,
			[TRANSACTION_AMOUNT]		= TRANSACTION_AMOUNT,
			[TRANSACTION_AMOUNT__USD_]	= TRANSACTION_AMOUNT__USD_,
			[CEDED_TAX_USD]				= 0,
			[CEDED_INS_TAX_ADD_ORIG]	= 0,
			[CEDED_INS_TAX_ADD_USD]		= 0,
			[CEDED_INS_TAX_DEDUCT_ORIG]	= 0,
			[CEDED_INS_TAX_DEDUCT_USD]	= 0,
			[CEDED_TAX]					= 0,
			[FEE_INCOME]				= Case When REVENUE_CODE = '7065124' then TRANSACTION_AMOUNT else 0 end,
			[FEE_INCOME_USD]			= Case When REVENUE_CODE = '7065124' then TRANSACTION_AMOUNT__USD_ else 0 end,
			[FET_DEDUTION]				= 0,
			[CEDEDNETPREMIUM]			= 0,
			[CEDEDNETPREMIUMUSD]		= 0,
			[FET_DEDUTION_USD]			= 0,
			[FUNDS_WH]					= 0,
			[FUNDS_WH_USD]				= 0,
			[CEDED_LAE]					= 0,
			[CEDED_LAE_USD]				= 0,
			[CEDED_PREMIUM_PERCENTAGE]	= 0,
			FINPRODGROUP				= TDS.FINPRODGROUP,
			RESERVEGROUP				= TDS.RESERVEGROUP,
			TXN_PROD_DEPT_CD			= TDS.TXN_PROD_DEPT_CD,
			TXN_PROD_DEPT_NM			= PD.BE_NAME,
			DARWIN_TRX_ID				= TDS.DARWIN_TRX_ID,
			COVERAGE					= TDS.COVERAGE,
			UND_COMM_RATE				= TDS.UND_COMM_RATE,
			REINSDESIGNATIONCODE1		= ATT.REINSDESIGNATIONCODE1,
			REINSDESIGNATIONCODE2		= ATT.REINSDESIGNATIONCODE2,
			BUSINESSTYPECODE			= TDS.BUSINESSTYPECODE,
			POLICY_TRX_REASON			= TDS.POLICY_TRX_REASON,
			POLICY_TRX_COMMENTS			= TDS.POLICY_TRX_COMMENTS,
			POLICY_TRX_PROCESSOR		= TDS.POLICY_TRX_PROCESSOR
			
			FROM EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_DRW TDS
			INNER JOIN SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC TRX on
				TDS.DARWIN_TRX_ID = TRX.DARWIN_TRX_ID collate database_default and
				TDS.COVERAGE = TRX.COVERAGE collate database_default
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_DRW ATT on ATT.BE_ID = 'D' + TRX.POLICY_SUBID collate database_default
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PROD_DEPT PD on TDS.TXN_PROD_DEPT_CD = PD.PROD_DEPT_CD and PD.END_DATE = '12/31/9999'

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

