-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGED_WEBSURE_RECEIVABLES



CREATE    PROC [dbo].[usp_load_LOOKUP_AGED_WEBSURE_RECEIVABLES]
AS

SET NOCOUNT ON; 
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED  ;

			DECLARE 
			@vdtCloseDate DATETIME ,  
			@monthEndDate DATETIME,
			@vs_user_message VARCHAR(8000) ,
			@vn_error INT ,
			@vn_error_severity INT ,
			@vn_error_state INT,
			@vs_process_name VARCHAR(100) ,
            @vn_last_processed_event_id BIGINT ,
            @vn_max_event_id BIGINT ,
            @vdt_process_start_datetime DATETIME ,
            @vdt_process_end_datetime DATETIME ,
            @vn_rows_processed BIGINT ,
            @vdt_data_datetime DATETIME ,
            @vs_object_name VARCHAR(50);
          
         SET @vn_error = 0
         SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
             + OBJECT_NAME(@@PROCID)
         SET @vn_rows_processed = 0
         SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


BEGIN TRY
		BEGIN TRANSACTION

	/***********************************************************
			Get CloseDate for date prior to todays date
			************************************************************/


			SET @vdtCloseDate = (
			SELECT	TOP 1  Closedate
			FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END WITH(NOLOCK)
			WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WITH(NOLOCK) WHERE today  =  1)
			ORDER	BY CloseDate DESC);

			SET		@monthEndDate = @vdtCloseDate;

			/******************************************************************************************************************
			Determine if it's the Partition day of the current period. 
			*******************************************************************************************************************/
			DECLARE @vdt_partition_date DATETIME
 
			SELECT  @vdt_partition_date = current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL'
			declare @period varchar(7)=cast(YEAR(@monthEndDate) as varchar(4))+'/'+case when len(cast(MONTH(@monthEndDate) as varchar(2)))=1 then '0'+(cast(MONTH(@monthEndDate) as varchar(2))) else (cast(MONTH(@monthEndDate) as varchar(2))) end 

			

			DROP TABLE IF EXISTS #LOOKUP_AGEDOUT_WEBSURE_RECEIVABLES  

;WITH 
"ATT_PLCY_SECT_DET_DIRECT0" AS 
    (
     Select 
	ATT_PLCY_SECT_DET_DIRECT.PLCY_SECT_DET_CD collate SQL_Latin1_General_CP1_CI_AS PLCY_SECT_DET_CD_SQL_Latin1_General_CP1_CI_AS,
	ATT_PLCY_SECT_DET_DIRECT.*
From 
	EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_DIRECT
    ), 
"POLICY_DIRECT1" AS 
    (
    SELECT
        "POLICY_DIRECT"."ASSRD_CD" AS "ASSRD_CD", 
        "POLICY_DIRECT"."BE_ID" AS "BE_ID", 
        "POLICY_DIRECT"."BRKR" AS "BRKR", 
        "POLICY_DIRECT"."MSTR_PLCY_CD" AS "MSTR_PLCY_CD", 
        "POLICY_DIRECT"."PLCY_LOB_CD" AS "PLCY_LOB_CD", 
        "POLICY_DIRECT"."PLCY_NBR" AS "PLCY_NBR", 
        "POLICY_DIRECT"."PLCY_PROD_DEPT_CD" AS "PLCY_PROD_DEPT_CD", 
        "POLICY_DIRECT"."PLCY_PROD_GRP_CD" AS "PLCY_PROD_GRP_CD", 
        "POLICY_DIRECT"."PLCY_SECT_DET" AS "PLCY_SECT_DET", 
        "POLICY_DIRECT"."UW_NAME" AS "UW_NAME"
    FROM
        (
         SELECT 
            MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
            MAP_POLICY_DIRECT.PLCY COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY2] ,
            MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
            MAP_POLICY_DIRECT.PLCY_SECT_DET COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_DET2] ,
            MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
            MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
            MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS,
            MAP_POLICY_DIRECT.policy_source  COLLATE SQL_Latin1_General_CP1_CI_AS policy_source_CI_AS,
            MAP_POLICY_DIRECT.*  ,LLTOC.SubClass
    FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
left outer join EDW_PREPROD.dbo.LOOKUP_LLOYDS_TYPEOFSUBCLASS LLTOC on LLTOC.PLCY_NBR=MAP_POLICY_DIRECT.PLCY_NBR
        ) "POLICY_DIRECT"
            LEFT OUTER JOIN "ATT_PLCY_SECT_DET_DIRECT0"
            ON "POLICY_DIRECT"."PLCY_SECT_DET" = "ATT_PLCY_SECT_DET_DIRECT0"."BE_ID"
                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."LOOKUP_PML" "LOOKUP_PML"
                ON 
                    "LOOKUP_PML"."SectionDetailCode" = "ATT_PLCY_SECT_DET_DIRECT0"."BE_ID" AND
                    "LOOKUP_PML"."Currency" = "ATT_PLCY_SECT_DET_DIRECT0"."SD_ORIG_CURR"
    ), 
"BROKER_policy_ATT_BRKR_EDW4" AS 
    (
    SELECT
        "BROKER_policy_ATT_BRKR_EDW"."BE_ID" AS "BE_ID", 
        "BROKER_policy_ATT_BRKR_EDW"."BRKR_CD" AS "BRKR_CD", 
        "BROKER_policy_ATT_BRKR_EDW"."BRKR_LEGAL_NM" AS "BRKR_LEGAL_NM"
    FROM
        "EDW_PREPROD"."dbo"."ATT_BRKR_EDW" "BROKER_policy_ATT_BRKR_EDW" 
    WHERE 
        NOT ( "BROKER_policy_ATT_BRKR_EDW"."BE_ID" LIKE 'RI_%' )
    ), 
"MAP_JOURNAL_TYPE6" AS 
    (
    SELECT
        "MAP_JOURNAL_TYPE"."BE_ID", 
        "MAP_JOURNAL_TYPE"."START_DATE", 
        "MAP_JOURNAL_TYPE"."END_DATE", 
        "MAP_JOURNAL_TYPE"."JRNL", 
        "MAP_JOURNAL_TYPE"."JRNL_NAME", 
        "MAP_JOURNAL_TYPE"."JRNL_CD"
    FROM
        "EDW_PREPROD"."dbo"."MAP_JOURNAL_TYPE" "MAP_JOURNAL_TYPE" 
    WHERE 
        "MAP_JOURNAL_TYPE"."START_DATE" <= getdate() AND
        "MAP_JOURNAL_TYPE"."END_DATE" > getdate()
    ), 
"MAP_ORIGINAL_CURRENCY8" AS 
    (
     SELECT * FROM (
SELECT  OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI GENIUS_CURR_CD_JOIN_CIAI ,
               CASE WHEN CURR_RANK = 1 THEN (ORIG_CURR_CD) ELSE (BE_ID) END COLLATE Latin1_General_CI_AI ORIG_CURR_CD_JOIN_CIAI,
       BE_ID,[START_DATE] ,
	   END_DATE,
       ORIG_CURR,
       ORIG_CURR_NAME,
	   ORIG_CURR_CD,
	   CASE WHEN CURR_RANK = 1 THEN (ORIG_CURR_CD) ELSE (BE_ID) END OLD_ORIG_CURR_CD,	  
	   OLD_ORIG_CURR_CD GENIUS_CURR_CD,     
       CURR_RANK
FROM (     SELECT BE_ID,
	       [START_DATE] ,
		   END_DATE,           
           ORIG_CURR,
           ORIG_CURR_NAME,
		   ORIG_CURR_CD,
           OLD_ORIG_CURR_CD ,
           count(1) OVER (PARTITION BY ORIG_CURR_CD ORDER BY BE_ID DESC) CURR_RANK
    FROM EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY
    WHERE 1 = 1
          AND END_DATE = '9999-12-31'
) AS MAP_ORIGINAL_CURRENCY_CTE1
) AS MAP_ORIGINAL_CURRENCY_CTE2
    ), 
"TQ0_qMain" AS 
    (
    SELECT
        SUM(CASE 
            WHEN 
                CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END + CASE 
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) ) AND
                "F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
                CASE 
                    WHEN 
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            '3rd Party'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                        THEN
                            'Premium'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                        THEN
                            'Bank'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            'Claim'
                    ELSE 'Uncoded'
                END = '3rd Party'
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG" * -1
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END)
            OVER(
                PARTITION BY
                    "POLICY_DIRECT1"."PLCY_NBR", 
                    "MAP_ORIGINAL_CURRENCY8"."ORIG_CURR_CD", 
                    CASE 
                        WHEN 
                            "F_RS_Direct_Account"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Profit and Loss' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' '
                            THEN
                                '3rd Party'
                        WHEN 
                            left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) AND
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                            "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                            THEN
                                'Premium'
                        WHEN 
                            left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) AND
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                            "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                            THEN
                                'Bank'
                        WHEN 
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' '
                            THEN
                                'Claim'
                        ELSE 'Uncoded'
                    END
            ) AS "Sum1", 
        SUM(CASE 
            WHEN 
                CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END + CASE 
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) ) AND
                "F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
                CASE 
                    WHEN 
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            '3rd Party'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                        THEN
                            'Premium'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                        THEN
                            'Bank'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            'Claim'
                    ELSE 'Uncoded'
                END = '3rd Party'
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG" * -1
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END)
            OVER(
                PARTITION BY
                    "POLICY_DIRECT1"."PLCY_NBR", 
                    "MAP_ORIGINAL_CURRENCY8"."ORIG_CURR_CD", 
                    CASE 
                        WHEN 
                            "F_RS_Direct_Account"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Profit and Loss' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' '
                            THEN
                                '3rd Party'
                        WHEN 
                            left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) AND
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                            "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                            THEN
                                'Premium'
                        WHEN 
                            left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) AND
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                            "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                            THEN
                                'Bank'
                        WHEN 
                            "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "F_RS_Direct_Account"."voucher_reference" > ' '
                            THEN
                                'Claim'
                        ELSE 'Uncoded'
                    END, 
                    "F_RS_Direct_Account"."voucher_reference"
            ) AS "Sum11", 
        "POLICY_DIRECT1"."PLCY_NBR" AS "PLCY_NBR", 
        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" AS "MJR_AC_TYPE_NAME", 
        "F_RS_Direct_Account"."cheque_number" AS "cheque_number", 
        "F_RS_Direct_Account"."CashTransactionType" AS "CashTransactionType", 
        "F_RS_Direct_Account"."TRANS_REF2" AS "TRANS_REF2", 
        "ACCOUNT_MASTER"."ACCT_MSTR_CD" AS "ACCT_MSTR_CD", 
        "F_RS_Direct_Account"."CLSD_AMT_USD" AS "CLSD_AMT_USD", 
        "MAP_ORIGINAL_CURRENCY8"."ORIG_CURR_CD" AS "ORIG_CURR_CD", 
        CASE 
            WHEN 
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' ) AND
                "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Profit and Loss' ) AND
                "F_RS_Direct_Account"."voucher_reference" > ' '
                THEN
                    '3rd Party'
            WHEN 
                left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                    'D', 
                    'J', 
                    'P', 
                    'R' ) AND
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                THEN
                    'Premium'
            WHEN 
                left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                    'D', 
                    'J', 
                    'P', 
                    'R' ) AND
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                THEN
                    'Bank'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."voucher_reference" > ' '
                THEN
                    'Claim'
            ELSE 'Uncoded'
        END AS "C", 
        "F_RS_Direct_Account"."voucher_reference" AS "voucher_reference", 
        "F_RS_Direct_Account"."CLSD_AMT_ORIG" AS "CLSD_AMT_ORIG", 
        "LOOKUP_POLICY_ASSURED_ADDRESS_Policy"."Assured_Country" AS "Assured_Country", 
        CASE 
            WHEN 
                COALESCE(
                    "ATT_PLCY_DIRECT"."MasterAffiliateFlag", 
                    'X') IN ( 
                    'A', 
                    'S' )
                THEN
                    "ATT_PLCY_AFFILIATE_EDW"."AFFILIATE_BRANCH_NAME"
            ELSE "BRANCH_TRANSACTION"."TXN_BRCH_NAME"
        END AS "Issuing_Branch", 
        "BRANCH_TRANSACTION"."TXN_BRCH_NAME" AS "TXN_BRCH_NAME", 
        "POLICY_DIRECT1"."UW_NAME" AS "UW_NAME", 
        "LOOKUP_POLICY_ASSURED_ADDRESS_Policy"."Assured_Legal_Name" AS "Assured_Legal_Name", 
        LTRIM(RTRIM("BROKER_policy_ATT_BRKR_EDW4"."BRKR_LEGAL_NM")) AS "Broker_Legal_Name", 
        "BROKER_policy_ATT_BRKR_EDW4"."BRKR_CD" AS "BRKR_CD", 
        "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Department Name" AS "Product_Department_Name", 
        "ATT_PLCY_DIRECT"."INCEPT__1" AS "INCEPT__1", 
        "ATT_PLCY_DIRECT"."EXP__1" AS "EXP__1", 
        CASE 
            WHEN 
                CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END AS "Net_Premium__OC_", 
        CASE 
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) ) AND
                "F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
                CASE 
                    WHEN 
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            '3rd Party'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                        THEN
                            'Premium'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                        THEN
                            'Bank'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            'Claim'
                    ELSE 'Uncoded'
                END = '3rd Party'
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG" * -1
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END AS "Allocated_Amount__OC_", 
        CASE 
            WHEN 
                CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END + CASE 
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) ) AND
                "F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
                CASE 
                    WHEN 
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            '3rd Party'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                        THEN
                            'Premium'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                        THEN
                            'Bank'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            'Claim'
                    ELSE 'Uncoded'
                END = '3rd Party'
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG" * -1
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_ORIG"
            ELSE 0.0
        END AS "Unallocated__OC_", 
        CASE 
            WHEN 
                CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_USD"
            ELSE 0.0
        END AS "Net_Premium__USD_", 
        CASE 
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) ) AND
                "F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
                CASE 
                    WHEN 
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            '3rd Party'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                        THEN
                            'Premium'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                        THEN
                            'Bank'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            'Claim'
                    ELSE 'Uncoded'
                END = '3rd Party'
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_USD" * -1
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_USD"
            ELSE 0.0
        END AS "Allocated_Amount__USD_", 
        CASE 
            WHEN 
                CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_USD"
            ELSE 0.0
        END + CASE 
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) ) AND
                "F_RS_Direct_Account"."CashTransactionType" = 'BANK_Aloc' AND
                CASE 
                    WHEN 
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" <> '-9999' AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            '3rd Party'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded'
                        THEN
                            'Premium'
                    WHEN 
                        left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) AND
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
                        "POLICY_DIRECT1"."PLCY_NBR" = 'Uncoded'
                        THEN
                            'Bank'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."voucher_reference" > ' '
                        THEN
                            'Claim'
                    ELSE 'Uncoded'
                END = '3rd Party'
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_USD" * -1
            WHEN 
                NOT ( CASE 
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK_Aloc' ) AND
                        "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'Bank Cash Payment' ) AND
                        "F_RS_Direct_Account"."CashTransactionType" IN ( 
                            'BANK', 
                            '-9999' )
                        THEN
                            'Allocation'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' ) AND
                        NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                            'D', 
                            'J', 
                            'P', 
                            'R' ) )
                        THEN
                            'Allocation2'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Balance Sheet' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'LEDGER OPENING AMOUNT' )
                        THEN
                            'Amount'
                    WHEN 
                        "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                            'Profit and Loss' ) AND
                        "F_RS_Direct_Account"."cheque_number" IN ( 
                            'CASH ALLOCATED AMOUNT' )
                        THEN
                            "ACCOUNT_MASTER"."ACCT_MSTR_CD"
                    ELSE 'Uncoded'
                END IN ( 
                    'Amount', 
                    'Amount2' ) )
                THEN
                    "F_RS_Direct_Account"."CLSD_AMT_USD"
            ELSE 0.0
        END AS "Unallocated__USD_", 
        "F_RS_Direct_Account"."TRANSACTION_REFERENCE" AS "TRANSACTION_REFERENCE", 
        CAST("MAP_TIME_TRX_DATE"."K2PERIOD_OF_TIME" AS DATE) AS "Transaction_Date", 
        "MAP_JOURNAL_TYPE6"."JRNL_NAME" AS "JRNL_NAME", 
        CASE 
            WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
            ELSE NULL
        END AS "Days_O_Due", 
        CASE 
            WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) > 0 THEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
            ELSE NULL
        END AS "Days_T_Due", 
        "MAP_TIME_ACCOUNTINGPERIOD"."YEAR_MONTH" AS "YEAR_MONTH", 
        CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE) AS "Settlement_Due_Date", 
        CASE 
            WHEN 
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END IS NULL
                THEN
                    '0'
            WHEN 
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END <= 14 AND
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END > 0
                THEN
                    '1 - 14'
            WHEN 
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END >= 15 AND
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END <= 30
                THEN
                    '15 - 30'
            WHEN 
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END >= 31 AND
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END <= 60
                THEN
                    '31 - 60'
            WHEN 
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END >= 61 AND
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END <= 90
                THEN
                    '61 - 90'
            WHEN 
                CASE 
                    WHEN DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) <= 0 THEN -DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE))
                    ELSE NULL
                END <= 0
                THEN
                    '0'
            ELSE '91+'
        END AS "OD_days_group", 
        DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) * -1 AS "Days_O_Due_Order_Column", 
        CASE 
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' ) AND
                "F_RS_Direct_Account"."CashTransactionType" IN ( 
                    'BANK_Aloc' ) AND
                "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'Bank Cash Payment' ) AND
                "F_RS_Direct_Account"."CashTransactionType" IN ( 
                    'BANK', 
                    '-9999' )
                THEN
                    'Allocation'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' ) AND
                NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                    'D', 
                    'J', 
                    'P', 
                    'R' ) )
                THEN
                    'Allocation2'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'LEDGER OPENING AMOUNT' )
                THEN
                    'Amount'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Profit and Loss' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' )
                THEN
                    "ACCOUNT_MASTER"."ACCT_MSTR_CD"
            ELSE 'Uncoded'
        END AS "Transaction_Type", 
        "TRANSACTION_TYPE"."TXN_TYPE_CD" AS "TXN_TYPE_CD", 
        "F_RS_Direct_Account"."TRANS_REF1" AS "TRANS_REF1", 
        "F_RS_Direct_Account"."TransDesc" AS "TransDesc", 
        "F_RS_Direct_Account"."AuditNumber" AS "AuditNumber", 
        "F_RS_Direct_Account"."Created_AllocNumber" AS "Created_AllocNumber", 
        DATEDIFF(DAY, CONVERT(DATE, EOMONTH(@monthEndDate)), CAST("SETTLEMENT_DUE_DATE"."K2PERIOD_OF_TIME" AS DATE)) AS "Days_Overdue_Sort", 
        "F_RS_Direct_Account"."POLICY_SOURCE" AS "POLICY_SOURCE",
		MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
		"F_RS_Direct_Account".L01 AS L01,
		"F_RS_Direct_Account".L02 AS L02,
		"F_RS_Direct_Account".L03 AS L03,
		"F_RS_Direct_Account".L04 AS L04,
		"F_RS_Direct_Account".L05 AS L05,
		"F_RS_Direct_Account".L06 AS L06,
		"F_RS_Direct_Account".L07 AS L07,
		"F_RS_Direct_Account".L08 AS L08,
		"F_RS_Direct_Account".L09 AS L09,
		"F_RS_Direct_Account".L10 AS L10
    FROM
        "EDW_PREPROD"."WHSUSR"."RS_DIRECT_ACCOUNT" "F_RS_Direct_Account"
            LEFT OUTER JOIN "POLICY_DIRECT1"
            ON "POLICY_DIRECT1"."BE_ID" = "F_RS_Direct_Account"."DIRECT_MSTR_PLCY_OID"
                LEFT OUTER JOIN "BROKER_policy_ATT_BRKR_EDW4"
                ON "BROKER_policy_ATT_BRKR_EDW4"."BE_ID" = "POLICY_DIRECT1"."BRKR"
                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_AFFILIATE_EDW" "ATT_PLCY_AFFILIATE_EDW"
                    ON "ATT_PLCY_AFFILIATE_EDW"."PLCY_NBR" = "POLICY_DIRECT1"."PLCY_NBR"
                        LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_EDW" "ATT_PLCY_DIRECT"
                        ON "ATT_PLCY_DIRECT"."MSTR_PLCY_CD" = "POLICY_DIRECT1"."MSTR_PLCY_CD"
                            LEFT OUTER JOIN "EDW_PREPROD"."dbo"."LOOKUP_POLICY_ASSURED_ADDRESS" "LOOKUP_POLICY_ASSURED_ADDRESS_Policy"
                            ON "LOOKUP_POLICY_ASSURED_ADDRESS_Policy"."Assured_Code" = "POLICY_DIRECT1"."ASSRD_CD"
                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_PRODUCT_DEPT_LOB" "LOOKUP_PRODUCT_DEPT_LOB_PLCY"
                                ON 
                                    "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Group Code" = "POLICY_DIRECT1"."PLCY_PROD_GRP_CD" AND
                                    "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Department Code" = "POLICY_DIRECT1"."PLCY_PROD_DEPT_CD" AND
                                    "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."LOB Code" = "POLICY_DIRECT1"."PLCY_LOB_CD"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_BRANCH" "BRANCH_TRANSACTION"
                                    ON "BRANCH_TRANSACTION"."BE_ID" = "F_RS_Direct_Account"."TXN_BRCH_OID"
                                        LEFT OUTER JOIN "EDW_PREPROD"."dbo"."lookup_time_period" "SETTLEMENT_DUE_DATE"
                                        ON "SETTLEMENT_DUE_DATE"."JoinDate" = CAST(CAST("F_RS_Direct_Account"."SettlementDue_DT" AS DATE) as DATETIME)
                                            LEFT OUTER JOIN "MAP_JOURNAL_TYPE6"
                                            ON "MAP_JOURNAL_TYPE6"."BE_ID" = "F_RS_Direct_Account"."JRNL_OID"
                                                LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY8"
                                                ON "MAP_ORIGINAL_CURRENCY8"."BE_ID" = "F_RS_Direct_Account"."ORIG_ORIG_CURR_OID"
                                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."lookup_time_period" "MAP_TIME_ACCOUNTINGPERIOD"
                                                    ON "MAP_TIME_ACCOUNTINGPERIOD"."BE_ID" = "F_RS_Direct_Account"."ACCOUNTING_PERIOD_MONTH__"
                                                        LEFT OUTER JOIN "EDW_PREPROD"."dbo"."lookup_time_period" "MAP_TIME_TRX_DATE"
                                                        ON "MAP_TIME_TRX_DATE"."BE_ID" = "F_RS_Direct_Account"."TRANSACTION_DATE_DAY__OID"
                                                            LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_ACCT_MSTR_EDW" "ACCOUNT_MASTER"
                                                            ON "ACCOUNT_MASTER"."BE_ID" = "F_RS_Direct_Account"."ACCT_MSTR_OID"
                                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_TRANSACTION_TYPE_EDW" "TRANSACTION_TYPE"
                                                                ON 
                                                                    "TRANSACTION_TYPE"."BE_ID" = "F_RS_Direct_Account"."TXN_TYPE_OID" AND
                                                                    "F_RS_Direct_Account"."TXN_TYPE_OID" IN ( 
                                                                        '$NOOID', '114161181', '115342006', '115342010', '115342014', '115342018', '115342022', '115342026', '115342030', '115342034', 
																		'115342038', '115342042', '120778297', '120778301', '127024486', '127024490', '137630942', '139741039', '144240770', '175219392', 
																		'175219396', '180645377', '202628452', '202711623', '204997002', '204997006', '223166652', '227022022', '227022026', '227286102', 
																		'227286106', '257725413', '381962442', '385600612', '7061364', '7061368', '7061372', '7061376', '7061380', '7061384', '7061388', '7061392', 
																		'7061396', '7061400', '7061404', '7061408', '7061412', '7061416', '7061420', '7061424', '7061428', '7061432', '80190224', '80190228', 
																		'80190232', '80190236', '80190240', '80190244', '80190248', '80190252', '80190256', '80190260', '80190264', '80190268', '80190272', 
																		'80190276', '80190280', '80190284', '91734406', '91734410', '91734411', 'P0', 'P100', 'P101', 'P102', 'P103', 'P104', 'P105', 
																		'P106', 'P107', 'P108', 'P109', 'P110', 'P111', 'P112', 'P113', 'P114', 'P115', 'P116', 'P117', 'P118', 'P119', 'P120', 'P121', 
																		'P122', 'P123', 'P124', 'P125', 'P126', 'P127', 'P128', 'P129', 'P130', 'P131', 'P132', 'P133', 'P134', 'P135', 'P136', 'P137', 
																		'P138', 'P139', 'P68', 'P69', 'P70', 'P73', 'P74', 'P75', 'P76', 'P77', 'P78', 'P780', 'P79', 'P80', 'P81', 'P82', 'P83', 'P84', 
																		'P85', 'P86', 'P87', 'P88', 'P89', 'P90', 'P91', 'P92', 'P93', 'P94', 'P95', 'P96', 'P97', 'P98', 'P99')
																		 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT 
																		 ON "F_RS_Direct_Account".PART_OID = MAP_PARTICIPANT.BE_ID
    WHERE 
        "F_RS_Direct_Account"."source_key" = 11 AND
        "MAP_TIME_ACCOUNTINGPERIOD"."YEAR_MONTH" <= @period AND
        "F_RS_Direct_Account"."voucher_reference" > ' ' AND
        CASE 
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' ) AND
                "F_RS_Direct_Account"."CashTransactionType" IN ( 
                    'BANK_Aloc' ) AND
                "POLICY_DIRECT1"."PLCY_NBR" <> 'Uncoded' OR
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'Bank Cash Payment' ) AND
                "F_RS_Direct_Account"."CashTransactionType" IN ( 
                    'BANK', 
                    '-9999' )
                THEN
                    'Allocation'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' ) AND
                NOT ( left("F_RS_Direct_Account"."TRANS_REF2", 1) IN ( 
                    'D', 
                    'J', 
                    'P', 
                    'R' ) )
                THEN
                    'Allocation2'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Balance Sheet' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'LEDGER OPENING AMOUNT' )
                THEN
                    'Amount'
            WHEN 
                "ACCOUNT_MASTER"."MJR_AC_TYPE_NAME" IN ( 
                    'Profit and Loss' ) AND
                "F_RS_Direct_Account"."cheque_number" IN ( 
                    'CASH ALLOCATED AMOUNT' )
                THEN
                    "ACCOUNT_MASTER"."ACCT_MSTR_CD"
            ELSE 'Uncoded'
        END <> 'Uncoded'
    )
SELECT
    "TQ0_qMain"."PLCY_NBR" AS "Policy_Number", 
    "TQ0_qMain"."Assured_Country" AS "Assured_Country", 
    "TQ0_qMain"."Issuing_Branch" AS "Issuing_Branch", 
    "TQ0_qMain"."TXN_BRCH_NAME" AS "Transaction_Branch", 
    "TQ0_qMain"."UW_NAME" AS "Underwriter_Name", 
    "TQ0_qMain"."Assured_Legal_Name" AS "Assured_Legal_Name", 
    "TQ0_qMain"."Broker_Legal_Name" AS "Broker_Legal_Name", 
    "TQ0_qMain"."BRKR_CD" AS "Broker_Code", 
    "TQ0_qMain"."Product_Department_Name" AS "Product_Department_Name", 
    "TQ0_qMain"."INCEPT__1" AS "Inception_Date", 
    "TQ0_qMain"."EXP__1" AS "Expiry_Date", 
    "TQ0_qMain"."ORIG_CURR_CD" AS "Original_Currency_Code", 
    "TQ0_qMain"."CLSD_AMT_ORIG" AS "Closed_Amount__Original_", 
    "TQ0_qMain"."Net_Premium__OC_" AS "Net_Premium__OC_", 
    "TQ0_qMain"."Allocated_Amount__OC_" AS "Allocated_Amount__OC_", 
    "TQ0_qMain"."Unallocated__OC_" AS "Unallocated__OC_", 
    "TQ0_qMain"."CLSD_AMT_USD" AS "Closed_Amount__USD_", 
    "TQ0_qMain"."Net_Premium__USD_" AS "Net_Premium__USD_", 
    "TQ0_qMain"."Allocated_Amount__USD_" AS "Allocated_Amount__USD_", 
    "TQ0_qMain"."Unallocated__USD_" AS "Unallocated__USD_", 
    "TQ0_qMain"."Sum11" AS "Total_Unallocated_for_Voucher", 
    "TQ0_qMain"."Sum1" AS "Total_Unallocated_for_Policy", 
    CASE 
        WHEN 
            "TQ0_qMain"."Sum1" = 0 AND
            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded'
            THEN
                'Fully Allocated'
        WHEN 
            "TQ0_qMain"."Sum11" = 0 AND
            "TQ0_qMain"."PLCY_NBR" = 'Uncoded'
            THEN
                'Fully Allocated'
        WHEN 
            "TQ0_qMain"."Sum1" = CASE 
                WHEN 
                    CASE 
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            "TQ0_qMain"."CashTransactionType" IN ( 
                                'BANK_Aloc' ) AND
                            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded' OR
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'Bank Cash Payment' ) AND
                            "TQ0_qMain"."CashTransactionType" IN ( 
                                'BANK', 
                                '-9999' )
                            THEN
                                'Allocation'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            NOT ( left("TQ0_qMain"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) )
                            THEN
                                'Allocation2'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'LEDGER OPENING AMOUNT' )
                            THEN
                                'Amount'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Profit and Loss' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' )
                            THEN
                                "TQ0_qMain"."ACCT_MSTR_CD"
                        ELSE 'Uncoded'
                    END IN ( 
                        'Amount', 
                        'Amount2' )
                    THEN
                        "TQ0_qMain"."CLSD_AMT_USD"
                ELSE 0.0
            END AND
            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded'
            THEN
                'Fully unallocated'
        ELSE 'Partially Allocated'
    END AS "Allocation_Status", 
    "TQ0_qMain"."TRANSACTION_REFERENCE" AS "Transaction_Reference", 
    "TQ0_qMain"."Transaction_Date" AS "Transaction_Date", 
    "TQ0_qMain"."CashTransactionType" AS "CashTransactionType", 
    "TQ0_qMain"."voucher_reference" AS "Voucher", 
    "TQ0_qMain"."cheque_number" AS "Cheque_Number", 
    "TQ0_qMain"."JRNL_NAME" AS "Journal", 
    "TQ0_qMain"."Days_O_Due" AS "Days_O_Due", 
    "TQ0_qMain"."Days_T_Due" AS "Days_T_Due", 
    CONVERT(DATE, EOMONTH(@monthEndDate)) AS "Account_Period_Prompt_as_LDOM_Date", 
    "TQ0_qMain"."YEAR_MONTH" AS "Accounting_Period_Year_Month", 
    "TQ0_qMain"."Settlement_Due_Date" AS "Settlement_Due_Date", 
    "TQ0_qMain"."OD_days_group" AS "OD_days_group", 
    "TQ0_qMain"."Days_O_Due_Order_Column" AS "Days_O_Due_Order_Column", 
    "TQ0_qMain"."Transaction_Type" AS "Transaction_Type", 
    "TQ0_qMain"."C" AS "Query_Type", 
    "TQ0_qMain"."MJR_AC_TYPE_NAME" AS "Major_A_C_Type", 
    "TQ0_qMain"."TXN_TYPE_CD" AS "Transaction_Type_Code", 
    "TQ0_qMain"."TRANS_REF2" AS "TRANS_REF2", 
    "TQ0_qMain"."TRANS_REF1" AS "TRANS_REF1", 
    "TQ0_qMain"."TransDesc" AS "TransDesc", 
    "TQ0_qMain"."AuditNumber" AS "Accounting___Audit_Number", 
    "TQ0_qMain"."Created_AllocNumber" AS "Created_AllocNumber", 
    "TQ0_qMain"."Days_Overdue_Sort" AS "Days_Overdue_Sort", 
    "TQ0_qMain"."POLICY_SOURCE" AS "Policy_Source", 
    "TQ0_qMain"."TXN_TYPE_CD" AS "Type", 
    "TQ0_qMain"."Net_Premium__OC_" AS "Total_Net_Premium__OC__", 
    "TQ0_qMain"."Unallocated__OC_" AS "Summary_Unallocated__OC__", 
    "TQ0_qMain"."Allocated_Amount__OC_" AS "Summary_Allocated_Amount__OC__", 
    CASE 
        WHEN 
            "TQ0_qMain"."Sum1" = 0 AND
            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded'
            THEN
                'Fully Allocated'
        WHEN 
            "TQ0_qMain"."Sum11" = 0 AND
            "TQ0_qMain"."PLCY_NBR" = 'Uncoded'
            THEN
                'Fully Allocated'
        WHEN 
            "TQ0_qMain"."Sum1" = CASE 
                WHEN 
                    CASE 
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            "TQ0_qMain"."CashTransactionType" IN ( 
                                'BANK_Aloc' ) AND
                            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded' OR
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'Bank Cash Payment' ) AND
                            "TQ0_qMain"."CashTransactionType" IN ( 
                                'BANK', 
                                '-9999' )
                            THEN
                                'Allocation'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            NOT ( left("TQ0_qMain"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) )
                            THEN
                                'Allocation2'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'LEDGER OPENING AMOUNT' )
                            THEN
                                'Amount'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Profit and Loss' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' )
                            THEN
                                "TQ0_qMain"."ACCT_MSTR_CD"
                        ELSE 'Uncoded'
                    END IN ( 
                        'Amount', 
                        'Amount2' )
                    THEN
                        "TQ0_qMain"."CLSD_AMT_USD"
                ELSE 0.0
            END AND
            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded'
            THEN
                'Fully unallocated'
        ELSE 'Partially Allocated'
    END AS "Summary_Allocation_Status_", 
    "TQ0_qMain"."Sum1" AS "Summary_Total_Unallocated_for_Policy_", 
    "TQ0_qMain"."Sum11" AS "Summary_Total_Unallocated_for_Voucher_", 
    "TQ0_qMain"."Net_Premium__USD_" AS "Total_Net_Premium__USD__", 
    "TQ0_qMain"."Unallocated__USD_" AS "Summary_Unallocated__USD__", 
    "TQ0_qMain"."Allocated_Amount__USD_" AS "Summary_Allocated_Amount__USD__",
	@monthEndDate AS [MonthEndDate],
	"TQ0_qMain"."Participant_Name_Code",
	"TQ0_qMain".L01,
	"TQ0_qMain".L02,
	"TQ0_qMain".L03,
	"TQ0_qMain".L04,
	"TQ0_qMain".L05,
	"TQ0_qMain".L06,
	"TQ0_qMain".L07,
	"TQ0_qMain".L08,
	"TQ0_qMain".L09,
	"TQ0_qMain".L10
	INTO  #LOOKUP_AGEDOUT_WEBSURE_RECEIVABLES
FROM
    "TQ0_qMain" 
WHERE 
    CASE 
        WHEN 
            "TQ0_qMain"."Sum1" = 0 AND
            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded'
            THEN
                'Fully Allocated'
        WHEN 
            "TQ0_qMain"."Sum11" = 0 AND
            "TQ0_qMain"."PLCY_NBR" = 'Uncoded'
            THEN
                'Fully Allocated'
        WHEN 
            "TQ0_qMain"."Sum1" = CASE 
                WHEN 
                    CASE 
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            "TQ0_qMain"."CashTransactionType" IN ( 
                                'BANK_Aloc' ) AND
                            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded' OR
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'Bank Cash Payment' ) AND
                            "TQ0_qMain"."CashTransactionType" IN ( 
                                'BANK', 
                                '-9999' )
                            THEN
                                'Allocation'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' ) AND
                            NOT ( left("TQ0_qMain"."TRANS_REF2", 1) IN ( 
                                'D', 
                                'J', 
                                'P', 
                                'R' ) )
                            THEN
                                'Allocation2'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Balance Sheet' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'LEDGER OPENING AMOUNT' )
                            THEN
                                'Amount'
                        WHEN 
                            "TQ0_qMain"."MJR_AC_TYPE_NAME" IN ( 
                                'Profit and Loss' ) AND
                            "TQ0_qMain"."cheque_number" IN ( 
                                'CASH ALLOCATED AMOUNT' )
                            THEN
                                "TQ0_qMain"."ACCT_MSTR_CD"
                        ELSE 'Uncoded'
                    END IN ( 
                        'Amount', 
                        'Amount2' )
                    THEN
                        "TQ0_qMain"."CLSD_AMT_USD"
                ELSE 0.0
            END AND
            "TQ0_qMain"."PLCY_NBR" <> 'Uncoded'
            THEN
                'Fully unallocated'
        ELSE 'Partially Allocated'
    END <> 'Fully Allocated' 
ORDER BY 
    "Days_O_Due_Order_Column" DESC

			DELETE 
			FROM	[EDW_PREPROD].[dbo].[LOOKUP_AGED_WEBSURE_RECEIVABLES]
			WHERE	[MonthEndDate]  = @monthEndDate


			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_AGED_WEBSURE_RECEIVABLES] 
			SELECT * FROM 	#LOOKUP_AGEDOUT_WEBSURE_RECEIVABLES
			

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

SET ANSI_NULLS ON

