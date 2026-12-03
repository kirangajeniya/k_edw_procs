-- Database: SRC_GENIUS_DB
-- Schema: dbo
-- Procedure: usp_DataCleanup


CREATE PROCEDURE [dbo].[usp_DataCleanup]
AS /*****************************************************************************
            **   Name:  [dbo].[usp_DataCleanup]
            **   Desc:     updates table
            **   Tables:   Edw_Staging - Multi table update
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **    31-Dec-2012 Tom Quinn				Added Procede Genius Deco Code
            **    22-Jan-2013 Tom Quinn				Revised Procede Genius Deco Code for future dated
            **	  05-Feb-2013 Gray Eastaugh			Revised deco code to remove drop tables and insert new rows to existing delete candidates
			**	  08-May-2013 Tom Quinn				Updated C2E to be Errors and Omissions
			**	  08-Nov-2013 Max Gluzman			TIRS UPDATE to load all currenrcy reference data for all months to date for 215 currency
			**	  10-dec-2013 Tom Quinn				Fix Revenue Codes wher flag is incorrect
			**	  03-Jun-2014 Tom Quinn				Fix P020202/001 to be London branch
			**	  28-Jul-2014 Max Gluzman			Update ASLOB for 2 TIRS Contracts
			**	  04-Aug-2014 Tom Quinn				Temp fix for Genius currencies for 2014/07
			**	  29-Sep-2014 Tom Quinn				Change for US Trade Credit 
			**	  07-Nov-2014 Tom Quinn				Brokerage Specialty Changes AWOZ etc. EDW_Staging.dbo._US_Brokerage_Specialty
			**	  25-Nov-2014 Tom Quinn				Bermuda Reorg - Brokerage Specialty Changes EDW_Staging.dbo._US_Brokerage_Specialty
			**	  11-Dec-2014 Tom Quinn				Bermuda Reorg - Add exclusions
			**	  13-Jan-2015 Tom Quinn				Bermuda Splits Cleanup
			**	  14-Jan-2015 Gray Eastaugh			Miami branch additions for US Business type mapping
			**	  16-Jan-2015 Tom Quinn				AWSL to DSI Cleanup
			**	  25-Jan-2015 Tom Quinn				AWSL to DSI Cleanup - name change
			**	  26-Mar-2015 Tom Quinn				AWLL to AWAL Delta fixes
			**	  31-Mar-2015 Gray Eastaugh			Update to include NewYork for C9 NEWYORKA
			**	  1-May-2015 Gray Eastaugh			Update to include additional NewYork branches for C9 NEWYORKB and NEWYORKN
			**    11-Sep-2015 TQ					Add logic for the Delat table to ensure it does not get cleaned out on second run
			**    02-Oct-2015 TQ					US Stat Updates INC0236992, INC0237001
			**    7-oct-2015 TQ						PGK currency fix genius and OB
			**	  02-Nov-2015 Tom Quinn				Allocation Fixes - amounts
			**	  25-02-2016 Gray Eastaugh		    Added AWLB to top level US Business Type mapping of 'I'
			**	  04-28-2016 Tom Quinn				C8FA Changes	
			**    05-02-2016 Neil Reilly			Moving cleanup script to src_genius_db and embedding the call to the aw_src -> src_genius_db data pull in the proc
			**    08-06-2017 Robert Mc Gonigle Added DELETEs to remove a source duplicate issue.
			**	                               AccuRev #3605, Jira #: SD-2984, CCB #: 8726
			**    26-10-2017 Robert Mc Gonigle Refined ZKFF (catastrophe dimension table) DELETEs so 
      **                                 that 'C' (Catastrophe) entries are
      **                                 removed rather than 'E' (Event) entries.
      **                                 The business is aware of this duplicate issue and it is being addressed.
      **                                 In the meantime we should delete any 'C' entries as it is unlikely
      **                                 claims will be written against these.
			**	                               AccuRev #4195, Jira #: SD-17835, CCB #: 9410
			**	  30-Jan-2018 Tom Pickrell	Move LOOKUP_GNS_PAYMENT_LEDGER table upate to genius cleanup proc
			**	2018-05-03	Gray Eastaugh	Update GNS_PAYMENT Ledger table to remove filter of US companies
			**	2018-06-14	Gray Eastaugh	Update audit number 3926313 to push it forward into June 2018 (was not in EDW as at May 2018 ME)
			**	2019-01-16	Tom Pickrell	Remove tirs updates and move to tirs extract ssis package
			**  2019-04-02  Robert Mc Gonigle EDW-2857 Update the field used for MPD PLCY_LOB field for Political Risk products.
      **  2019-06-11  Robert Mc Gonigle EDW-3156 Update the fields used for MPD PLCY_FORM_CD field.
	  ** 2019-09-23	Gray Eastaugh	Remove problem claims from Genius source that are creating false fail in Genius claims daily audit
	  ** 2020-05-29 Jerry Fernandez Commented out code that updates transaction date field to 121220 where year is after 2020. SD-97527 & SD-107509
	  ** 2022-01-11 Masha Shatveman  Added columns to the LOOKUP_GNS_PAYMENT_LEDGER table
	  ** 2023-06-14 Tom Pickrell  Remove update for claim P027138/001-007 reserves - source data is correct
	  ** 2023-10-26 Tom Pickrell  Add option (force order) to the LOOKUP_GNS_PAYMENT_LEDGER table insert for performance
      ** 2024-01-05 SnGaikwad     SD-253032: Added Payeename from table ZNNPDF00_PersonDetail. Updated address for blank records.
	  ** 2024-03-25 Ben Renshaw		SF-119: Revised logic that populates EDW_PREPROD.dbo.LOOKUP_GNS_PAYMENT_LEDGER to provide full length address and also include US payment records
	  ** 2024-09-24	Ben Renshaw		SD-296645: Revised logic that populates EDW_PREPROD.dbo.LOOKUP_GNS_PAYMENT_LEDGER to use the Payee email address for the notification email if an email hasn't been entered on the payment
 ******************************************************************************/

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
                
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.';
                            
            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
        END;

    ELSE
        BEGIN


            BEGIN TRY 

               -- EXEC SRC_GENIUS_DB.dbo.usp_load_genius_extract_data

                BEGIN TRANSACTION;                            


/*Santosh - 23/Oct/2017 - code for deletion of duplicates*/
	DELETE 
		FROM AW_SRC.genius_extract.ZKFFDF00_Catastrophe 
	WHERE 
		FFFFCD IN (SELECT FFFFCD FROM AW_SRC.genius_extract.ZKFFDF00_Catastrophe GROUP BY FFFFCD HAVING COUNT(*)>1) 
		AND FFFFQU = 'C'

 EXEC SRC_GENIUS_DB.dbo.usp_load_genius_extract_data
---------------- C8FA Fixes
-- ZHC1
                UPDATE  SRC_GENIUS_DB.dbo.ZHC1DF00_Class1
                SET     C1C1CD = 'C8FAS' ,
                        C1C1DS = 'Marine Fine Art & Specie'
                WHERE   C1C1CD = 'C8FA';

                UPDATE  AW_SRC.genius.ZHC1DF00_Class1
                SET     C1C1CD = 'C8FAS' ,
                        C1C1DS = 'Marine Fine Art & Specie'
                WHERE   C1C1CD = 'C8FA';


-- ZUMA
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMAC1 = 'C8FAS'
                WHERE   MAMAC1 = 'C8FA'; 

                UPDATE  AW_SRC.genius.ZUMADF00_Master
                SET     MAMAC1 = 'C8FAS'
                WHERE   MAMAC1 = 'C8FA'; 

-- ZUME
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMAC1 = 'C8FAS'
                WHERE   MEMAC1 = 'C8FA'; 

-- zusf
                UPDATE  SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                SET     SFC1CD = 'C8FAS'
                WHERE   SFC1CD = 'C8FA';

                UPDATE  AW_SRC.genius.ZUSFDF00_SectionDetail
                SET     SFC1CD = 'C8FAS'
                WHERE   SFC1CD = 'C8FA';

-- zuen
                UPDATE  SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                SET     ENC1CD = 'C8FAS'
                WHERE   ENC1CD = 'C8FA';

-- zse2
                UPDATE  SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
                SET     E2C1CD = 'C8FAS'
                WHERE   E2C1CD = 'C8FA';

                UPDATE  AW_SRC.genius.ZSE2DF00_StatisticsSection
                SET     E2C1CD = 'C8FAS'
                WHERE   E2C1CD = 'C8FA';

				
-- PGK currency fix
                UPDATE  SRC_GENIUS_DB.dbo.ZACJDF00_CurrencyRateTable
                SET     CJD5FF = 0.397600000
                WHERE   CJCUCD = 'pgk'
                        AND CJD5E9 = '2014003BS';

                UPDATE  cch
                SET     DROE = 2.51509050
                FROM    SRC_LLOYDS_DB.dbo.CURRENCYROEHISTORY cch
                        INNER JOIN SRC_LLOYDS_DB.dbo.Currency ccx ON ccx.LCURRENCYKEY = cch.LCURRENCYKEY
                WHERE   ccx.SCCY = 'pgk'
                        AND DTACTIVEFROM = '2014-03-27 00:00:00.000'
                        AND LCURRENCYROEHISTORYKEY = 53168;


/*
  THIS CODE MOVED TO A POST RS LOAD RSDU PROC AS PART OF THE EDW2 GENIUS INTEGRATION
  RMG 01/12/2021
-- Allocation Status Fixes

-- update allocation statuses for Genius mismatches
-- Direct Underwriting
-- the actual rsdu update for this is in EDW_PREPROD.dbo.usp_rs_post_switch_update
                UPDATE  tds
                SET     ALLOCATION_STATUS = ax1.BE_ID
                FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING tds  -- only the tds is updated here?
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = tds.DIRECT_MASTER_POLICY
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = tds.ALLOCATION_STATUS
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN ( SELECT DISTINCT
                                            CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI E5TAQV ,
                                            CONVERT(VARCHAR(10), E5TARI) COLLATE Latin1_General_CI_AI E5TARI
                                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                   ) zse5 ON zse5.E5TAQV = AUDIT_NBR
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
                                                              AND ax.END_DATE = '12/31/9999'
                WHERE   1 = 1
                        AND attp.POLICY_SOURCE = 'Genius'
                        AND ax.ALLOC_CD <> zse5.E5TARI;
*/

/*
  THIS CODE MOVED TO A POST RS LOAD RSDA PROC AS PART OF THE EDW2 GENIUS INTEGRATION
  RMG 01/12/2021

-- Direct Account
                UPDATE  rs
                SET     ALLOCATION_STATUS = ax1.BE_ID
                FROM    EDW_PREPROD.dbo.TDS_ACCOUNT rs
                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = rs.ALLOCATION_STATUS
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN ( SELECT DISTINCT
                                            CONVERT(VARCHAR(10), E5TAQV) COLLATE Latin1_General_CI_AI E5TAQV ,
                                            CONVERT(VARCHAR(10), E5TARI) COLLATE Latin1_General_CI_AI E5TARI
                                     FROM   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                   ) zse5 ON zse5.E5TAQV = AuditNumber
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
                                                              AND ax.END_DATE = '12/31/9999'
                WHERE   1 = 1
                        AND ax.ALLOC_CD <> zse5.E5TARI;

-- Amounts
                UPDATE  rs
                SET     rs.CLSD_AMT_USD = tds.CLOSEDAMTUSD ,
                        rs.TOT_ALLOC_AMT_USD = tds.TOTALLOCAMTUSD ,
                        rs.SETTLE_EXC_DIFF_USD = tds.SETTLEEXCDIFFUSD ,
                        rs.WRITE_OFF_AMT_USD = tds.WRITEOFFAMTUSD ,
                        rs.TOT_UNALLOCATED_USD = tds.TOT_Unalloc_usd ,
                        rs.CLSD_AMT_ORIG = tds.CLOSEDAMTORIG ,
                        rs.TOT_ALLOC_AMT_ORIG = tds.TOTALLOCAMTORIG ,
                        rs.WRITE_OFF_AMT_ORIG = tds.WRITEOFFAMTORIG ,
                        rs.TOT_UNALLOCATED_ORIG = tds.TOT_Unalloc_orig
                FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = rs.ALLOC_STATUS_OID
                                                              AND ax.END_DATE = '12/31/9999'
                        INNER JOIN ( SELECT rsda.AuditNumber ,
                                            rsda.StatsLedgerSeq ,
                                            rsda.StatsHeaderSeq ,
                                            rsda.StatsPostingSeq ,
                                            alloc.ALLOC_CD ,
                                            rsda.CLOSEDAMTUSD ,
                                            rsda.TOTALLOCAMTUSD ,
                                            rsda.SETTLEEXCDIFFUSD ,
                                            rsda.WRITEOFFAMTUSD ,
                                            rsda.CLOSEDAMTUSD
                                            - rsda.TOTALLOCAMTUSD
                                            - rsda.SETTLEEXCDIFFUSD
                                            - rsda.WRITEOFFAMTUSD AS TOT_Unalloc_usd ,
                                            rsda.CLOSEDAMTORIG ,
                                            rsda.TOTALLOCAMTORIG ,
                                            rsda.WRITEOFFAMTORIG ,
                                            rsda.CLOSEDAMTORIG
                                            - rsda.TOTALLOCAMTORIG
                                            - rsda.SETTLEEXCDIFFUSD
                                            - rsda.WRITEOFFAMTORIG TOT_Unalloc_orig
                                     FROM   EDW_PREPROD.dbo.TDS_ACCOUNT rsda
                                            INNER JOIN EDW_PREPROD.dbo.MAP_ALLOC_STATUS alloc ON alloc.BE_ID = rsda.ALLOCATION_STATUS
                                                              AND alloc.END_DATE = '12/31/9999'
                                   ) tds ON tds.AuditNumber = rs.AuditNumber
                                            AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
                                            AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
                                            AND tds.StatsPostingSeq = rs.StatsPostingSeq
                WHERE   rs.TOT_UNALLOCATED_USD <> tds.TOT_Unalloc_usd;
*/

-- Allocation Status Fixes ENDS

-- TRIBAL Nations Logic
-- Created by Tom Quinn on 12-Nov-2008
-- need to create master policy table
-- then update children with master policy number
-- then delete master policies so they are not entered into EDW

                TRUNCATE TABLE [SRC_GENIUS_DB].[dbo].EDW_MasterPolicies;
                TRUNCATE TABLE EDW_Staging.dbo._US_Brokerage_Specialty;
                TRUNCATE TABLE EDW_Staging.dbo.map_znn8_dupes;
                TRUNCATE TABLE EDW_Staging.dbo.MAP_LOB;
                TRUNCATE TABLE EDW_Staging.dbo.tmp_zse3_clm_fixes;

-- **	  04-Aug-2014 Tom Quinn				Temp fix for Genius currencies for 2014/07
      --Update ZACJ
      --Set CJD5FF = 
      --      (
      --                  Select CJD5FF From SRC_GENIUS_DB.dbo.ZACJDF00_CurrencyRateTable ZACJ1
      --                  INNER JOIN SRC_GENIUS_DB.dbo.ZACADF00_CurrencyCode ZACA1 ON ZACJ1.CJCNCD = ZACA1.CACNCD AND ZACJ1.CJCUCD = ZACA1.CACUCD
      --                  WHERE
      --                  CONVERT(VARCHAR(255) , CASE ZACJ1.CJD5E9
      --                                    WHEN '*CURRENT' THEN ZACJ1.CJD5E9
      --                                    ELSE LEFT(ZACJ1.CJD5E9 , 4) + '/' + RIGHT(LEFT(ZACJ1.CJD5E9 ,7) , 2)
      --                                    END) in ('*CURRENT') and CACNCD = 'AWAC'
      --                              And ZACJ1.CJCUCD = ZACJ.CJCUCD
      --                              and ZACA1.CACNCD = 'AWAC'
      --            )     
      --      FROM    SRC_GENIUS_DB.dbo.ZACJDF00_CurrencyRateTable ZACJ
      --            INNER JOIN SRC_GENIUS_DB.dbo.ZACADF00_CurrencyCode ZACA ON ZACJ.CJCNCD = ZACA.CACNCD AND ZACJ.CJCUCD = ZACA.CACUCD
      --WHERE   
      --( CACNCD = 'AWAC' )
      ----and CONVERT(VARCHAR(255) , ZACA.CAPGCD)  ='GBP'
      --and CONVERT(VARCHAR(255) , CASE ZACJ.CJD5E9
      --      WHEN '*CURRENT' THEN ZACJ.CJD5E9
      --      ELSE LEFT(ZACJ.CJD5E9 , 4) + '/' + RIGHT(LEFT(ZACJ.CJD5E9 ,7) , 2)
      --      END) in ('2014/07')

-- US Stat Updates INC0236992, INC0237001
-- Risk Location State
                UPDATE  zusf
                SET     zusf.SFA3CD = 'MISC'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                WHERE   MACNCD = 'awau'
                        AND MAPORF LIKE 'T%'
                        AND LTRIM(RTRIM(SFA3CD)) = '';
-- transaction ASLOB
                UPDATE  zse2
                SET     E2CVN3 = '280'
                FROM    SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection zse2
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = E2MANU
                                                              AND MAMASE = E2MASE
                WHERE   MAPORF IN ( 'TM22891/001', 'TC23545/001' )
                        AND E2CVN3 = '0';



-- AWSL to DSI STARTS

                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MACNCD = 'DSI'
                WHERE   MACNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MECNCD = 'DSI'
                WHERE   MECNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0CNCD = 'DSI'
                WHERE   E0CNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                SET     E5CNCD = 'DSI'
                WHERE   E5CNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount
                SET     M4CNCD = 'DSI'
                WHERE   M4CNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster
                SET     BLCNCD = 'DSI'
                WHERE   BLCNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZARADF00
                SET     RACNCD = 'DSI'
                WHERE   RACNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZABODF00_BankAccountLink
                SET     BOCNCD = 'DSI'
                WHERE   BOCNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZANLDF00_AccountingActivityHdr
                SET     NLCNCD = 'DSI'
                WHERE   NLCNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZUSPDF00_Participation
                SET     SPSPPN = 'DSI'
                WHERE   SPSPPN = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNADF00_Name
                SET     NANACD = 'DSI'
                WHERE   NANACD = 'AWSL';

				-- update name as well as code
                UPDATE  SRC_GENIUS_DB.dbo.ZNNADF00_Name
                SET     NANANM = 'Darwin Select Insurance Company'
                WHERE   NANACD IN ( 'AWSL', 'DSI' );
				---

                UPDATE  SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
                SET     NINACD = 'DSI'
                WHERE   NINACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNNDF00_NameToName
                SET     NNNACD = 'DSI'
                WHERE   NNNACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail
                SET     NPNACD = 'DSI'
                WHERE   NPNACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNQDF00
                SET     NQNACD = 'DSI'
                WHERE   NQNACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                SET     NCNACD = 'DSI'
                WHERE   NCNACD = 'AWSL';

				-- update name
                UPDATE  SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                SET     NCLHNM = 'Darwin Select Insurance Company'--,
                        ,
                        NCADNM = 'Darwin Select Insurance Company'
                WHERE   NCNACD IN ( 'AWSL', 'DSI' );
				---

                UPDATE  SRC_GENIUS_DB.dbo.ZNNUDF00_NameUsage
                SET     NUNACD = 'DSI'
                WHERE   NUNACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNCYDF00_NameInvolvementType
                SET     CYNUCD = 'DSI'
                WHERE   CYNUCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress
                SET     NZNACD = 'DSI'
                WHERE   NZNACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNDXDF00
                SET     DXNACD = 'DSI'
                WHERE   DXNACD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
                SET     N8NACD = 'DSI'
                WHERE   N8NACD = 'AWSL';

-- AWSL to DSI ENDS

-- AWLL to AWAL begins

                IF EXISTS ( SELECT DISTINCT
                                    MAPORF
                            FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                            WHERE   MACNCD = 'AWLL'
                                    AND MAMABN = 'LLYSING' )
                    BEGIN

						TRUNCATE TABLE EDW_Staging.dbo.MAP_LLOYDS_DELTA

                        INSERT INTO EDW_Staging.dbo.MAP_LLOYDS_DELTA
                        SELECT DISTINCT
                                MAPORF ,
                                MAMANU ,
                                MAMASE ,
                                MABRNC ,
                                MAMABN ,
                                MACNCD
                        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                        WHERE   MACNCD = 'AWLL'
                                AND MAMABN = 'LLYSING';
                    END;

					UPDATE STATISTICS EDW_Staging.dbo.MAP_LLOYDS_DELTA

-- zuma
                UPDATE  ttd
                SET     MACNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ttd
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.MAMANU
                                                              AND delta.MAMASE = ttd.MAMASE;

-- zume
                UPDATE  ttd
                SET     MECNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ttd
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.MEMANU
                                                              AND delta.MAMASE = ttd.MEMASE;

-- zse0
                UPDATE  ttd
                SET     E0CNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ttd
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.E0MANU
                                                              AND delta.MAMASE = ttd.E0MASE;


-- zse5
                UPDATE  ttd
                SET     E5CNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ttd
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.E5MANU
                                                              AND delta.MAMASE = ttd.E5MASE;
-- zsm4
                UPDATE  zsm4
                SET     M4CNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ttd
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 ON zsm4.M4MINB = ttd.E5MINB
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.E5MANU
                                                              AND delta.MAMASE = ttd.E5MASE;

-- zabl
                UPDATE  zabl
                SET     BLCNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ttd
                        INNER JOIN SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster zabl ON zabl.BLMPNB = ttd.E5MPNB
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.E5MANU
                                                              AND delta.MAMASE = ttd.E5MASE;

-- zara
                UPDATE  ttd
                SET     RACNCD = 'AWAL'
                FROM    SRC_GENIUS_DB.dbo.ZARADF00 ttd
                        INNER JOIN EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAMANU = ttd.RAMANU
                                                              AND delta.MAMASE = ttd.RAMASE;

-- AWLL to AWAL ends 


-- New York Trade Credit Fixes
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MACNCD = 'DSI'
                WHERE   MACNCD = 'AWSL';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MECNCD = 'DSI'
                WHERE   MECNCD = 'AWSL';

-- transaction data
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0CNCD = 'DSI'
                WHERE   E0CNCD = 'AWSL';


-- Markel branch fix
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'LONDON'
                WHERE   MAPORF = 'P020202/001';


                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'LONDON'
                WHERE   MEPORF = 'P020202/001';

/* C2E Change 2013-05-08*/
 
                UPDATE  SRC_GENIUS_DB.dbo.ZHC1DF00_Class1
                SET     C1C1DS = 'Errors and Omissions'
                WHERE   C1C1CD = 'C2E';

-- branch switch 2010-11-26 BErmuda trade Credit > Bermuda

                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'BERMUDA'
                WHERE   MAMABN = 'BERMUDTC';

                UPDATE  [SRC_GENIUS_DB].[dbo].ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'BERMUDA'
                WHERE   MEMABN = 'BERMUDTC';

                UPDATE  [SRC_GENIUS_DB].[dbo].ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'BERMUDA'
                WHERE   E0MABN = 'BERMUDTC';

-- branch switch 2011-04-04 LONDON trade Credit > London

                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'LONDON'
                WHERE   MAMABN = 'LONDONTC';

                UPDATE  [SRC_GENIUS_DB].[dbo].ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'LONDON'
                WHERE   MEMABN = 'LONDONTC';

                UPDATE  [SRC_GENIUS_DB].[dbo].ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'LONDON'
                WHERE   E0MABN = 'LONDONTC';

-- Step 1 - create table of master policies

                INSERT  INTO [SRC_GENIUS_DB].[dbo].[EDW_MasterPolicies]
                        ( [MAMANU] ,
                          [MAMASE] ,
                          [MAMATI] ,
                          [MAMADS] ,
                          [MAMADE] ,
                          [MAMAMT] ,
                          [MASSCD] ,
                          [MAMAPC] ,
                          [MAMAPS] ,
                          [MAMAI1] ,
                          [MAMAI2] ,
                          [MAMANG] ,
                          [MAICDT] ,
                          [MAUWYR] ,
                          [MAOGIC] ,
                          [MAEKDT] ,
                          [MAMAWD] ,
                          [MAINTM] ,
                          [MAEXTM] ,
                          [MAPORF] ,
                          [MAMASN] ,
                          [MAMJCD] ,
                          [MAMNCD] ,
                          [MAMAIT] ,
                          [MAPNSN] ,
                          [MABRNC] ,
                          [MADPCD] ,
                          [MAMABN] ,
                          [MAMAA1] ,
                          [MAMAA2] ,
                          [MAMAA3] ,
                          [MACYOR] ,
                          [MAMAC1] ,
                          [MAMAT1] ,
                          [MASRPC] ,
                          [MABLCD] ,
                          [MAMARQ] ,
                          [MAMA1W] ,
                          [MAMA1V] ,
                          [MAMA2W] ,
                          [MAMA2V] ,
                          [MAMA3W] ,
                          [MAMA3V] ,
                          [MAPCFG] ,
                          [MACNCD] ,
                          [MADTLU] ,
                          [MAMALU] ,
                          [MAMAP1] ,
                          [MAMAP2] ,
                          [MAMAP3] ,
                          [MAMAP4] ,
                          [MAMAS1] ,
                          [MAMAS2] ,
                          [MAMAS3] ,
                          [MAMAS4] ,
                          [MAMAIO] ,
                          [MAMASK] ,
                          [MAMAAU] ,
                          [MAMAST] ,
                          [MAMARW] ,
                          [MAMAPR] ,
                          [MAMACT] ,
                          [MAMANR] ,
                          [MAMARM] ,
                          [MAMARS] ,
                          [MALMNO] ,
                          [MALMSQ] ,
                          [MAMAEO] ,
                          [MSTR_MAPORF]
                        )
                        SELECT  [MAMANU] ,
                                [MAMASE] ,
                                [MAMATI] ,
                                [MAMADS] ,
                                [MAMADE] ,
                                [MAMAMT] ,
                                [MASSCD] ,
                                [MAMAPC] ,
                                [MAMAPS] ,
                                [MAMAI1] ,
                                [MAMAI2] ,
                                [MAMANG] ,
                                [MAICDT] ,
                                [MAUWYR] ,
                                [MAOGIC] ,
                                [MAEKDT] ,
                                [MAMAWD] ,
                                [MAINTM] ,
                                [MAEXTM] ,
                                [MAPORF] ,
                                [MAMASN] ,
                                [MAMJCD] ,
                                [MAMNCD] ,
                                [MAMAIT] ,
                                [MAPNSN] ,
                                [MABRNC] ,
                                [MADPCD] ,
                                [MAMABN] ,
                                [MAMAA1] ,
                                [MAMAA2] ,
                                [MAMAA3] ,
                                [MACYOR] ,
                                [MAMAC1] ,
                                [MAMAT1] ,
                                [MASRPC] ,
                                [MABLCD] ,
                                [MAMARQ] ,
                                [MAMA1W] ,
                                [MAMA1V] ,
                                [MAMA2W] ,
                                [MAMA2V] ,
                                [MAMA3W] ,
                                [MAMA3V] ,
                                [MAPCFG] ,
                                [MACNCD] ,
                                [MADTLU] ,
                                [MAMALU] ,
                                [MAMAP1] ,
                                [MAMAP2] ,
                                [MAMAP3] ,
                                [MAMAP4] ,
                                [MAMAS1] ,
                                [MAMAS2] ,
                                [MAMAS3] ,
                                [MAMAS4] ,
                                [MAMAIO] ,
                                [MAMASK] ,
                                [MAMAAU] ,
                                [MAMAST] ,
                                [MAMARW] ,
                                [MAMAPR] ,
                                [MAMACT] ,
                                [MAMANR] ,
                                [MAMARM] ,
                                [MAMARS] ,
                                [MALMNO] ,
                                [MALMSQ] ,
                                [MAMAEO] ,
                                [MSTR_MAPORF]
                        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        WHERE   zuma.MAMAPC IN ( 'CASGPM' );

-- Step 2 - update children with master policy details 
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MSTR_MAPORF = LTRIM(RTRIM(MP.MAPORF))
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master child
                        INNER JOIN [SRC_GENIUS_DB].[dbo].EDW_MasterPolicies MP ON child.[MALMNO]
                                                              + child.[MALMSQ] = MP.MAMANU
                                                              + MP.MAMASE
                WHERE   child.MAMAPC IN ( 'CASGPC', 'CASGPO', 'CASGPE' );

-- Step 3 - delete master policies from source
                DELETE  FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master
                WHERE   MAMAPC = 'CASGPM';


-- *** Delete old TIRS Products from tables
-- *** U/W Files

                DELETE  FROM SRC_GENIUS_DB.dbo.ZPKPDF00_Product
                WHERE   KPPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                WHERE   MEPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR MEMANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master
                WHERE   MAMAPC IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR MAMANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUSKDF00_Section
                WHERE   ( SKSEPD IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                      'RISUR', 'AWARP', 'AWARX' ) )
                        OR ( SKMANU = '506953' );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                WHERE   ENPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR ENMANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                WHERE   CEPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR CEMANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment
                WHERE   RIMANU NOT IN (
                        SELECT DISTINCT
                                MEMANU
                        FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup
                WHERE   GSPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR GSMANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUGPDF00_ParticipationGroupVers
                WHERE   GPGSGN NOT IN (
                        SELECT DISTINCT
                                GSGSGN
                        FROM    SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUSPDF00_Participation
                WHERE   SPGSGN NOT IN (
                        SELECT DISTINCT
                                GSGSGN
                        FROM    SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup );

-- *** Stats Files
                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                WHERE   E0PRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR E0MANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
                WHERE   E2PRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR E2MANU = '506953';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                WHERE   E5PRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' )
                        OR E5MANU = '506953';

-- Added on May162006 by Mehul Shah since Productcode is left blank in many cases
                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                WHERE   ( E5MANU <> ''
                          AND E5MANU + E5MASE NOT IN (
                          SELECT    MEMANU + MEMASE
                          FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement )
                        );  


                DELETE  FROM SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount
                WHERE   ( M4MINB NOT IN (
                          SELECT    E5MINB
                          FROM      SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ) );

-- Added on May162006 by Mehul Shah  since Kalido Date is loaded till 2020
/* Added on May292010 by Jerry Fernandez to fix issue with Transaction Date in 
				EDW_PREPROD.dbo.LOOKUP_GENIUS_BANK_TRANSACTIONS
				
				
                UPDATE  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                SET     E5FGTD = '1201212'
                WHERE   SUBSTRING(CONVERT(VARCHAR(9), E5FGTD), 2, 2) >= 20;
				*/

-- Added on May302006 by Mehul Shah for Coverage dates (Bound date)
/* Added on May292010 by Jerry Fernandez to fix issue with Transaction Date in 
                UPDATE  SRC_GENIUS_DB.dbo.ZUMZDF00
                SET     MZEDD2 = '1201212'
                WHERE   SUBSTRING(CONVERT(VARCHAR(9), MZEDD2), 2, 2) >= 20
                        AND LEN(MZEDD2) = 7;

		*/
                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount
                WHERE   E3E0CD NOT IN (
                        SELECT  E0E0CD
                        FROM    SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader );

-- *** AccountedToDate Errors
                UPDATE  SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC
                SET     E1E1D2 = E1E1D1
                WHERE   ( E1E1D2 = 0 );

--------------- Claims Cleanup ----------------------------------------------------

                DELETE  FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                WHERE   FAK701 IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection
                WHERE   FBK910 IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ',
                                    'RISUR', 'AWARP', 'AWARX' );


                DELETE  FROM SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader
                WHERE   G0FANO NOT IN (
                        SELECT  FAFANO
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster );


                DELETE  FROM SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
                WHERE   G3FANO NOT IN (
                        SELECT  FAFANO
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZKS1DF00_ClaimFinaliseReopenLog
                WHERE   S1FANO NOT IN (
                        SELECT  FAFANO
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster );


                DELETE  FROM SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries
                WHERE   T7FANO NOT IN (
                        SELECT  FAFANO
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster );

-- clean up company cdetails table
                DELETE  FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                WHERE   NCNACD = 'AACH0001'
                        AND NCEDSQ = '0';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                WHERE   NCNACD = 'AETN0002'
                        AND NCEDSQ = '0';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                WHERE   NCNACD = 'GLEN0001'
                        AND NCEDSQ = '0';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                WHERE   NCNACD = 'MILL0004'
                        AND NCNQSQ = '001';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                SET     NCNQSQ = '001'
                WHERE   NCNACD = 'MILL0004'
                        AND NCNQSQ = '002';


                DELETE  FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                WHERE   NCNACD = 'OXYG0001'
                        AND NCNQSQ = '001';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                SET     NCNQSQ = '001'
                WHERE   NCNACD = 'OXYG0001'
                        AND NCNQSQ = '002';

                DELETE  FROM SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                WHERE   NCNACD = 'SIST0002'
                        AND NCNQSQ = '001';

                UPDATE  SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                SET     NCNQSQ = '001'
                WHERE   NCNACD = 'SIST0002'
                        AND NCNQSQ = '002';




-- earnings fix on one policy U002950989/001 which has ceded premiums earning out until 2025 (incorrectly)

                UPDATE  SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC
                SET     E1E1D2 = '1050825'
                WHERE   E1E0CD = '223013';

/*
  THIS CODE MOVED TO EDW_Staging.genius.usp_load_TDS_Financials AS PART OF THE EDW2 GENIUS INTEGRATION
  RMG 02/09/2021

                UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
                SET     ACCOUNTED_TO_DAY = 'K24384'
                WHERE   ( STATSHEADERSEQ = '223013' );

                UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
                SET     ACCOUNTED_TO_DAY__OID = 'K24384'
                WHERE   ( STATSHEADERSEQ = '223013' );
*/

-- July 2nd
-- Tom Quinn
-- fix ceded transaction for U002950989/001 (Crowe)
-- ceded premium accounted to date being 2025 - should be 2005
                UPDATE  SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC
                SET     E1E1D2 = '1050825'
                WHERE   E1E0CD = '223013';

-- June 29 2008
-- Tom Quinn
-- US Brokerage/Specialty changes

                INSERT  INTO EDW_Staging.dbo._US_Brokerage_Specialty
                        SELECT     DISTINCT
                                LTRIM(RTRIM(ZUMA.MEPORF)) AS PolicyNumber ,
                                LTRIM(RTRIM(ZUMA.MEMANU))
                                + LTRIM(RTRIM(ZUMA.MEMASE)) AS PolicyCode ,
                                LTRIM(RTRIM(ZUMA.MEICDT)) AS InceptionDate ,
                                LTRIM(RTRIM(ZUMA.MEMABN)) AS Branch ,
                                LTRIM(RTRIM(ZUMA.MECNCD)) AS Insurer ,
                                CASE WHEN LEFT(ZUMA.MEPRCO, 1) = 'P'
                                     THEN LTRIM(RTRIM(ZUSF.SFC2CD))
                                     ELSE LTRIM(RTRIM(ZUMA.MEMAC1))
                                END AS LOB ,
                                CASE WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWAE', 'AWAR', 'AWAS', 'AWSP',
                                          'AWOZ', 'AWTC', 'AWLL', 'AWAL',
                                          'AWLB' ) THEN 'I' 
	-- Trade Credit from US 
                                     WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN ( 'C9' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'NEWYORKA', 'NEWYORSB', 'NEWYORKN' )
                                     THEN 'B'
	-- Miami Branch Code
                                     WHEN LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'MIAMIAB', 'MIAMIDB', 'MIAMINB' )
                                     THEN 'B'
                                     WHEN LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'MIAMIAI', 'MIAMIDI', 'MIAMINI' )
                                     THEN 'I'	

	-- Bermuda Reorg Code
                                     WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWAC' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'BERMUDA' )
                                          AND LTRIM(RTRIM(ZUMA.MEMAC1)) NOT IN (
                                          'C9', 'AVGA', 'AVAL', 'AVAS' )
                                     THEN 'B'
                                     WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWAC' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'BERMUDA' )
                                          AND LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                          'C9', 'AVGA', 'AVAL', 'AVAS' )
                                     THEN 'I'
                                     WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWAC' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) NOT IN (
                                          'BERMUDA' ) THEN 'I'
                                     WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWSW' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'SWSBDA' )
                                          AND LTRIM(RTRIM(ZUMA.MEMAC1)) NOT IN (
                                          'C9', 'AVGA', 'AVAL', 'AVAS' )
                                     THEN 'B'
                                     WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWSW' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'SWSBDA' )
                                          AND LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                          'C9', 'AVGA', 'AVAL', 'AVAS' )
                                     THEN 'I'
                                     WHEN LTRIM(RTRIM(ZUMA.MECNCD)) IN (
                                          'AWSW' )
                                          AND LTRIM(RTRIM(ZUMA.MEMABN)) NOT IN (
                                          'SWSBDA' ) THEN 'I'
                                     WHEN LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                          'BERMUDA' )
                                          AND LTRIM(RTRIM(ZUMA.MECNCD)) = ''
                                     THEN 'B' 

	-- Property policies
                                     WHEN LEFT(ZUMA.MEPRCO, 1) = 'P'
                                     THEN -- property
                                          CASE WHEN LTRIM(RTRIM(ZUSF.SFC2CD)) IN (
                                                    'P1CH', 'P1LX' ) THEN 'X'
                                               WHEN LTRIM(RTRIM(ZUSF.SFC2CD)) IN (
                                                    'TRSM', 'INT', 'ENER',
                                                    'FENG', 'FGP', 'FIGP',
                                                    'GEN' )
                                                    AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                                    'BOSTONA', 'BOSTONN',
                                                    'CHICAGAS', 'CHICAGNS',
                                                    'NEWYORAS', 'NEWYORNS' )
                                               THEN 'S'
                                               WHEN LTRIM(RTRIM(ZUSF.SFC2CD)) IN (
                                                    'TRSM', 'INT', 'ENER',
                                                    'FENG', 'FGP', 'FIGP',
                                                    'GEN' )
                                                    AND LEFT(LTRIM(RTRIM(ZUMA.MEMABN)),
                                                             3) IN ( 'CHI',
                                                              'NEW', 'SAN',
                                                              'ATL', 'BOS' )
                                               THEN 'B'
                                               WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'P1' )
                                                    AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                                    'BOSTONA', 'BOSTONN',
                                                    'CHICAGAS', 'CHICAGNS',
                                                    'NEWYORAS', 'NEWYORNS',
                                                    'SOCALAS', 'SOCALNS',
                                                    'FARMAS', 'FARMNS' )
                                               THEN 'S'
                                               WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'P1' )
                                                    AND LEFT(LTRIM(RTRIM(ZUMA.MEMABN)),
                                                             3) IN ( 'CHI',
                                                              'NEW', 'SAN',
                                                              'ATL', 'BOS',
                                                              'SOC', 'FAR' )
                                               THEN 'B'
                                               ELSE 'I'
                                          END
                                     WHEN LEFT(ZUMA.MEPRCO, 1) = 'R'
                                     THEN -- reinsurance
                                          'R'
                                     WHEN LEFT(ZUMA.MEPRCO, 1) = 'C'
                                     THEN -- casualty
                                          CASE WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'C1LX', 'C2LX', 'C3LX',
                                                    'CASCHUB', 'CHUB',
                                                    'CHUBBA', 'CHUBB', 'CINA' )
                                               THEN 'X'
                                               WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'C3' ) THEN 'B'
                                               WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'C5' ) THEN 'S'
                                               WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'C1', 'C2' )
                                                    AND LTRIM(RTRIM(ZUMA.MEMABN)) IN (
                                                    'BOSTONA', 'BOSTONN',
                                                    'CHICAGAS', 'CHICAGNS',
                                                    'NEWYORAS', 'NEWYORNS',
                                                    'SOCALAS', 'SOCALNS',
                                                    'FARMAS', 'FARMNS' )
                                               THEN 'S'
                                               WHEN LTRIM(RTRIM(ZUMA.MEMAC1)) IN (
                                                    'C1', 'C2' )
                                                    AND LEFT(LTRIM(RTRIM(ZUMA.MEMABN)),
                                                             3) IN ( 'CHI',
                                                              'NEW', 'SAN',
                                                              'ATL', 'BOS',
                                                              'SOC', 'FAR' )
                                               THEN 'B'
                                               ELSE 'I'
                                          END
                                END AS USBusinessFlag ,
                                'XXXXXXXXXXXXXXXXXXXXXXX' AS USBusinessType ,
                                SUNBranch ,
                                ISNULL(SUNInsurer, 'AWAC') AS SUNINsurer ,
                                'ALL' AS USBusinessRule
                        FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUMA
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ZUSF ON ZUMA.MEMANU = ZUSF.SFMANU
                                                              AND ZUMA.MEMASE = ZUSF.SFMASE
                                LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings bmap ON ZUMA.MEMABN = bmap.Branch;



                UPDATE  EDW_Staging.dbo._US_Brokerage_Specialty
                SET     USBusinessType = CASE WHEN USBusinessFlag = 'R'
                                              THEN 'Reinsurance'
                                              WHEN USBusinessFlag = 'I'
                                              THEN 'International'
                                              WHEN USBusinessFlag = 'X'
                                              THEN 'Runoff'
                                              WHEN USBusinessFlag = 'B'
                                              THEN 'Brokerage'
                                              WHEN USBusinessFlag = 'S'
                                              THEN 'Specialty'
                                              ELSE 'Uncoded'
                                         END;

                UPDATE  EDW_Staging.dbo._US_Brokerage_Specialty
                SET     USBusinessType = 'Runoff' ,
                        USBusinessFlag = 'X'
                WHERE   PolicyNumber IN ( 'U001154817/001' );

-- C9 Fix for Reorg
                UPDATE  EDW_Staging.dbo._US_Brokerage_Specialty
                SET     USBusinessType = 'International' ,
                        USBusinessFlag = 'I'
                WHERE   PolicyNumber IN ( 'SC0079210/001A' );

                UPDATE  EDW_Staging.dbo._US_Brokerage_Specialty
                SET     USBusinessType = 'Brokerage' ,
                        USBusinessFlag = 'B'
                WHERE   PolicyNumber IN ( 'C009867/001', 'C009866/001',
                                          'C008136/001', 'C008177/001',
                                          'C008290/001', 'C008252/001',
                                          'C008348/001', 'C008527/001',
                                          'C008822/001', 'C008873/001',
                                          'C008826/001', 'C008932/001',
                                          'C008983/001', 'C009067/001',
                                          'C009071/001', 'C009106/001',
                                          'C009102/001', 'C006940/003',
                                          'C009221/001', 'C009219/003',
                                          'C007198/002', 'C009311/001',
                                          'C009342/001', 'C009455/001',
                                          'C009698/001', 'C009697/001',
                                          'C009679/001', 'C009802/001',
                                          'C009801/001', 'C007826/002' );

                UPDATE  bso
                SET     USBusinessFlag = 'X' ,
                        USBusinessType = 'Runoff'
                FROM    EDW_Staging.dbo._us_runoff_policies bsr
                        INNER JOIN EDW_Staging.dbo._US_Brokerage_Specialty bso ON bso.PolicyNumber = bsr.plcy_nbr COLLATE DATABASE_DEFAULT
                                                              AND bso.USBusinessFlag <> US_BUSINESS_TYPE_FLAG COLLATE DATABASE_DEFAULT;


-- June-27-2008 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
-- Tom Quinn
-- added code to change "special case" policy C009837/001
-- so the accounted from date for earnings purposes 
-- would change from 01-Jun-2008 to 01-Jun-2009
-- audit numbers 1021538 and 1021541
--  ZSE1.E1E1D1
                UPDATE  SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC
                SET     E1E1D1 = 1090601
                WHERE   ( E1E0CD = 268434 )
                        OR ( E1E0CD = 268435 );

-- Remove old additional details records from ZNN8
-- Tom Quinn 22-JUN-2008


-- grab dupes based upon max start date 
                INSERT  INTO EDW_Staging.dbo.map_znn8_dupes
                        SELECT  COUNT(*) AS COUNTER ,
                                N8NACD AS N8NACD ,
                                MAX(N8AT02) AS N8AT02 ,
                                N8NUCD AS N8NUCD
                        FROM    SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails znn8
                        GROUP BY N8NACD ,
                                N8NUCD
                        HAVING  ( COUNT(*) > 1 );

/*-- update the dupes with anything less than the start date
update
src_genius_db.dbo.ZNN8DF00_AdditionalDetails 
set n8nacd='DELETE'
FROM         src_genius_db.dbo.ZNN8DF00_AdditionalDetails znn8 INNER JOIN
                      EDW_Staging.dbo.map_znn8_dupes ON znn8.N8NACD = EDW_Staging.dbo.map_znn8_dupes.N8NACD AND 
                      znn8.N8NUCD = EDW_Staging.dbo.map_znn8_dupes.N8NUCD AND 
                      znn8.N8AT02 <> EDW_Staging.dbo.map_znn8_dupes.N8AT02

-- delete those dupes
delete from 
src_genius_db.dbo.ZNN8DF00_AdditionalDetails 
where n8nacd='DELETE'
*/
-- delete those dupes
                DELETE  FROM SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
                FROM    SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails znn8
                        INNER JOIN EDW_Staging.dbo.map_znn8_dupes ON znn8.N8NACD = EDW_Staging.dbo.map_znn8_dupes.N8NACD
                                                              AND znn8.N8NUCD = EDW_Staging.dbo.map_znn8_dupes.N8NUCD
                                                              AND znn8.N8AT02 <> EDW_Staging.dbo.map_znn8_dupes.N8AT02;


-- 07 FEB 2007

/* Set bermuda policy C000470/006 to have HQ and risk location states of MICHIGAN
after it was moved to US insurer
*/
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMAA1 = 'NAMER' ,
                        MAMAA2 = 'USA' ,
                        MAMAA3 = 'MI'
                WHERE   MAPORF IN ( 'C000470/006' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMAA1 = 'NAMER' ,
                        MEMAA2 = 'USA' ,
                        MEMAA3 = 'MI'
                WHERE   MEPORF IN ( 'C000470/006' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                SET     SFA3CD = 'MI'
                FROM    SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ON ZUSFDF00_SectionDetail.SFMANU = ZUMEDF00_MasterEndorsement.MEMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail.SFMASE = ZUMEDF00_MasterEndorsement.MEMASE
                WHERE   ( ZUMEDF00_MasterEndorsement.MEPORF IN ( 'C000470/006' ) );

                UPDATE  SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                SET     ENA3CD = 'MI'
                FROM    SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ON ZUENDF00_SectionDetEndorsement.ENMANU = ZUMEDF00_MasterEndorsement.MEMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMASE = ZUMEDF00_MasterEndorsement.MEMASE
                WHERE   ( ZUMEDF00_MasterEndorsement.MEPORF IN ( 'C000470/006' ) );

-- set policy to be 171 rather than 194
-- C008636/001 needs to be 171 or 45418220 
/*
Karen, as per our discussion the captioned policy is written as an auto policy for NY AWAC.  We will manually move this policy out of 194 and code into 171.

Tom, can you also change this in EDW?  We should have no premiums for NY auto in AWAC US.  The premium total is 5,950.00 and earned premium is 357.65.

*/
                UPDATE  SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
                SET     E2CVN3 = '171'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ON SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = ZSE2DF00_StatisticsSection.E2MANU
                                                              AND SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = ZSE2DF00_StatisticsSection.E2MASE
                WHERE   ( SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAPORF = 'C008636/001' );



-- 05-Feb-2008
/* Set 3 US Policies which are Occurrence Reported to Be Occurence OCC
Policies are  ('C007655/002', 'C008617/001', 'U003262722/002')
*/
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'OCC'
                WHERE   MAPORF IN ( 'C007655/002', 'C008617/001',
                                    'U003262722/002' )
                        AND MAMNCD = 'OCR';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'OCC'
                WHERE   MEPORF IN ( 'C007655/002', 'C008617/001',
                                    'U003262722/002' )
                        AND MEMNCD = 'OCR';


-- see bottom of file for us branch fixes on 09-Sep-2007
-- Tom Quinn 09-Sep-2007
-- WO 16452
-- revise two policies so their policy coverage type is correct
/*
C000004 currently shows Policy Type = Occurrence. It should be Occurrence Reported OCR
C000950 currently shows Policy Type = Occurrence. It should be Claims Made CM

select * from src_genius_db.dbo.ZUMADF00_Master ZUMA
inner join ZHMNDF00_MasterMinorType ZHMN on ZUMA.MAMNCD = ZHMN.MNMNCD
where maporf in ( 'C000004' , 'C000950' )
*/

-- Added November 22, 2007 for deleted ZUCO section detail
                DELETE  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                WHERE   E5MANU = '529812'
                        AND E5MASE = '001'
                        AND E5SDSQ = '002';
-- ENDS



                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'OCR'
                WHERE   MAPORF IN ( 'C000004' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAPORF IN ( 'C000950' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'OCR'
                WHERE   MEPORF IN ( 'C000004' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEPORF IN ( 'C000950' );

-- ****** WO16452 ENDS

-- Added November 22 2007 - US Casualty Conversion Policies should be CM not Occurrence
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '015996'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010326'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '014631'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '014632'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '015463'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010328'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010329'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010330'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010331'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '015806'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '015502'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '015428'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '016004'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '016005'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '016006'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010336'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010264'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010888'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010889'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010336'
                        AND MAMASE = '002';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010266'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010890'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010891'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010267'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010268'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010269'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010270'
                        AND MAMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMNCD = 'CM'
                WHERE   MAMANU = '010892'
                        AND MAMASE = '001';
-- now ZUME
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '015996'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010326'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '014631'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '014632'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '015463'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010328'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010329'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010330'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010331'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '015806'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '015502'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '015428'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '016004'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '016005'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '016006'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010336'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010264'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010888'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010889'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010336'
                        AND MEMASE = '002';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010266'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010890'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010891'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010267'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010268'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010269'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010270'
                        AND MEMASE = '001';
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMNCD = 'CM'
                WHERE   MEMANU = '010892'
                        AND MEMASE = '001';


-- ENDS - US Casualty Conversion Policies should be CM not Occurrence


-- delete US Duplicate Claims from Source
                DELETE  FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                WHERE   FAFANO IN (
                        SELECT  FANO
                        FROM    EDW_Staging.dbo.MAP_US_CLM_DUPLICATE_MASTER );

                DELETE  FROM SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection
                WHERE   FBFANO IN (
                        SELECT  FANO
                        FROM    EDW_Staging.dbo.MAP_US_CLM_DUPLICATE_MASTER );


-- Update ZSE1 to Fix US conversion records where the Accounted To Date is 0, as this affects earnings calculations
-- Created on: 09-Mar-2007
-- Created by: Tom Quinn
                UPDATE  SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC
                SET     E1E1D2 = ZUME.MEEKDT
                FROM    SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0 ON ZSE1.E1E0CD = ZSE0.E0E0CD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME ON ZSE0.E0MANU = ZUME.MEMANU
                                                              AND ZSE0.E0MASE = ZUME.MEMASE
                                                              AND ZSE0.E0MAEO = ZUME.MEEDNO
                WHERE   ( ZSE1.E1E1D2 = 0 );

-- Update ZSE4 to Fix US conversion records where the RI Section is blank
-- Reason - as this affects attaching transactions at the correct level
-- Created on: 09-Mar-2007
-- Created by: Tom Quinn
                UPDATE  SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI
                SET     E4RISS = ZUSK.SKRKRS
                FROM    SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK ON ZSE4.E4RIMN = ZUSK.SKMANU
                                                              AND ZSE4.E4RIMS = ZUSK.SKMASE
                WHERE   ( ZSE4.E4RISS = '' );



-- US Property Fix
                UPDATE  S2
                SET     S2.ENC2CD = S1.ENC2CD
                FROM    ( SELECT    *
                          FROM      SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                          WHERE     ENSFMT = 'POL'
                        ) S1
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement S2 ON S1.ENMANU = S2.ENMANU
                                                              AND S1.ENMASE = S2.ENMASE
                WHERE   S2.ENC2CD = '';




                UPDATE  S2a
                SET     S2a.SFC2CD = S1a.SFC2CD
                FROM    ( SELECT    *
                          FROM      SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                          WHERE     SFSFMT = 'POL'
                        ) S1a
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail S2a ON S1a.SFMANU = S2a.SFMANU
                                                              AND S1a.SFMASE = S2a.SFMASE
                WHERE   S2a.SFC2CD = '';

-- Update US Property LOB Code
                UPDATE  S2
                SET     S2.ENC2CD = S1.ENC2CD
                FROM    ( SELECT    *
                          FROM      SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                          WHERE     ENSFMT = 'POL'
                        ) S1
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement S2 ON S1.ENMANU = S2.ENMANU
                                                              AND S1.ENMASE = S2.ENMASE
                WHERE   S2.ENC2CD = '';



-- update bad coverage endorsement end date 25-Jan-2007
                UPDATE  SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                SET     CEENDT = '1060901'
                WHERE   CEMANU = '516984'
                        AND CEMASE = '001'
                        AND CERKRS = '03'
                        AND CESDSQ = '001'
                        AND CECVSQ = '007'
                        AND CEEDNO = '000'
                        AND CECTCO = 'TIV';

-- catch any others
                UPDATE  SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                SET     CEENDT = '1'
                        + CONVERT(VARCHAR(2), RIGHT(YEAR(GETDATE()), 2))
                        + CASE WHEN LEN(MONTH(GETDATE())) < 2
                               THEN '0' + CONVERT(VARCHAR(2), MONTH(GETDATE()))
                               ELSE CONVERT(VARCHAR(2), MONTH(GETDATE()))
                          END + CASE WHEN LEN(DAY(GETDATE())) < 2
                                     THEN '0'
                                          + CONVERT(VARCHAR(2), DAY(GETDATE()))
                                     ELSE CONVERT(VARCHAR(2), DAY(GETDATE()))
                                END
                WHERE   CEENDT = 0;

-- UPDATE Bad Claims Data
                UPDATE  SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                SET     FAFALS = FAFADU
                WHERE   FAFALS = '0';

                UPDATE  SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                SET     FAFADU = FAFALS
                WHERE   FAFADU = '0';


                UPDATE  SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                SET     FAFADT = FAFADL
                WHERE   FAFADT = '0';

-- Tom Quinn 09-Sep-2007
-- US Branch fix
-- fix 340 policies and associated transactions (zse0) so the branch is correct

-- ZUMA

                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U000232438/001' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U000415583/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U000415584/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U000438246/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179747/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001179748/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001179748/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179894/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001179895/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001179895/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001179896/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001179896/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179897/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179915/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001179916/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001179918/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179920/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179956/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179958/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U001179958/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179970/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179971/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001179972/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179976/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179978/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001179979/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180287/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001180288/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180428/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180429/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001180430/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180431/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180886/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180891/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180892/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180894/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001180927/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001180957/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001181182/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001181183/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001181184/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001181190/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U001181190/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001181196/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001181198/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001181216/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001181217/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001181218/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001181219/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001181233/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001181233/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001181234/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001895803/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001907934/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001910497/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001910498/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001910499/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001911912/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001911913/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001911914/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001911976/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001911977/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U001911978/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001912283/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001912286/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001912455/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001915972/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001915973/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001917899/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001930300/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001930301/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001930302/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001930303/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U001938568/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001943610/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001945679/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001971076/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001971078/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U001973698/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001973701/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001975381/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001975382/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U001975704/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001975705/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U001975705/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U001977955/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001977956/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001977957/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U001977979/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U002154116/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U002154831/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U003255055/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U003255063/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U003257963/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U003258108/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U003258231/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U003258263/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U003258469/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U003258781/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U003259037/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162452/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U004162452/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U004162457/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162502/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U004162502/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162504/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U004162509/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U004162532/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162535/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U004162535/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U004162615/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162618/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162642/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U004162642/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U004162649/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U004162649/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162792/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U004162794/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005086805/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005769766/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005769767/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005769768/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005769769/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005800561/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005800562/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005800563/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005800564/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005805782/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005805783/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005805784/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005805785/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005805826/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005805826/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005805829/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005806802/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005806803/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005806804/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005810997/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005810998/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005810999/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005811000/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812305/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005812306/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812307/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812308/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812314/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005812315/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812316/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812317/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812349/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812350/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005812351/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812352/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812629/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812630/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005812631/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812632/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812926/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005812987/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005812997/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005820390/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005820392/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U005820393/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U005820394/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006148300/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006148508/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006148657/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006148658/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006148659/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006149476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006149477/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006149478/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006149479/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006149480/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006149486/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006177635/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006186457/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006186458/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006186599/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006186835/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006186838/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006188707/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006188708/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006214105/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006214109/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006223105/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006223105/002' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006223109/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006223725/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006224222/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006224223/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006224225/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006224226/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006224501/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006224502/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006224503/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006224504/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006224505/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006225106/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006225107/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293108/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293109/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293116/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293151/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006293154/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293172/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006293175/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006293181/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006293182/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293395/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293396/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006293404/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293492/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293493/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293494/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293530/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293605/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006293899/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006294251/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006294254/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294306/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006294308/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006294593/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294613/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006294741/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294747/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294748/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294749/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006294756/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294757/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006294759/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006683382/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006683383/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006683570/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006683571/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006683770/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006683900/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006683902/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006683905/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006683907/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006683932/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006684134/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006684217/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006684268/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U006684429/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006684432/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006684433/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANN'
                WHERE   ( MAPORF = 'U006684474/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006684497/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U006684498/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U006684504/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007169490/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007181427/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182962/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182963/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182964/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182965/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182992/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182993/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007182994/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007182995/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183300/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183301/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183302/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183303/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183305/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183306/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183307/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183308/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183356/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183357/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183358/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183359/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183398/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183399/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183400/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183401/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183477/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183478/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183479/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183676/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183677/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183679/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183730/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183731/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183732/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183733/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183770/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183771/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183772/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183773/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183865/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007183867/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007183868/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184009/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184010/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184011/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184012/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184100/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184101/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184102/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184103/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184124/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184125/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184126/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184224/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184225/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184226/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007184227/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184326/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184327/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184328/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184329/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184475/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184477/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184478/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184538/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184539/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184540/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007184543/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184544/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007184545/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184546/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007184559/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184560/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184561/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007184678/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007184680/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007192962/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007567167/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007567167/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGON'
                WHERE   ( MAPORF = 'U007567192/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U007567211/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007567212/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'SANFRANA'
                WHERE   ( MAPORF = 'U007567213/001' );

-- ZUME

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U000415583/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U000438246/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179747/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179894/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179897/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179915/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179920/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179956/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179958/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179970/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179971/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179976/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179978/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001179979/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180287/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180428/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180429/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180431/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180886/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180891/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180892/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180894/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001180957/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001181184/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001181190/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001181196/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001181198/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001181216/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001181234/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001895803/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001907934/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001910497/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001910498/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001910499/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001911912/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001911913/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001911914/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001911976/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001911977/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001912283/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001912286/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001915972/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001917899/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001943610/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001945679/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001971076/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001971078/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001973701/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001975381/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001975382/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001975705/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001977956/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001977957/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U001977979/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U002154831/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U003257963/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U003258108/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U003258263/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U003258469/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162452/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162502/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162504/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162535/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162618/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162642/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162792/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U004162794/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006177635/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006186457/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006186458/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006186835/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006188707/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006188708/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006214105/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006214109/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006224225/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006224226/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006224501/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006224502/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006224504/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293108/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293109/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293116/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293151/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293172/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293395/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293396/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293492/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293493/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293494/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293530/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293605/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006293899/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294306/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294613/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294747/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294748/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294749/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294757/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006294759/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006683382/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006683383/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006683570/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006683571/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006683905/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006683907/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006684217/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006684432/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006684433/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006684497/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U006684504/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007169490/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182962/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182963/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182964/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182965/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182992/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182993/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007182995/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183300/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183301/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183302/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183303/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183305/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183307/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183356/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183357/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183358/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183359/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183399/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183400/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183477/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183478/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183676/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183679/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183733/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183770/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183771/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183772/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183773/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183865/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007183868/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184009/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184010/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184011/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184012/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184100/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184101/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184102/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184103/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184124/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184125/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184126/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184224/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184225/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184226/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184326/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184327/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184328/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184329/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184475/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184477/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184478/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184538/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184539/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184540/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184544/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184546/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184560/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184561/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007184680/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007192962/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007567167/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007567212/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U001179958/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U001181190/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U001911978/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U001938568/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U001973698/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U001975705/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U003258231/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U004162452/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U004162502/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U004162535/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U004162642/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006223105/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006223105/002' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006223109/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006224503/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006224505/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006294741/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006683932/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U006684429/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007181427/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007182994/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183306/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183308/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183398/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183401/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183479/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183677/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183730/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183731/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183732/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007183867/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007184227/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007184543/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007184545/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007184559/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007184678/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007567167/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGON'
                WHERE   ( MEPORF = 'U007567192/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001179748/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001179895/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001179896/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001179918/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001179972/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001180288/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001180430/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001181217/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001181218/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001181219/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001181233/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001912455/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001915973/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U001975704/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U003255055/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U004162457/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U004162649/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005086805/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005769766/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005769767/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005769768/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005800561/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005800562/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005800564/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005805782/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005805784/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005805785/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005805826/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005805829/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005806802/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005806803/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005806804/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005810997/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005810998/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005810999/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812305/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812307/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812308/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812314/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812316/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812317/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812349/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812350/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812352/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812629/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812630/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812632/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812926/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005812997/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005820390/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005820392/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U005820394/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006149476/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006149486/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006186599/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006186838/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006293154/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006294756/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006683900/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U006684498/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U007567211/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANA'
                WHERE   ( MEPORF = 'U007567213/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U000232438/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U000415584/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001179748/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001179895/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001179896/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001179916/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001180927/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001181182/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001181183/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001181233/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001930300/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001930301/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001930302/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001930303/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U001977955/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U002154116/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U003255063/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U003258781/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U003259037/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U004162509/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U004162532/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U004162615/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U004162649/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005769769/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005800563/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005805783/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005805826/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005811000/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005812306/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005812315/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005812351/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005812631/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005812987/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U005820393/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006148300/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006148508/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006148657/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006148658/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006148659/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006149477/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006149478/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006149479/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006149480/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006223725/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006224222/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006224223/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006225106/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006225107/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006293175/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006293181/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006293182/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006293404/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006294251/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006294254/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006294308/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006294593/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006683770/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006683902/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006684134/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006684268/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'SANFRANN'
                WHERE   ( MEPORF = 'U006684474/001' );

-- ZSE0


                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010536'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010618'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010951'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010968'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010973'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010974'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010979'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010984'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010987'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010989'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010990'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010993'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010995'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '010996'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011002'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011006'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011007'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011009'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011014'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011019'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011020'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011022'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011030'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011043'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011045'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011050'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011053'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011054'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011061'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011833'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011850'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011857'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011858'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011859'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011862'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011863'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011864'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011865'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011866'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011868'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011871'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011877'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011882'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011891'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011902'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011904'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011906'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011910'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011912'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011913'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011918'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011928'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011929'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '011931'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '012120'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '012815'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '012820'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '012830'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '012842'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013659'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013670'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013673'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013683'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013695'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013698'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013707'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '013709'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014881'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014889'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014890'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014897'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014904'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014905'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014907'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014911'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014930'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014931'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014932'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014933'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014935'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014950'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014951'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014952'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014956'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014959'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014976'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014977'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014984'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014987'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014988'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014989'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014990'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '014999'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015005'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015014'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015023'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015031'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015032'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015033'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015035'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015037'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015286'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015287'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015295'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015296'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015307'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015309'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015338'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015363'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015364'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015373'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '015375'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016098'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016103'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016104'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016105'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016106'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016107'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016108'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016110'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016111'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016112'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016113'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016114'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016115'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016117'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016119'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016120'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016121'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016122'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016124'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016125'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016127'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016128'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016129'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016131'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016134'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016138'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016139'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016140'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016141'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016142'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016143'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016145'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016146'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016147'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016148'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016149'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016150'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016151'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016152'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016153'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016154'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016155'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016156'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016157'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016158'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016159'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016161'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016162'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016163'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016164'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016165'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016166'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016167'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016168'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016169'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016170'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016171'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016173'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016175'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016177'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016178'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016180'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016181'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '018268'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '018276'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '010986'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '011044'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '011867'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '011889'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '011907'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '011917'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '012824'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '013658'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '013669'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '013682'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '013697'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '014917'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '014917'
                          AND E0MASE = '002'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '014921'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '014934'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '014936'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '015026'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '015314'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '015361'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016102'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016109'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016116'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016118'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016123'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016126'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016130'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016132'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016135'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016136'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016137'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016144'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016160'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016172'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016174'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016176'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '016179'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '018267'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGON'
                WHERE   ( E0MANU = '018274'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '010953'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '010970'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '010972'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '010978'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '010991'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011003'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011008'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011055'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011056'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011057'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011060'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011874'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011878'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '011916'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '012808'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '013665'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '013706'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '013995'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014729'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014730'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014731'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014733'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014734'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014736'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014737'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014739'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014740'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014742'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014745'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014746'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014747'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014748'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014749'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014750'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014751'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014785'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014787'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014788'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014789'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014791'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014792'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014793'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014794'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014796'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014797'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014798'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014800'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014801'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014808'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014823'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014824'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014826'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014861'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014866'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014896'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014900'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '014958'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '015034'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '015304'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '015374'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '018275'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANA'
                WHERE   ( E0MANU = '018277'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '010212'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '010537'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '010952'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '010969'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '010971'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '010975'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011025'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011041'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011042'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011059'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011884'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011885'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011886'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011887'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '011927'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '012043'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '012810'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '012850'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '012861'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '013678'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '013679'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '013692'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '013705'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014732'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014735'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014738'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014741'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014752'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014786'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014790'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014795'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014799'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014807'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014825'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014849'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014854'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014858'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014859'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014860'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014862'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014863'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014864'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014865'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014926'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014927'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014928'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014938'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014939'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014962'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014963'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014964'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '014982'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015006'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015009'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015016'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015020'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015302'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015306'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015330'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015342'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'SANFRANN'
                WHERE   ( E0MANU = '015370'
                          AND E0MASE = '001'
                        );

-- RECODES 
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'NEWYORKA'
                WHERE   ( MAPORF = 'U001975705/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'NEWYORKN'
                WHERE   ( MAPORF = 'U001975705/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'NEWYORKA'
                WHERE   ( MAPORF = 'U006293172/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'NEWYORKA'
                WHERE   ( MAPORF = 'U006684497/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAMABN = 'CHICAGOA'
                WHERE   ( MAPORF = 'U007192962/001' );

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'NEWYORKA'
                WHERE   ( MEPORF = 'U001975705/001A' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'NEWYORKN'
                WHERE   ( MEPORF = 'U001975705/001N' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'NEWYORKA'
                WHERE   ( MEPORF = 'U006293172/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'NEWYORKA'
                WHERE   ( MEPORF = 'U006684497/001' );
                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEMABN = 'CHICAGOA'
                WHERE   ( MEPORF = 'U007192962/001' );

                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'NEWYORKN'
                WHERE   ( E0MANU = '011917'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'NEWYORKA'
                WHERE   ( E0MANU = '011918'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'NEWYORKA'
                WHERE   ( E0MANU = '014959'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'NEWYORKA'
                WHERE   ( E0MANU = '015373'
                          AND E0MASE = '001'
                        );
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'CHICAGOA'
                WHERE   ( E0MANU = '016181'
                          AND E0MASE = '001'
                        );



--- ensure 3 "Bob Allen" Healthcare GL policies have ASLOB set to 171

                UPDATE  SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                SET     CECVN1 = '171'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ON SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement ON SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMANU = SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMASE = SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMASE
                                                              AND SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKRKRS = SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ON SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMANU = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMASE = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMASE
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENRKRS = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CERKRS
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENSDSQ = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CESDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ON SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMANU = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2MANU
                                                              AND SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMASE = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2MASE
                                                              AND SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CERKRS = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2RKRS
                                                              AND SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CESDSQ = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2SDSQ
                WHERE   ( SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAPORF IN (
                          'C007828/001', 'C007829/001', 'C008552/001' ) );


                UPDATE  SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
                SET     E2CVN3 = '171'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ON SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement ON SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMANU = SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKMASE = SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMASE
                                                              AND SRC_GENIUS_DB.dbo.ZUSKDF00_Section.SKRKRS = SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ON SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMANU = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMANU
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENMASE = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMASE
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENRKRS = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CERKRS
                                                              AND SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement.ENSDSQ = SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CESDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ON SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMANU = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2MANU
                                                              AND SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CEMASE = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2MASE
                                                              AND SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CERKRS = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2RKRS
                                                              AND SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement.CESDSQ = SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection.E2SDSQ
                WHERE   ( SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAPORF IN (
                          'C007828/001', 'C007829/001', 'C008552/001' ) );

/*

  THIS CODE MOVED TO EDW_Staging.genius.usp_load_TDS_Financials AS PART OF THE EDW2 GENIUS INTEGRATION
  RMG 02/09/2021

-- Bob Allen do update to 171 
                UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
                SET     TRANSACTION_ASLOB = '45418220'
                FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING tds
                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB att ON tds.TRANSACTION_ASLOB = att.BE_ID
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT map ON tds.DIRECT_MASTER_POLICY = map.BE_ID
                WHERE   att.END_DATE > GETDATE()
                        AND GETDATE() >= att.START_DATE
                        AND map.END_DATE > GETDATE()
                        AND GETDATE() >= map.START_DATE
--and plcy_nbr not like 'U%'
                        AND PLCY_NBR IN ( 'C007828/001', 'C007829/001',
                                          'C008552/001' );
*/

-- update zwe9
                UPDATE  SRC_GENIUS_DB.dbo.ZWE9DF00
                SET     E9EDDT_EDW = CONVERT(DATETIME, SUBSTRING(CONVERT(VARCHAR(7), E9EDDT),
                                                              4, 2) + '/'
                        + RIGHT(CONVERT(VARCHAR(7), E9EDDT), 2) + '/20'
                        + SUBSTRING(CONVERT(VARCHAR(7), E9EDDT), 2, 2)); 



-- 23 dec 2008
-- make sure erroneous entries are removed from stats tables
                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                WHERE   E0E0CD > 279209
                        AND E0E0CD < 279214; 

                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC
                WHERE   E1E0CD > 279209
                        AND E1E0CD < 279214; 

                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
                WHERE   E2E0CD > 279209
                        AND E2E0CD < 279214; 

                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount
                WHERE   E3E0CD > 279209
                        AND E3E0CD < 279214; 

                DELETE  FROM SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI
                WHERE   E4E0CD > 279209
                        AND E4E0CD < 279214;  

-- 31-Dec-2008
-- Fix for US policy with incorrect ASLOB
-- pol nbr C008552/002
-- WO nbr 32759
                UPDATE  SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection
                SET     E2CVN3 = '170'
                WHERE   E2MANU + E2MASE = '538988002';


                INSERT  INTO EDW_Staging.dbo.MAP_LOB
                        SELECT DISTINCT
                                RTRIM(LTRIM(MAPORF)) AS PolicyNumber ,
                                RTRIM(LTRIM(MAMANU)) + RTRIM(LTRIM(MAMASE)) AS PolicyCode ,
                                CASE WHEN LEFT(MAPORF, 2) = 'SP'
                                          AND RTRIM(LTRIM(SFC2CD)) = ''
                                     THEN 'INT'
                                     WHEN LEFT(MAPORF, 2) = 'SV'
                                          AND RTRIM(LTRIM(SFC2CD)) = ''
                                     THEN 'C5D'
                                     WHEN RTRIM(LTRIM(SFC2CD)) = ''
                                     THEN '-9999'
                                     ELSE RTRIM(LTRIM(SFC2CD))
                                END AS LOBCode ,
                                lk.POLICY_SUBPRODUCT ,
                                lk.REGION_SUBPRODUCT
                        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON zuma.MAMANU = zusf.SFMANU
                                                              AND zuma.MAMASE = zusf.SFMASE -- 100,146
                                INNER JOIN EDW_PREPROD.dbo.LOOKUP_SUBPRODUCT lk ON lk.LOB_CD COLLATE DATABASE_DEFAULT = CASE
                                                              WHEN LEFT(MAPORF,
                                                              2) = 'SP'
                                                              AND RTRIM(LTRIM(SFC2CD)) = ''
                                                              THEN 'INT'
                                                              WHEN LEFT(MAPORF,
                                                              2) = 'SV'
                                                              AND RTRIM(LTRIM(SFC2CD)) = ''
                                                              THEN 'C5D'
                                                              WHEN RTRIM(LTRIM(SFC2CD)) = ''
                                                              THEN '-9999'
                                                              ELSE RTRIM(LTRIM(SFC2CD))
                                                              END
                        WHERE   MAMAIT NOT IN ( 'T', 'F' ); 


-- production region fixes
                UPDATE  SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader
                SET     AQA3CD = 'TX'
                FROM    SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader znaq
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress znnz ON znnz.NZADCD = znaq.AQADCD
                WHERE   ( NZADFG = '1' )
                        AND NZNACD IN ( 'JOHN0006' -- should be TX
);

                UPDATE  SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader
                SET     AQA3CD = 'TX'
                FROM    SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader znaq
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress znnz ON znnz.NZADCD = znaq.AQADCD
                WHERE   ( NZADFG = '1' )
                        AND NZNACD IN ( 'BLAI0003' -- should be TX
);

-- Earnings fixes
-- tom quinn
-- jan 22nd 2009
---------------------------------- ****** BEGIN
-- UPDATES START HERE
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MASSCD = 'CL' ,
                        MAEKDT = '1090701'
                WHERE   MAPORF = 'C000470/007';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MESSCD = 'CL' ,
                        MEEKDT = '1090701'
                WHERE   MEPORF = 'C000470/007';

                UPDATE  EDW_Staging.dbo.MAP_POLICY_ZUMA
                SET     PolicyStatus = 'CL' ,
                        ExpiryDate = '07/01/2009'
                WHERE   PolicyNumber = 'C000470/007';

                UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                SET     PLCY_STAT_CD = 'CL' ,
                        PLCY_STAT_NAME = 'Booked' ,
                        PLCY_STAT = '7057556' ,
                        EXP__1 = '07/01/2009'
                WHERE   PLCY_NBR = 'C000470/007';

-- 'C010323/001'
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAEKDT = '1130923'
                WHERE   MAPORF = 'C010323/001';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEEKDT = '1130923'
                WHERE   MEPORF = 'C010323/001';

                UPDATE  EDW_Staging.dbo.MAP_POLICY_ZUMA
                SET     ExpiryDate = '09/23/2013'
                WHERE   PolicyNumber = 'C010323/001';

                UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                SET     EXP__1 = '09/23/2013'
                WHERE   PLCY_NBR = 'C010323/001';

-- 'ST00254/001'
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MASSCD = 'CL' ,
                        MAEKDT = '1130923'
                WHERE   MAPORF = 'ST00254/001';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MESSCD = 'CL' ,
                        MEEKDT = '1130923'
                WHERE   MEPORF = 'ST00254/001';

                UPDATE  EDW_Staging.dbo.MAP_POLICY_ZUMA
                SET     PolicyStatus = 'CL' ,
                        ExpiryDate = '09/23/2013'
                WHERE   PolicyNumber = 'ST00254/001';

                UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                SET     PLCY_STAT_CD = 'CL' ,
                        PLCY_STAT_NAME = 'Booked' ,
                        PLCY_STAT = '7057556' ,
                        EXP__1 = '09/23/2013'
                WHERE   PLCY_NBR = 'ST00254/001';

-- U001977795/001 
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MAEKDT = '1090916'
                WHERE   MAPORF = 'U001977795/001';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MEEKDT = '1090916'
                WHERE   MEPORF = 'U001977795/001';

                UPDATE  EDW_Staging.dbo.MAP_POLICY_ZUMA
                SET     ExpiryDate = '09/16/2009'
                WHERE   PolicyNumber = 'U001977795/001';

                UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                SET     EXP__1 = '09/16/2009'
                WHERE   PLCY_NBR = 'U001977795/001';

-- U007183868/001
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MASSCD = 'CL' ,
                        MAEKDT = '1130711'
                WHERE   MAPORF = 'U007183868/001';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MESSCD = 'CL' ,
                        MEEKDT = '1130711'
                WHERE   MEPORF = 'U007183868/001';

                UPDATE  EDW_Staging.dbo.MAP_POLICY_ZUMA
                SET     PolicyStatus = 'CL' ,
                        ExpiryDate = '07/11/2013'
                WHERE   PolicyNumber = 'U007183868/001';

                UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                SET     PLCY_STAT_CD = 'CL' ,
                        PLCY_STAT_NAME = 'Booked' ,
                        PLCY_STAT = '7057556' ,
                        EXP__1 = '07/11/2013'
                WHERE   PLCY_NBR = 'U007183868/001';

-- U007184545/001 
                UPDATE  SRC_GENIUS_DB.dbo.ZUMADF00_Master
                SET     MASSCD = 'CL' ,
                        MAEKDT = '1130515'
                WHERE   MAPORF = 'U007184545/001';

                UPDATE  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                SET     MESSCD = 'CL' ,
                        MEEKDT = '1130515'
                WHERE   MEPORF = 'U007184545/001';

                UPDATE  EDW_Staging.dbo.MAP_POLICY_ZUMA
                SET     PolicyStatus = 'CL' ,
                        ExpiryDate = '05/15/2013'
                WHERE   PolicyNumber = 'U007184545/001';

                UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                SET     PLCY_STAT_CD = 'CL' ,
                        PLCY_STAT_NAME = 'Booked' ,
                        PLCY_STAT = '7057556' ,
                        EXP__1 = '05/15/2013'
                WHERE   PLCY_NBR = 'U007184545/001';

---------------------------------- ****** END

-- update FET to be DEDUCTION
                UPDATE  SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode
                SET     IADOSQ = '2'
                WHERE   IAAMCD = 'FET';

-- 04-Nov-2009
-- switch CLM revenue code to be LAE for DEF amounts


----------------------------------------------------------------------------------------------
-- build table
                INSERT  INTO EDW_Staging.dbo.tmp_zse3_clm_fixes
                        SELECT  G0FANO ,
                                G3G3M2 ,
                                G3AMCD ,
                                G3F8TA ,
                                G0E0CD ,
                                G0E2CD
                        FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0
                                INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount zkg3 ON ZKG0.G0FANO = G3FANO
                                                              AND G0FBCD = G3FBCD
                                                              AND G0F3CD = G3F3CD
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON G0MANU = MAMANU
                                                              AND G0MASE = MAMASE
                                INNER JOIN SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa ON G0FANO = FAFANO
                        WHERE   G3G3M2 = 'DEF'
                                AND G3AMCD = 'CLM'
                                AND MACNCD IN ( 'AWAU', 'NUIC' )
                                AND G0G0RI = ''
                                AND G0CTHA <> '2'
                                AND G0F3RP >= '10901';


-- update claims
                UPDATE  SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
                SET     G3AMCD = 'LAE'
                FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount zkg3 ON ZKG0.G0FANO = G3FANO
                                                              AND G0FBCD = G3FBCD
                                                              AND G0F3CD = G3F3CD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON G0MANU = MAMANU
                                                              AND G0MASE = MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa ON G0FANO = FAFANO
                WHERE   G3G3M2 = 'DEF'
                        AND G3AMCD = 'CLM'
--and mamabn not in ( 'Bermuda' , 'london' , 'dublin' )
                        AND MACNCD IN ( 'AWAU', 'NUIC', 'AWRE' )
                        AND G0G0RI = ''
                        AND G0CTHA <> '2'
                        AND G0F3RP >= '10901';


-- update zse3
                UPDATE  SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount
                SET     E3AMCD = 'LAE'
                FROM    SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount zse3
                        INNER JOIN EDW_Staging.dbo.tmp_zse3_clm_fixes fix ON zse3.E3E0CD = fix.g0e0cd
                                                              AND zse3.E3E2CD = fix.G0E2CD
                                                              AND E3AMCD = 'CLM';


                UPDATE  SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                SET     ENC2CD = 'GEN'
                WHERE   ENC2CD IN ( 'p1', 'p2' );


-- tom quinn
-- 30-dec-2009
-- fix assured record for ARTH0003
                UPDATE  SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
                SET     N8AT05 = '524210' ,
                        N8AT07 = '2824000000.00' ,
                        N8AT08 = '1534000000.00' ,
                        N8AD72 = '1534000000.00'
                WHERE   N8NACD = 'ARTH0003'
                        AND N8AV02 = 'EDT';

-- tom quinn
-- 06-Ocxt-2011
-- fix bad transaction branch and insurer
-- e0mabn
-- e5cncd
                UPDATE  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                SET     E0MABN = 'DUBLIN'
                WHERE   E0MANU = '000785'
                        AND E0MASE = '001'
                        AND E0E0CD = '948';

                UPDATE  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                SET     E5CNCD = 'AWAE'
                WHERE   E5MANU = '000785'
                        AND E5MASE = '001'
                        AND E5TAQV = '3280';

-- TOM Quinn  
-- 12/31/2012  
-- Procede Genius DECO    -- drop candidate staging table  
                IF EXISTS ( SELECT  *
                            FROM    EDW_Staging.dbo.sysobjects
                            WHERE   name = 'PCD_ZUMA_DELETION_CANDIDATES' )
                    DROP TABLE EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES;    

-- create candidate staging table  -- treaty, fac prop and non-prop incepting on or after 1st oct   
                SELECT DISTINCT
                        MAMANU ,
                        MAMASE ,
                        MAPORF
                INTO    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                WHERE   MAICDT > '1121231'
                        AND MAMAIT IN ( 'f', 'g', 't' );     


-- delete from policy master  
                DELETE  FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master
                WHERE   MAPORF IN (
                        SELECT  MAPORF
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUSKDF00_Section
                WHERE   SKMANU + SKMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );      


                DELETE  FROM SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                WHERE   SFMANU + SFMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
                WHERE   ENMANU + ENMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                WHERE   COMANU + COMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                WHERE   CEMANU + CEMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  FROM SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment
                WHERE   RIRIMN + RIRIMS IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );      


                DELETE  zusp
                FROM    SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup zugs
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUGPDF00_ParticipationGroupVers zugp ON GSGSGN = GPGSGN
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSPDF00_Participation zusp ON GPGSGN = SPGSGN
                                                              AND SPGPMT = GPGPMT
                WHERE   GSMANU + GSMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  zugp
                FROM    SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup zugs
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUGPDF00_ParticipationGroupVers zugp ON GSGSGN = GPGSGN
                WHERE   GPMANU + GPMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                DELETE  FROM SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup
                WHERE   GSMANU + GSMASE IN (
                        SELECT  MAMANU + MAMASE
                        FROM    EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES );    

                INSERT  INTO EDW_Staging.dbo.PCD_ZSE4_DELETION_CANDIDATES
                        ( E4E0CD ,
                          E4E2CD ,
                          E5E6CD ,
                          E4E4CD
                        )
                        SELECT DISTINCT
                                ZSE4.E4E0CD ,
                                E4E2CD ,
                                E5E6CD ,
                                E4E4CD
                        FROM    SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3
                                INNER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                                                              AND ZSE3.E3E2CD = ZSE4.E4E2CD
                                                              AND ZSE3.E3E0CD = ZSE4.E4E0CD
                                INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZSE5.E5E0CD = ZSE3.E3E0CD
                                                              AND ZSE5.E5E6CD = ZSE3.E3E6CD
                        WHERE   ( 1 = 1
                                  AND ( E5GRII = '0'
                                        AND E5DJD1 > '1121231'
                                        AND E5TRRF NOT IN ( 'CSH', 'JNL' )
                                      )   
-- tq 2013-01-01 added after consultation with Jim Paulhus   
                                  OR ( E5GRII = '0'
                                       AND E4RIMN + E4RIMS IN (
                                       SELECT   MAMANU + MAMASE
                                       FROM     EDW_Staging.dbo.PCD_ZUMA_DELETION_CANDIDATES )
                                       AND E5TRRF NOT IN ( 'CSH', 'JNL' )
                                     )   
-- tq future dated ceded transactions   
                                  OR ( E5GRII = '0'
                                       AND E5SQTX > '11212'
                                     )
                                )      
-- added by GE to only add rows which don't exist in the delete candidates table
                                AND CAST(CAST(ZSE4.E4E0CD AS VARCHAR(10))
                                + CAST(E4E2CD AS VARCHAR(10))
                                + CAST(E5E6CD AS VARCHAR(10))
                                + CAST(E4E4CD AS VARCHAR(10)) AS VARCHAR(50)) NOT IN (
                                SELECT  CAST(CAST(E4E0CD AS VARCHAR(10))
                                        + CAST(E4E2CD AS VARCHAR(10))
                                        + CAST(E5E6CD AS VARCHAR(10))
                                        + CAST(E4E4CD AS VARCHAR(10)) AS VARCHAR(50))
                                FROM    EDW_Staging.dbo.PCD_ZSE4_DELETION_CANDIDATES );

                DELETE  ZSE4
                FROM    SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4
                        INNER JOIN EDW_Staging.dbo.PCD_ZSE4_DELETION_CANDIDATES d4 ON d4.E4E0CD = ZSE4.E4E0CD
                                                              AND d4.E4E2CD = ZSE4.E4E2CD
                                                              AND d4.E4E4CD = ZSE4.E4E4CD;    

                DELETE  zse3
                FROM    SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount zse3
                        INNER JOIN EDW_Staging.dbo.PCD_ZSE4_DELETION_CANDIDATES d4 ON d4.E4E0CD = zse3.E3E0CD
                                                              AND d4.E4E2CD = zse3.E3E2CD
                                                              AND d4.E4E4CD = zse3.E3E4CD;    

                DELETE  zse5
                FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5
                        INNER JOIN EDW_Staging.dbo.PCD_ZSE4_DELETION_CANDIDATES d4 ON d4.E4E0CD = zse5.E5E0CD
                                                              AND d4.E5E6CD = zse5.E5E6CD
                                                              AND E5GRII = '0';    

                IF EXISTS ( SELECT  *
                            FROM    EDW_Staging.dbo.sysobjects
                            WHERE   name = 'PCD_ZKG0_DELETION_CANDIDATES' )
                    DROP TABLE EDW_Staging.dbo.PCD_ZKG0_DELETION_CANDIDATES;    

                SELECT DISTINCT
                        G0FANO ,
                        G0FBCD ,
                        G0F3CD
                INTO    EDW_Staging.dbo.PCD_ZKG0_DELETION_CANDIDATES
                FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader
                WHERE   1 = 1
                        AND G0G0RI <> ''
                        AND  -- RI transactions    
                        G0DJD1 > '1121231';     

                DELETE  zkg0
                FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader zkg0
                        INNER JOIN EDW_Staging.dbo.PCD_ZKG0_DELETION_CANDIDATES k0 ON k0.G0FANO = zkg0.G0FANO
                                                              AND k0.G0FBCD = zkg0.G0FBCD
                                                              AND k0.G0F3CD = zkg0.G0F3CD;    

                DELETE  zkg3
                FROM    SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount zkg3
                        INNER JOIN EDW_Staging.dbo.PCD_ZKG0_DELETION_CANDIDATES k0 ON k0.G0FANO = zkg3.G3FANO
                                                              AND k0.G0FBCD = zkg3.G3FBCD
                                                              AND k0.G0F3CD = zkg3.G3F3CD;     


-- 10-Dec-2013 Fix revenue codes
                UPDATE  SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode
                SET     IRDB04 = '2'
                WHERE   IAAMCD IN ( 'GBA', 'GFA', 'GSA', 'SWZ' );



-- BDA Splits Cleanup START
-- ** ENERGY
                UPDATE  zusf
                SET     SFC2CD = 'ENER'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                WHERE   MAPORF COLLATE Latin1_General_CI_AI IN (
                        SELECT DISTINCT
                                PLCY_NBR
                        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA
                        WHERE   SplitType = 'BDA Energy Split' );

-- update source section detail endorsement
                UPDATE  zusf
                SET     ENC2CD = 'ENER'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement zusf ON ENMANU = MAMANU
                                                              AND ENMASE = MAMASE
                WHERE   MAPORF COLLATE Latin1_General_CI_AI IN (
                        SELECT DISTINCT
                                PLCY_NBR
                        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA
                        WHERE   SplitType = 'BDA Energy Split' );

-- update source zse2 transaction LOB
                UPDATE  zse2
                SET     E2C2CD = PLCY_LOB_CD_NEW
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection zse2 ON MAMANU = E2MANU
                                                              AND MAMASE = E2MASE
                        INNER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA xy ON xy.PLCY_NBR = zuma.MAPORF COLLATE Latin1_General_CI_AI
                                                              AND xy.SplitType = 'BDA Energy Split'
                                                              AND zse2.E2C2CD = PLCY_LOB_CD_OLD COLLATE Latin1_General_CI_AI; 

-- ** E&O
-- update source master
                UPDATE  zuma
                SET     MAMAC1 = 'C2E'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                WHERE   MAPORF COLLATE Latin1_General_CI_AI IN (
                        SELECT DISTINCT
                                PLCY_NBR
                        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA
                        WHERE   SplitType = 'BDA E&O Split' );


-- update source section detail
                UPDATE  zusf
                SET     SFC1CD = 'C2E'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                WHERE   MAPORF COLLATE Latin1_General_CI_AI IN (
                        SELECT DISTINCT
                                PLCY_NBR
                        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA
                        WHERE   SplitType = 'BDA E&O Split' );

-- update source section detail endorsement
                UPDATE  zusf
                SET     ENC1CD = 'C2E'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement zusf ON ENMANU = MAMANU
                                                              AND ENMASE = MAMASE
                WHERE   MAPORF COLLATE Latin1_General_CI_AI IN (
                        SELECT DISTINCT
                                PLCY_NBR
                        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA
                        WHERE   SplitType = 'BDA E&O Split' );

-- update source zse2 transaction LOB
                UPDATE  zse2
                SET     E2C1CD = 'C2E'
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection zse2 ON MAMANU = E2MANU
                                                              AND MAMASE = E2MASE
                        INNER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_SPLIT_DATA xy ON xy.PLCY_NBR = zuma.MAPORF COLLATE Latin1_General_CI_AI
                                                              AND xy.SplitType = 'BDA E&O Split'
                                                              AND zse2.E2C2CD = PLCY_LOB_CD_OLD COLLATE Latin1_General_CI_AI; 
-- BDA Splits Cleanup ENDS

		
-- Genius Payment Ledger BEGINS
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_GNS_PAYMENT_LEDGER;
          INSERT  INTO [EDW_PREPROD].[dbo].[LOOKUP_GNS_PAYMENT_LEDGER]
                ( Branch ,
                  EDWBranch ,
                  Policy_Number ,
                  Claim_Number ,
				  DateOfLoss,
                  Carrier ,
                  Insured ,
                  Movement_Type ,
                  Payment_Type ,
                  Payment_Currency ,
                  Payment_Amount ,
                  PayeeCode ,
                  Payee ,
				  PayeeLegalName ,
				  PayeeLegalName2 ,
                  Account_Number ,
                  ABA_Number ,
                  Swift_Code ,
                  Vetted_By ,
                  Vetted_On ,
                  [Address] ,
                  Email_Notification ,
                  Account_Contact ,
                  Contact_Phone ,
                  Entered_By ,
                  Entered_On ,
                  Authorized_On ,
                  Further_Credit ,
                  Transaction_Date ,
                  Authorized_By ,
                  Their_Reference ,
                  Broker ,
                  AccountCode ,
                  AccountName ,
                  AuditNumber,
				  Claim_Trans_Description,
                  claim_surrogate_number,
				  Claim_Section,
				  Claim_Mvmt_Type_2 
                )
               SELECT  Branch = mstr.MAMABN ,
                        EDWBranch = edwb.[BranchName] ,
                        Policy_Number = LTRIM(RTRIM(mstr.MAPORF)) COLLATE Latin1_General_CI_AI ,
                        Claim_Number = LTRIM(RTRIM(clmTrnhdr.G0G0OR)) COLLATE Latin1_General_CI_AI ,
                        DateOfLoss = EDW_Staging.dbo.udfOconv(FAFADL) COLLATE Latin1_General_CI_AI ,
                        Carrier = LTRIM(RTRIM(MACNCD)) COLLATE Latin1_General_CI_AI ,
                        Insured = nmsInsrd.NANANM ,
                        Movement_Type = 'CLM' ,
                        Payment_Type = pmt.RATAKB ,
                        Payment_Currency = pmt.RATANE ,
                       -- Payment_Amount = ( pmt.RATAKA * -1 ) ,
						Payment_Amount = ( ZKG3.G3F8TO * -1 ) , --get amount by the movement type
                        PayeeCode = pmt.RAG0PY COLLATE Latin1_General_CI_AI ,
                        Payee = pmt.RATAOM ,
                        PayeeLegalName = COALESCE(znnc.NCLHNM,znnp.NPNPN1,'UNKNOWN') ,
                        PayeeLegalName2 = COALESCE(znnc.NCLHN2,znnp.NPNPN2,'UNKNOWN') ,
                        Account_Number = SUBSTRING(narr3.NRNRNR, 9, 67) ,
                        ABA_Number = SUBSTRING(narr4.NRNRNR, 5, 71) ,
                        Swift_Code = SUBSTRING(narr5.NRNRNR, 7, 69) ,
                        Vetted_By = SUBSTRING(narr6.NRNRNR, 10, 66) ,
                        Vetted_On = CASE WHEN LTRIM(RTRIM(SUBSTRING(narr7.NRNRNR,
                                                              10, 66))) COLLATE Latin1_General_CI_AI = ''
                                         THEN CONVERT(DATETIME,NULL) 
						--WHEN LTRIM(RTRIM(SUBSTRING(narr7.NRNRNR, 10, 66))) = '' THEN NULL 
                                         ELSE 
										 EDW_Staging.dbo.udfOconv(
										 CONVERT(DECIMAL,LTRIM(RTRIM(SUBSTRING(narr7.NRNRNR,
                                                              10, 66))) COLLATE Latin1_General_CI_AI )
															  )
                                    END ,
                        Address = COALESCE(NULLIF(TRIM(CONCAT(aadd.ADADL1, ', ' + aadd.ADADL2, ', ' + aadd.ADADL3, ', ' + aadd.ADADL4, ', ' + aadd.ADADL5)), ''), SUBSTRING(narr8.NRNRNR, 9, 67)),
                        Email_Notification = COALESCE(NULLIF(CASE WHEN SUBSTRING(narr9.NRNRNR, 10, 66) LIKE '%@%' THEN SUBSTRING(narr9.NRNRNR, 10, 66) END, ''), em.PayeeEmail, '') ,
                        Account_Contact = SUBSTRING(narr10.NRNRNR, 9, 67) ,
                        Contact_Phone = SUBSTRING(narr11.NRNRNR, 7, 69) ,
                        Entered_By = SUBSTRING(narr12.NRNRNR, 11, 65) ,
                        Entered_On = EDW_Staging.dbo.udfOconv(SUBSTRING(narr13.NRNRNR,
                                                              11, 65)) ,
                        Authorized_On = EDW_Staging.dbo.udfOconv(pmtAuth.T7DJD1) ,
                        Further_Credit = SUBSTRING(narr14.NRNRNR, 10, 66) ,
                        Transaction_Date = EDW_Staging.dbo.udfOconv(pmt.RAG0PD) ,
                        Authorized_By = authUsr.T8T8UN ,
                        Their_Reference = clmTrnhdr.G0G0TR ,
                        Broker = nmsBrk.NANANM ,
                        zabl.BLMHCD AccountCode ,
                        zabl.BLS1TX AccountName ,
                        CONVERT(VARCHAR(20), E5TAQV) COLLATE Latin1_General_CI_AI AuditNumber,
						clmTrnhdr.G0G0TD COLLATE Latin1_General_CI_AI as claim_trans_description,
						pmt.RATAJA as claim_surrogate_number,
						Claim_Section = FBFBTL,
						Claim_Mvmt_Type_2 =  ZKG3.G3G3M2
                FROM    SRC_GENIUS_DB.dbo.ZARADF00 pmt --Payment Request
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master mstr ON --Master
      pmt.RAMANU = mstr.MAMANU
                                                              AND pmt.RAMASE = mstr.MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name nmsInsrd ON --Name (Insured)
      mstr.MAPNSN = nmsInsrd.NANACD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name nmsBrk ON --Name (Broker)
      mstr.MABRNC = nmsBrk.NANACD
                        -- payee legal name
						LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail znnc ON znnc.NCNACD = pmt.RAG0PY
                                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail  znnp ON znnp.NPNACD = pmt.RAG0PY
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader clmTrnhdr ON --Claim Transaction Header
      pmt.RAFANO = clmTrnhdr.G0FANO
                                                              AND pmt.RAFBCD = clmTrnhdr.G0FBCD
                                                              AND pmt.RAF3CD = clmTrnhdr.G0F3CD
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa ON zkfa.FAFANO = pmt.RAFANO
						/*  changes for Claim Section*/						  						  
						LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON clmTrnhdr.G0FANO = ZKFB.FBFANO
							AND clmTrnhdr.G0FBCD = ZKFB.FBFBCD
						/*Changes for Movement Type */
						INNER JOIN SRC_GENIUS_DB.dbo.[ZKG3DF00_ClaimTransAmount] zkg3
							ON zkg3.G3FANO = pmt.RAFANO 
							and zkg3.G3FBCD = pmt.RAFBCD 
							and zkg3.G3F3CD = pmt.RAF3CD 
							AND ZKG3.G3G3PO='1'
						/*End Claim Section and Movement Type*/
	                  INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting stsPost ON -- Statistics Postings
      pmt.RATAJA = stsPost.E5TAJA
                                                              AND pmt.RATAJB = stsPost.E5TAJB
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster zabl ON zabl.BLMPNB = E5MPNB -- account master
                                                              AND BLCNCD = MACNCD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries pmtAuth ON -- Payment Autorization
      pmt.RATAJA = pmtAuth.T7TAJA
                                                              AND pmt.RATAJB = pmtAuth.T7TAJB
                                                              AND pmt.RAFANO = pmtAuth.T7FANO
                                                              AND pmt.RAFBCD = pmtAuth.T7FBCD
                                                              AND pmt.RAF3CD = pmtAuth.T7F3CD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZKT8DF00_User authUsr ON -- Autorization User Name
      pmtAuth.T7T8ID = authUsr.T8T8ID
                        LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings edwb ON -- EDW branch mappings
      edwb.Branch = MAMABN
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr3 ON clmTrnhdr.G0F3NG = narr3.NRNRGU
                                                              AND narr3.NRNRSQ = 3
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr4 ON clmTrnhdr.G0F3NG = narr4.NRNRGU
                                                              AND narr4.NRNRSQ = 4
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr5 ON clmTrnhdr.G0F3NG = narr5.NRNRGU
                                                              AND narr5.NRNRSQ = 5
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr6 ON clmTrnhdr.G0F3NG = narr6.NRNRGU
                                                              AND narr6.NRNRSQ = 6
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr7 ON clmTrnhdr.G0F3NG = narr7.NRNRGU
                                                              AND narr7.NRNRSQ = 7
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr8 ON clmTrnhdr.G0F3NG = narr8.NRNRGU
                                                              AND narr8.NRNRSQ = 8
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr9 ON clmTrnhdr.G0F3NG = narr9.NRNRGU
                                                              AND narr9.NRNRSQ = 9
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr10 ON clmTrnhdr.G0F3NG = narr10.NRNRGU
                                                              AND narr10.NRNRSQ = 10
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr11 ON clmTrnhdr.G0F3NG = narr11.NRNRGU
                                                              AND narr11.NRNRSQ = 11
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr12 ON clmTrnhdr.G0F3NG = narr12.NRNRGU
                                                              AND narr12.NRNRSQ = 12
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr13 ON clmTrnhdr.G0F3NG = narr13.NRNRGU
                                                              AND narr13.NRNRSQ = 13
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine narr14 ON clmTrnhdr.G0F3NG = narr14.NRNRGU
                                                              AND narr14.NRNRSQ = 14
						LEFT JOIN (
							SELECT AddressesForName = COUNT(0) OVER (PARTITION BY nta.NZNACD)
								,NZNACD = nta.NZNACD
								,ADADL1 = NULLIF(TRIM(pa.ADADL1), '')
								,ADADL2 = NULLIF(TRIM(pa.ADADL2), '')
								,ADADL3 = NULLIF(TRIM(pa.ADADL3), '')
								,ADADL4 = NULLIF(TRIM(pa.ADADL4), '')
								,ADADL5 = NULLIF(TRIM(pa.ADADL5), '')
							FROM SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress nta
							LEFT JOIN SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress pa
								ON pa.ADADCD = nta.NZADCD
							) aadd
							ON aadd.NZNACD = pmt.RAG0PY
							AND (aadd.AddressesForName = 1
								OR SUBSTRING(narr8.NRNRNR, 9, 67) LIKE aadd.ADADL1 + '%')
						LEFT JOIN (
							SELECT znn8.N8NACD
								,PayeeEmail = SUBSTRING(znnr.NRNRNR, 7, 100)
							FROM (
								SELECT znn8.N8NACD
									,znn8.N8NRGU
									,MostRecent = ROW_NUMBER() OVER (PARTITION BY znn8.N8NACD ORDER BY znn8.N8AT01 DESC)
								FROM dbo.ZNN8DF00_AdditionalDetails znn8
								WHERE znn8.N8NUCD = 'END'
								) znn8
							INNER JOIN dbo.ZNNRDF00_NarrativeLine znnr
								ON znnr.NRNRGU = N8NRGU
							WHERE znn8.MostRecent = 1
								AND znnr.NRNRSQ = 1
								AND znnr.NRNRNR LIKE 'Email|%[A-Z]%@%[A-Z]%.%[A-Z]%'
							) em
							ON em.N8NACD = znnc.NCNACD
                WHERE   pmt.RATAJC = '1'
                        AND                                       --1 = 'Authorized Payments'
                        LTRIM(RTRIM(pmt.RATAKB)) <> 'ACE' -- only include drafts and wires
                        AND stsPost.E5TARI = '1'
                        AND                                 --non Allocated Payments (not processed)
                        MACNCD NOT IN ('AWRE', 'AWACUS' )    -- non-US (removed this filter 2018-05-03) - For new automated Genius Payments process US carriers AWAC and NUIC are required
                option (force order)
        
-- Genius Payment Ledger ENDS

/* Below code is used to update blank address from table */
        UPDATE		T
        SET		T.Address = TRIM(ADADL1) + ' ' + TRIM(ADADL2) + ' ' + TRIM(ADADL3) + ' ' + TRIM(ADADL4) 
        FROM		EDW_PREPROD.dbo.LOOKUP_GNS_PAYMENT_LEDGER T
        LEFT JOIN	SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress a
        ON		T.PayeeCode = a.NZNACD COLLATE Latin1_General_CI_AI
        LEFT JOIN	SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress b
        ON		a.NZADCD = b.ADADCD
        WHERE		(T.Address = '' OR T.Address IS NULL)

-- 3926313 audit number needs to be pushed into June 2018 acc period
	UPDATE 
		SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
	SET
		E5DJD1 = '1180601',	--[EntryDate]
		E5SQTX = '11806'	--[AccountingDate]
	WHERE
		E5TAQV='3926313';

	UPDATE 
		SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
	SET
		E0FCRP = '11806',		--[ReportingDate]
		E0DJD1 = '1180601'
	WHERE
		E0E0CD='536239';

-- 3926313 end


  --EDW-2857 Update the field used for MPD PLCY_LOB field for Political Risk products.
  UPDATE SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement
  SET ENC2CD = ENC3CD
  WHERE 1 = 1
  AND ENSFMT = 'POL'
  AND ENPRCO IN ('CASTCQ', 'CASTC')
  AND LTRIM(RTRIM(ENC2CD)) = ''
  AND LTRIM(RTRIM(ENC3CD)) != ''

  --EDW-3060 Update the field used to determine if the policy is new or a renewal.
  UPDATE zume
  SET MEMANR = MAMANR
  --SELECT zume.MEPORF, zume.MEMANR, zuma.MAMANR
  FROM SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement zume
  JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
  ON zume.MEMANU = zuma.MAMANU
  AND zume.MEMASE = zuma.MAMASE
  WHERE 1 = 1
  AND zume.MEMANR != zuma.MAMANR

  --
  --EDW-3156 Update the fields used for PLCY_FORM.
  --
  SELECT    mst.MAMANU ,
            mst.MAMASE ,
            mst.MAPORF AS PolicyReference ,
            mst.MAMA2W AS OldPlyFormList ,
            mst.MAMA2V AS OldPlyFormCode ,
            'PF' AS NewPlyFormList ,
            CASE WHEN LEN(LTRIM(RTRIM(( ext.MYCO02 )))) < 4 THEN NULL
                 ELSE ext.MYCO02
            END AS NewPlyFormCode ,
  --CASE WHEN v.CVV235 IS NULL THEN 'Old' ELSE 'New' END as Old_vs_New ,
            CASE WHEN pfn.CVV235 IS NULL THEN pfo.AVAVDS
                 ELSE pfn.CVV235
            END AS PolicyForm
  INTO      #RecordsWithNewPolicyFormCodes
  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov ON mst.MAMANU = cov.COMANU
                                                              AND mst.MAMASE = cov.COMASE
            INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 edl ON cov.COMANU = edl.M0MANU
                                                         AND cov.COMASE = edl.M0MASE
                                                         AND cov.CORKRS = edl.M0RKRS
                                                         AND cov.COSDSQ = edl.M0SDSQ
                                                         AND cov.COCVSQ = edl.M0CVSQ
            INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON edl.M0EDSG = ext.MYEDSG
            LEFT JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value pfo ON mst.MAMA2W = pfo.AVVLCD
                                                              AND mst.MAMA2V = pfo.AVAVCD
            LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 rgl ON ext.MYCO01 = rgl.CVV243
                                                        AND rgl.CVVG01 = 'RG'
            LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 pfn ON ext.MYCO02 = pfn.CVV243
                                                        AND pfn.CVVG01 = 'PF'
            LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ccl ON ext.MYCO04 = ccl.CVV243
                                                        AND ccl.CVVG01 = 'CS'
  WHERE     cov.COCTCO = 'PREM'
            AND cov.COCVA1 <> 0
            AND cov.COSDSQ = '001'
            AND ext.MYEDDC = 'PRMDTL'-- AND ccl.CVV235 IS NOT NULL
            AND ( CASE WHEN LEN(LTRIM(RTRIM(( ext.MYCO02 )))) < 4 THEN NULL
                       ELSE ext.MYCO02
                  END ) IS NOT NULL --only 411 records using the new method?
  --AND mst.MAMANU = 668245 AND mst.MAMASE = 002 
  --AND mst.MAPORF = 'P053751/001'
  ORDER BY  mst.MAPORF
  --so we would get the keys of records using the new method, store them in a temporary table, then update the ZUMEDF00_MasterEndorsement table

  UPDATE    zme
  SET       MEMA2W = t.NewPlyFormList ,
            MEMA2V = t.NewPlyFormCode
  --SELECT t.MAMANU, t.MAMASE, MEMA2W, MEMA2V, t.NewPlyFormList
  --, t.NewPlyFormCode
  FROM      #RecordsWithNewPolicyFormCodes t
            JOIN dbo.ZUMEDF00_MasterEndorsement zme ON t.MAMANU = zme.MEMANU
                                                       AND t.MAMASE = zme.MEMASE
  --ORDER BY t.MAMANU, t.MAMASE

  --
  --END EDW-3156 Update the fields used for PLCY_FORM.
  --



  -- Begin  2019-09-23 claim patch for bad legacy claims at Genius source failing audit
	 UPDATE 
		SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount 
	  SET 
		G3F8TO=6392,
		G3F8MO=6392,
		G3F8TA=6392,
		G3F8MA=6392,
		G3F8TB=6392,
		G3F8MB=6392,	
		G3R6QQ=6392
	  WHERE 
	  G3FANO='219859' AND g3f3cd='61' AND G3F8CD='2'
   -- End 2019-09-23 bad claim 

  -- Begin 2021-4-30 patches for bad legacy claims at Genius source failing audit
  -- The assumption here is that RSDC is accurate and source Genius is wrong
	 
   --1. FAFAMR/ clm_mstr_ref : LP00227/001-001
   --   FAFANO/clm_cd	: 79762
   --   Source GNS_GrossLossALAEPaid BEFORE : -16890.71
   --   EDW GrossLossALAEPaid : 19390.71
   --	  Difference : 2500.00
   --   Source GNS_GrossLossALAEPaid AFTER : 19390.71
   --   Cause : Audit query expects SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader G0CTHA flag to be 1
   --   G0CTHA = ClTrHdr Authorisation Sts, 1 = Authorised, 3 = Not Applicable
   UPDATE SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader SET G0CTHA = 1 WHERE G0FANO = 79762 AND G0F3CD = 13 AND G0CTHA = 3
   
   --2. FAFAMR/ clm_mstr_ref : U006500719-0002
   --   FAFANO/clm_cd	: 241654
   --   Source GNS_GrossLossALAEPaid BEFORE : -49719.50
   --   EDW GrossLossALAEPaid : 49891.00
   --	  Difference : 171.50
   --   Source GNS_GrossLossALAEPaid AFTER : 49891.00
   --   Cause : Audit query expects SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader G0CTHA flag to be 1
   --   G0CTHA = ClTrHdr Authorisation Sts, 1 = Authorised, 2 = Cancelled
   UPDATE SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader SET G0CTHA = 1 WHERE G0FANO = 241654 AND G0F3CD = 13 AND G0CTHA = 2

   --3. FAFAMR/ clm_mstr_ref : 163716/002 -001
   --   FAFANO/clm_cd	: 143223
   --   Source GNS_GrossLossALAEPaid BEFORE : 0
   --   EDW GrossLossALAEPaid : 79.24
   --	  Difference : 79.24
   --   Source GNS_GrossLossALAEPaid AFTER : 179.24
   --   Cause : Audit query expects SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader G0CTHA flag to be 1
   --   G0CTHA = ClTrHdr Authorisation Sts, 1 = Authorised, 3 = Not Applicable
   UPDATE SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader SET G0CTHA = 1 WHERE G0FANO = 143223 AND G0F3CD = 1 AND G0CTHA = 3

   --4. FAFAMR/ clm_mstr_ref : U006684268-0001
   --   FAFANO/clm_cd	: 223354
   --   Source GNS_GrossLossALAEPaid BEFORE : -54565.10
   --   EDW GrossLossALAEPaid : 54628.70
   --	  Difference : 63.60
   --   Source GNS_GrossLossALAEPaid AFTER : -54628.70
   -- This fix is a bit of a kludge, RSDC has 3 records with a 63.60 paid amount, one in 2019-12-01, two in 2020-01-01.
   -- Source has just two records, one in 2019-12-01, one in 2020-01-01.
   -- To balance them out, we'll double the paid amount value in the 2019-12-01 record at source.

   UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
   SET G3F8TB = G3F8TB * 2
   WHERE G3FANO = 223354 AND G3F3CD IN (11) AND G3F8CD = 1
   AND G3OLDT = 1191218  -- 11


      --Reserves
--CDA SD-161869-the two reserve trx for -28 should apply in EDW.
   --5. FAFAMR/ clm_mstr_ref : C058237/001-001
   --   FAFANO/clm_cd	: 269248
   --   Source GNS_GrossLossALAEPaid BEFORE : 0
   --   EDW GrossLossALAEPaid : -28.00
   --	  Difference : -28.00
   --   Source GNS_GrossLossALAEPaid AFTER : -28.00
   --double the reseve amount for this transaction to match RSDC
   ----UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
   ----SET G3F8MB = G3F8MB + 28
   ----WHERE G3F3CD = 1
   ----AND G3FANO = 269248
   ----AND G3F8CD = 1
   ----AND G3FBCD = 1
   ----AND G3OLDT = 1191223
	UPDATE SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader SET G0F3TD = '1220128',G0F3RP = '12201'
	WHERE G0FANO = 269248 AND G0FBCD = 1 AND G0F3CD = 1;

   --5a. FAFAMR/ clm_mstr_ref : 
   --   FAFANO/clm_cd	: 269249
   --   Source GNS_GrossLossALAEPaid BEFORE : -28
   --   EDW GrossLossALAEPaid : 0
   --	  Difference : -28.00
   --   Source GNS_GrossLossALAEPaid AFTER : 0
   ----UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
   ----SET G3F8MB = G3F8MB + 28
   ----WHERE G3F3CD = 1
   ----AND G3FANO = 269249
	UPDATE SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader SET G0F3TD = '1220128',G0F3RP = '12201'
	WHERE G0FANO = 269249 AND G0FBCD = 1 AND G0F3CD = 1;

   
   --6. FAFAMR/ clm_mstr_ref : P027138/001-007
   --   FAFANO/clm_cd	: 272966
   --   Source GNS_GrossLossALAEPaid BEFORE : 0
   --   EDW GrossLossALAEPaid : -9.00
   --	  Difference : -9.00
   --   Source GNS_GrossLossALAEPaid AFTER : -9.00
   --increase the reseve amount for this transaction to match RSDC
   --  UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
   --  SET G3F8MB = G3F8MB + 9
   --  WHERE G3F3CD = 4
   --  AND G3FANO = 272966
   --  AND G3F8CD = 1
   --  AND G3FBCD = 1
   --  AND G3OLDT = 1201207

   --7. FAFAMR/ clm_mstr_ref : C035093/001-001
   --   FAFANO/clm_cd	: 219859
   --   Source GNS_GrossLossALAEPaid BEFORE : 0
   --   EDW GrossLossALAEPaid : 51437.00
   --	  Difference : 51437.00
   --   Source GNS_GrossLossALAEPaid AFTER : -51437.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 51437.00
     WHERE G3F3CD = 61
     AND G3FANO = 219859
     AND G3F8CD = 2
     AND G3FBCD = 1
     AND G3OLDT = 1170515

   --8. FAFAMR/ clm_mstr_ref : C035093/001-001
   --   FAFANO/clm_cd	: 219859
   --   Source GNS_GrossLossALAEPaid BEFORE : -466228.00
   --   EDW GrossLossALAEPaid : 473189.00
   --	  Difference : 6961.00
   --   Source GNS_GrossLossALAEPaid AFTER : 473189.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 6961.00
     WHERE G3F3CD = 15
     AND G3FANO = 219859
     AND G3F8CD = 2
     AND G3FBCD = 1

   --9. FAFAMR/ clm_mstr_ref : C035093/001-001
   --   FAFANO/clm_cd	: 219859
   --   Source GNS_GrossLossALAEPaid BEFORE : 0.00
   --   EDW GrossLossALAEPaid : 2151.00
   --	  Difference : 2151.00
   --   Source GNS_GrossLossALAEPaid AFTER : 2151.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 2151.00
     WHERE G3F3CD = 9
     AND G3FANO = 219859
     AND G3F8CD = 2
     AND G3FBCD = 1

   --10. FAFAMR/ clm_mstr_ref : C016537/003-002
   --   FAFANO/clm_cd	: 221086
   --   Source GNS_GrossLossALAEPaid BEFORE : 0.00
   --   EDW GrossLossALAEPaid : 2510.00
   --	  Difference : 2510.00
   --   Source GNS_GrossLossALAEPaid AFTER : 2510.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 2510.00
     WHERE G3F3CD = 7
     AND G3FANO = 221086
     AND G3F8CD = 1
     AND G3FBCD = 1

   --11. FAFAMR/ clm_mstr_ref : C050781/002-001
   --   FAFANO/clm_cd	: 263644
   --   Source GNS_GrossLossALAEPaid BEFORE : -803411.00
   --   EDW GrossLossALAEPaid : 801856.00
   --	  Difference : -1555.00
   --   Source GNS_GrossLossALAEPaid AFTER : -801856.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB + 1555.00
     WHERE G3F3CD = 1
     AND G3FANO = 263644
     AND G3F8CD = 1
     AND G3FBCD = 1

   --12. FAFAMR/ clm_mstr_ref : TNO0305/002-003
   --   FAFANO/clm_cd	: 120927
   --   Source GNS_GrossLossALAEPaid BEFORE : 796.00
   --   EDW GrossLossALAEPaid : 796.00
   --	  Difference : 796.00
   --   Source GNS_GrossLossALAEPaid AFTER : 796.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 796.00
     WHERE G3F3CD = 1
     AND G3FANO = 120927
     AND G3F8CD = 2
     AND G3FBCD = 1

   --13. FAFAMR/ clm_mstr_ref : P052295/001-007
   --   FAFANO/clm_cd	: 265885
   --   Source GNS_GrossLossALAEPaid BEFORE : 0.00
   --   EDW GrossLossALAEPaid : 431.00
   --	  Difference : 431.00
   --   Source GNS_GrossLossALAEPaid AFTER : 431.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 431.00
     WHERE G3F3CD = 6
     AND G3FANO = 265885
     AND G3F8CD = 2
     AND G3FBCD = 1

   --14. FAFAMR/ clm_mstr_ref : U006500719-0002
   --   FAFANO/clm_cd	: 241654
   --   Source GNS_GrossLossALAEPaid BEFORE : 
   --   EDW GrossLossALAEPaid : 
   --	  Difference : 
   --   Source GNS_GrossLossALAEPaid AFTER : 
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB + 171
     WHERE G3F3CD = 12
     AND G3FANO = 241654
     AND G3F8CD = 2
     AND G3FBCD = 1

   --15. FAFAMR/ clm_mstr_ref : C020963/003-002
   --   FAFANO/clm_cd	: 218797
   --   Source GNS_GrossLossALAEPaid BEFORE : 0
   --   EDW GrossLossALAEPaid : 10
   --	  Difference : 10
   --   Source GNS_GrossLossALAEPaid AFTER : 10
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 10
     WHERE G3F3CD = 11
     AND G3FANO = 218797
     AND G3F8CD = 2
     AND G3FBCD = 1


   --16. FAFAMR/ clm_mstr_ref : U006684268-0001
   --   FAFANO/clm_cd	: 223354
   --   Source GNS_GrossLossALAEPaid BEFORE : -34891.00
   --   EDW GrossLossALAEPaid : 34827.00
   --	  Difference : -64
   --   Source GNS_GrossLossALAEPaid AFTER : -34827.00
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB + 64
     WHERE G3F3CD = 11
     AND G3FANO = 223354
     AND G3F8CD = 2
     AND G3FBCD = 1

   --17. FAFAMR/ clm_mstr_ref : C024470/001-001
   --   FAFANO/clm_cd	: 203124
   --   Source GNS_GrossLossALAEPaid BEFORE : 
   --   EDW GrossLossALAEPaid : 
   --	  Difference : 6961.00
   --   Source GNS_GrossLossALAEPaid AFTER : 
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = G3F8MB - 6961.00
     WHERE G3F3CD = 15
     AND G3FANO = 203124
     AND G3F8CD = 2
     AND G3FBCD = 1
     AND G3OLDT = 1180301

   --18. FAFAMR/ clm_mstr_ref : P019174/003-001
   --   FAFANO/clm_cd	: 249510
   --   Source GNS_GrossLossALAEPaid BEFORE : 
   --   EDW GrossLossALAEPaid : 
   --	  Difference : 
   --   Source GNS_GrossLossALAEPaid AFTER : 
   --increase the reseve amount for this transaction to match RSDC
     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = -41
     WHERE G3FANO = 249510
     AND G3F3CD = 8 

     UPDATE SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount
     SET G3F8MB = 0
     WHERE G3FANO = 249510
     AND G3F3CD = 9
     AND G3F8CD = 2

     --mark the transactions as valid
     UPDATE SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader
     SET G0G0P2 = 1
     WHERE G0FANO = 249510
     AND G0F3CD IN (8, 9)
     AND G0G0P2 = 3

   -- End 2021-4-30 patches for bad legacy claims at Genius source failing audit


 /*Gather info for etl_controller*/
                                                
                SET @vn_rows_processed = ROWCOUNT_BIG();
                SET @vn_last_processed_event_id = SCOPE_IDENTITY();
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id);
			                                         
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     ETL.dbo.day
                                               WHERE    today = 1
                                             );    

											/*Update etl_controller:*/
			                       
                EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @vn_max_event_id;                                                                                     
                                                                                                
                COMMIT TRANSACTION; 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END;

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

                SET @vs_user_message = 'Error: Loading destination_table_name between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

                                /*Update etl_controller:*/

                EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id;
            
                                /*Log error in error_log table */

                EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team';

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

            END CATCH;     

        END;

